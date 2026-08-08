import AppKit
import Foundation

@MainActor
final class ScanViewModel: ObservableObject {
    enum Phase: Equatable {
        case idle
        case scanning
        case complete
        case cleaning
        case failed(String)
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var isSmartScanning: Bool = false
    @Published private(set) var activeSingleModule: SmartScanModule? = nil
    @Published private(set) var scanProgress: Double = 0
    @Published private(set) var scanProgressStatus: ScanProgressStatus?
    @Published private(set) var moduleStatuses: [SmartScanModuleStatus] = SmartScanModuleStatus.initial
    @Published private(set) var moduleScanDurations: [SmartScanModule: TimeInterval] = [:]
    @Published private(set) var items: [ScanItem] = []
    @Published private(set) var summary: ScanSummary = .empty
    @Published private(set) var selectedIDs = Set<UUID>()
    @Published private(set) var rootURL: URL?
    @Published private(set) var systemAuthorization = SystemScanAuthorization()
    @Published private(set) var volumeTotalBytes: Int64 = 0
    @Published private(set) var volumeFreeBytes: Int64 = 0
    @Published var showUpgrade = false
    @Published var cleanupOutcome: CleanupOutcome?
    @Published private(set) var cleanupProgress: CleanupProgress?
    @Published private(set) var organizerTargetURL = SystemPathResolver.currentUserHomeDirectory
    @Published var userUnlockedIDs: Set<UUID> = []

    func isScanning(module: SmartScanModule) -> Bool {
        phase == .scanning && (isSmartScanning || activeSingleModule == module)
    }

    let history: HistoryStore
    let settings: SettingsStore

    private let scanner: FileScanService
    private let cleaner: CleanupService
    private let permissions: PermissionStore
    private var scanTask: Task<Void, Never>?
    private var sessionAuthorizedRoots: [URL] = []

    init(
        scanner: FileScanService = FileScanService(),
        cleaner: CleanupService = CleanupService(),
        permissions: PermissionStore = PermissionStore(),
        history: HistoryStore? = nil,
        settings: SettingsStore? = nil
    ) {
        self.scanner = scanner
        self.cleaner = cleaner
        self.permissions = permissions
        self.history = history ?? HistoryStore()
        self.settings = settings ?? SettingsStore()
    }

    deinit { scanTask?.cancel() }

    var selectedItems: [ScanItem] { items.filter { selectedIDs.contains($0.id) } }
    var selectedBytes: Int64 { selectedItems.reduce(Int64(0)) { $0 + $1.size } }
    var hasResults: Bool { phase == .complete || phase == .cleaning }
    var hasSystemScanAccess: Bool { systemAuthorization.isComplete }
    var authorizedRoots: [URL] { systemAuthorization.authorizedRoots }
    var startupDiskURL: URL? { systemAuthorization.startupDiskURL }
    var homeURL: URL? { systemAuthorization.homeURL }
    var applicationsURL: URL? { systemAuthorization.applicationsURL }
    var applicationScanRoots: [URL] {
        var roots: [URL] = []
        if let applicationsURL {
            roots.append(applicationsURL)
        }
        if let homeURL {
            let userApplications = homeURL.lumaAppending(
                path: "Applications",
                directoryHint: .isDirectory
            )
            if FileManager.default.fileExists(atPath: userApplications.path) {
                roots.append(userApplications)
            }
        }
        return roots
    }

    func bootstrap() {
        let arguments = ProcessInfo.processInfo.arguments
        #if DEBUG
        if arguments.contains("--ui-test-fixture"), let url = try? UITestFixtureFactory.create() {
            DispatchQueue.main.async {
                self.systemAuthorization = SystemScanAuthorization(
                    startupDiskURL: url,
                    homeURL: url,
                    applicationsURL: url.lumaAppending(path: "Applications", directoryHint: .isDirectory)
                )
                self.rootURL = url
                self.organizerTargetURL = url
                self.phase = .idle
            }
            return
        }
        if let index = arguments.firstIndex(of: "--fixture-path"), arguments.indices.contains(index + 1) {
            let url = URL(fileURLWithPath: arguments[index + 1], isDirectory: true)
            DispatchQueue.main.async {
                self.systemAuthorization = SystemScanAuthorization(
                    startupDiskURL: url,
                    homeURL: url,
                    applicationsURL: url.lumaAppending(path: "Applications", directoryHint: .isDirectory)
                )
                self.rootURL = url
                self.organizerTargetURL = url
                self.phase = .idle
            }
            return
        }
        #endif
        do {
            let authorization = try permissions.restoreSystemAuthorization()
            DispatchQueue.main.async {
                self.systemAuthorization = authorization
                self.rootURL = authorization.startupDiskURL
                self.organizerTargetURL = authorization.homeURL
                    ?? SystemPathResolver.currentUserHomeDirectory
                self.phase = .idle
            }
        } catch {
            DispatchQueue.main.async {
                self.systemAuthorization = SystemScanAuthorization()
                self.rootURL = nil
                self.organizerTargetURL = SystemPathResolver.currentUserHomeDirectory
                self.phase = .idle
            }
        }
    }

    func resetToFullDisk() {
        permissions.clear()
        systemAuthorization = SystemScanAuthorization()
        rootURL = nil
        organizerTargetURL = SystemPathResolver.currentUserHomeDirectory
        sessionAuthorizedRoots = []
        items = []
        selectedIDs = []
        summary = .empty
        phase = .idle
    }

    func chooseFolder() {
        authorizeSystemScanAndStart()
    }

    func authorizeSystemScanAndStart() {
        guard authorizeMissingSystemLocations() else { return }
        startScan()
    }

    func reauthorizeSystemScan() {
        cancelScan()
        permissions.clear()
        systemAuthorization = SystemScanAuthorization()
        rootURL = nil
        authorizeSystemScanAndStart()
    }

    @discardableResult
    private func authorizeMissingSystemLocations() -> Bool {
        guard !hasSystemScanAccess else { return true }
        let expectedURL = permissions.expectedStartupDiskURL
        let panel = NSOpenPanel()
        panel.title = AppText.text(.grantStartupDiskAccess)
        panel.message = AppText.text(.grantStartupDiskAccessDescription)
        panel.prompt = AppText.text(.grantAccess)
        panel.directoryURL = expectedURL
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return false }
        do {
            try permissions.saveStartupDisk(url: url)
            systemAuthorization = permissions.authorization(for: url)
            rootURL = url
            organizerTargetURL = systemAuthorization.homeURL
                ?? SystemPathResolver.currentUserHomeDirectory
        } catch {
            phase = .failed(error.localizedDescription)
            return false
        }
        return true
    }

    func grantSystemAccessWithoutScanning() {
        _ = authorizeMissingSystemLocations()
    }

    func setOrganizerTarget(
        _ target: URL,
        securityScopeRoot: URL? = nil
    ) {
        organizerTargetURL = target
        if let securityScopeRoot {
            sessionAuthorizedRoots = deduplicatedRoots(
                sessionAuthorizedRoots + [securityScopeRoot]
            )
        }
    }

    func securityScopeRoot(for url: URL) -> URL? {
        (authorizedRoots + sessionAuthorizedRoots)
            .filter {
                CleanupPathPolicy.isSameOrDescendant(url, of: $0)
            }
            .max {
                $0.standardizedFileURL.path.count
                    < $1.standardizedFileURL.path.count
            }
    }

    func startOrganizerScan(
        root requestedRoot: URL? = nil,
        securityScopeRoot explicitScopeRoot: URL? = nil
    ) {
        if !hasSystemScanAccess {
            guard authorizeMissingSystemLocations() else { return }
        }
        let target = requestedRoot
            ?? systemAuthorization.homeURL
            ?? organizerTargetURL
        setOrganizerTarget(target, securityScopeRoot: explicitScopeRoot)

        let scopeRoot = explicitScopeRoot
            ?? authorizedRoots.first(where: {
                CleanupPathPolicy.isSameOrDescendant(target, of: $0)
            })
            ?? sessionAuthorizedRoots.first(where: {
                CleanupPathPolicy.isSameOrDescendant(target, of: $0)
            })
            ?? target

        scanTask?.cancel()
        phase = .scanning
        isSmartScanning = false
        activeSingleModule = .organizer
        scanProgress = 0
        scanProgressStatus = nil
        moduleScanDurations[.organizer] = nil
        let previousOrganizerIDs = Set(items(in: .organizer).map(\.id))
        selectedIDs.subtract(previousOrganizerIDs)
        let startedAt = Date()
        let didStartScope = scopeRoot.startAccessingSecurityScopedResource()
        scanTask = Task { [weak self] in
            guard let self else { return }
            defer {
                if didStartScope {
                    scopeRoot.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let moduleItems = try await scanner.scanSingleModule(
                    .organizer,
                    roots: [target],
                    progress: { [weak self] status in
                        await self?.receiveScanProgress(status)
                    },
                    moduleProgress: { [weak self] event in
                        await self?.receiveSingleModuleEvent(event)
                    }
                )
                guard !Task.isCancelled else { return }
                items.removeAll { $0.category.section == .organizer }
                items.append(contentsOf: moduleItems)
                items.sort { $0.size > $1.size }
                refreshModuleSummaries()
                moduleScanDurations[.organizer] = Date().timeIntervalSince(startedAt)
                scanProgress = 1
                scanProgressStatus = nil
                activeSingleModule = nil
                phase = .complete
            } catch is CancellationError {
                scanProgressStatus = nil
                activeSingleModule = nil
                phase = items.isEmpty ? .idle : .complete
            } catch {
                scanProgressStatus = nil
                activeSingleModule = nil
                phase = .failed(error.localizedDescription)
            }
        }
    }

    func startModuleScan(_ module: SmartScanModule) {
        guard hasSystemScanAccess, rootURL != nil else {
            authorizeSystemScanAndStart()
            return
        }
        let scanRoots = authorizedRoots
        let knownDynamicItems = items.filter {
            $0.category == .chatCaches
                || $0.category == .browserCache
                || $0.category == .browserExtensions
        }
        let knownDynamicTargets = knownDynamicItems.map(\.url)
        scanTask?.cancel()
        phase = .scanning
        isSmartScanning = false
        activeSingleModule = module
        moduleScanDurations[module] = nil
        let startedAt = Date()
        let scopedRoots = startAccessingSecurityScopes(scanRoots)
        scanTask = Task { [weak self] in
            guard let self else { return }
            defer { Self.stopAccessingSecurityScopes(scopedRoots) }
            do {
                let moduleItems = try await scanner.scanSingleModule(
                    module,
                    roots: scanRoots,
                    knownDynamicTargets: knownDynamicTargets,
                    knownDynamicItems: knownDynamicItems,
                    progress: { [weak self] status in
                        await self?.receiveScanProgress(status)
                    },
                    moduleProgress: { [weak self] event in
                        await self?.receiveSingleModuleEvent(event)
                    }
                )
                guard !Task.isCancelled else { return }
                var updatedItems = self.items.filter {
                    $0.category.section != module.section
                }
                updatedItems.append(contentsOf: moduleItems)
                updatedItems.sort { $0.size > $1.size }
                self.items = updatedItems
                self.refreshModuleSummaries()
                self.selectedIDs.formUnion(moduleItems.filter { $0.safety == .safe }.map(\.id))
                self.moduleScanDurations[module] = Date().timeIntervalSince(startedAt)
                self.activeSingleModule = nil
                self.phase = .complete
            } catch is CancellationError {
                self.activeSingleModule = nil
                self.phase = .idle
            } catch {
                self.activeSingleModule = nil
                self.phase = .failed(error.localizedDescription)
            }
        }
    }

    func startScan() {
        guard hasSystemScanAccess, let rootURL else {
            authorizeSystemScanAndStart()
            return
        }
        let scanRoots = authorizedRoots
        let knownDynamicItems = items.filter {
            $0.category == .chatCaches
                || $0.category == .browserCache
                || $0.category == .browserExtensions
        }
        let knownDynamicTargets = knownDynamicItems.map(\.url)
        scanTask?.cancel()
        scanProgress = 0
        scanProgressStatus = nil
        var initialStatuses = SmartScanModuleStatus.initial
        if let firstIndex = initialStatuses.indices.first {
            initialStatuses[firstIndex].phase = .scanning
        }
        moduleStatuses = initialStatuses
        moduleScanDurations = [:]
        items = []
        selectedIDs = []
        summary = .empty
        cleanupOutcome = nil
        phase = .scanning
        isSmartScanning = true
        activeSingleModule = nil
        let scopedRoots = startAccessingSecurityScopes(scanRoots)
        scanTask = Task { [weak self] in
            guard let self else { return }
            defer { Self.stopAccessingSecurityScopes(scopedRoots) }
            do {
                let output = try await scanner.scan(
                    roots: scanRoots,
                    knownDynamicTargets: knownDynamicTargets,
                    knownDynamicItems: knownDynamicItems,
                    progress: { [weak self] status in
                        await self?.receiveScanProgress(status)
                    },
                    moduleProgress: { [weak self] event in
                        await self?.receiveModuleEvent(event)
                    }
                )
                guard !Task.isCancelled else { return }
                items = output.items
                summary = output.summary
                updateVolumeStats(for: rootURL)
                selectedIDs = Set(output.items.filter {
                    $0.safety == .safe && !self.settings.isProtected($0.url)
                }.map(\.id))
                scanProgress = 1
                scanProgressStatus = nil
                isSmartScanning = false
                phase = .complete
                history.addScan(ScanActivityRecord(
                    date: output.summary.finishedAt,
                    filesScanned: output.summary.filesScanned,
                    recommendationCount: output.items.count,
                    recommendationBytes: output.summary.reclaimableBytes,
                    duration: output.summary.finishedAt.timeIntervalSince(output.summary.startedAt)
                ))
            } catch is CancellationError {
                scanProgressStatus = nil
                moduleStatuses = SmartScanModuleStatus.initial
                items = []
                selectedIDs = []
                isSmartScanning = false
                phase = .idle
            } catch {
                scanProgressStatus = nil
                if let activeIndex = moduleStatuses.firstIndex(where: { $0.phase == .scanning }) {
                    moduleStatuses[activeIndex].phase = .failed(error.localizedDescription)
                }
                isSmartScanning = false
                phase = .failed(error.localizedDescription)
            }
        }
    }

    func cancelScan() {
        scanTask?.cancel()
        scanTask = nil
        scanProgressStatus = nil
        moduleStatuses = SmartScanModuleStatus.initial
        items = []
        selectedIDs = []
        isSmartScanning = false
        activeSingleModule = nil
        phase = .idle
    }

    func cancelModuleScanPreservingResults() {
        scanTask?.cancel()
        scanTask = nil
        scanProgressStatus = nil
        refreshModuleSummaries()
        isSmartScanning = false
        activeSingleModule = nil
        phase = items.isEmpty ? .idle : .complete
    }

    func items(in category: ScanCategory) -> [ScanItem] {
        items.filter { $0.category == category }
    }

    func items(in module: SmartScanModule) -> [ScanItem] {
        items.filter { $0.category.section == module.section }
    }

    func status(for module: SmartScanModule) -> SmartScanModuleStatus {
        moduleStatuses.first(where: { $0.module == module })
            ?? SmartScanModuleStatus(module: module)
    }

    func isModuleSelected(_ module: SmartScanModule) -> Bool {
        let eligible = items(in: module).filter { $0.safety == .safe && !settings.isProtected($0.url) }
        return !eligible.isEmpty && eligible.allSatisfy { selectedIDs.contains($0.id) }
    }

    func toggleModuleSelection(_ module: SmartScanModule) {
        guard module.supportsAutomaticSelection else { return }
        let eligible = items(in: module).filter { $0.safety == .safe && !settings.isProtected($0.url) }
        if eligible.allSatisfy({ selectedIDs.contains($0.id) }) {
            selectedIDs.subtract(eligible.map(\.id))
        } else {
            selectedIDs.formUnion(eligible.map(\.id))
        }
    }

    func toggleSelection(_ item: ScanItem) {
        guard !isProtected(item) else { return }
        if selectedIDs.contains(item.id) { selectedIDs.remove(item.id) } else { selectedIDs.insert(item.id) }
    }

    func selectAll(in category: ScanCategory) {
        for item in items(in: category) where !isProtected(item) {
            selectedIDs.insert(item.id)
        }
    }

    func deselectAll(in category: ScanCategory) {
        selectedIDs.subtract(items(in: category).map(\.id))
    }

    func select(_ requestedItems: [ScanItem]) {
        let validIDs = Set(items.map(\.id))
        for item in requestedItems
            where validIDs.contains(item.id) && !isProtected(item) {
            selectedIDs.insert(item.id)
        }
    }

    func deselect(_ requestedItems: [ScanItem]) {
        selectedIDs.subtract(requestedItems.map(\.id))
    }

    func isProtected(_ item: ScanItem) -> Bool {
        if userUnlockedIDs.contains(item.id) {
            return false
        }
        return item.safety == .protected || settings.isProtected(item.url)
    }

    func toggleProtection(_ item: ScanItem) {
        if isProtected(item) {
            userUnlockedIDs.insert(item.id)
            if settings.isProtected(item.url) {
                settings.toggleProtection(for: item.url)
            }
            selectedIDs.insert(item.id)
        } else {
            userUnlockedIDs.remove(item.id)
            settings.toggleProtection(for: item.url)
            selectedIDs.remove(item.id)
        }
    }

    func clearProtectedItems() {
        userUnlockedIDs.removeAll()
        settings.clearProtectedPaths()
    }

    func reveal(_ item: ScanItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }

    func cleanSelected() async {
        await clean(selectedItems)
    }

    func removeStartupOrBackgroundItems(_ targetItems: [ScanItem]) {
        let targetIDs = Set(targetItems.map(\.id))
        let itemsToRemove = items.filter { targetIDs.contains($0.id) }

        for item in itemsToRemove {
            if item.category == .loginItems {
                removeSystemLoginItem(url: item.url)
            } else if item.category == .backgroundItems {
                removeSystemBackgroundAgent(url: item.url)
            }
        }

        let removedIDs = Set(itemsToRemove.map(\.id))
        items.removeAll { removedIDs.contains($0.id) }
        selectedIDs.subtract(removedIDs)
        refreshModuleSummaries()
    }

    private func removeSystemLoginItem(url: URL) {
        let listKind = kLSSharedFileListSessionLoginItems.takeUnretainedValue()
        guard let unmanagedList = LSSharedFileListCreate(nil, listKind, nil) else { return }
        let list = unmanagedList.takeRetainedValue()
        var seed: UInt32 = 0
        guard let unmanagedSnapshot = LSSharedFileListCopySnapshot(list, &seed) else { return }
        let snapshot = unmanagedSnapshot.takeRetainedValue() as NSArray
        let targetPath = url.standardizedFileURL.path.lowercased()
        for case let item as LSSharedFileListItem in snapshot {
            if let value = LSSharedFileListItemCopyResolvedURL(item, 0, nil) {
                let itemURL = value.takeRetainedValue() as URL
                if itemURL.standardizedFileURL.path.lowercased() == targetPath {
                    LSSharedFileListItemRemove(list, item)
                }
            }
        }
    }

    private func removeSystemBackgroundAgent(url: URL) {
        let path = url.path
        if path.hasSuffix(".plist") || path.hasSuffix(".service") {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
            process.arguments = ["unload", path]
            try? process.run()
            try? FileManager.default.trashItem(
                at: url,
                resultingItemURL: nil
            )
        }
    }

    func clean(_ requestedItems: [ScanItem]) async {
        let startupItems = requestedItems.filter { $0.category.section == .startup }
        if !startupItems.isEmpty {
            removeStartupOrBackgroundItems(startupItems)
        }
        let nonStartupItems = requestedItems.filter { $0.category.section != .startup }
        guard !nonStartupItems.isEmpty else { return }

        guard phase != .cleaning else { return }
        let requestedIDs = Set(nonStartupItems.map(\.id))
        let selection = items.filter {
            requestedIDs.contains($0.id)
                && selectedIDs.contains($0.id)
                && !isProtected($0)
        }
        guard !selection.isEmpty else { return }
        phase = .cleaning
        cleanupOutcome = nil
        let progressVisibleUntil = Date().addingTimeInterval(0.7)
        let roots = deduplicatedRoots(authorizedRoots + sessionAuthorizedRoots)
        let scopedRoots = startAccessingSecurityScopes(roots)
        let itemsToTrash = selection.map { item -> ScanItem in
            if item.safety == .protected {
                if let reasonKey = item.reasonKey {
                    return ScanItem(
                        id: item.id,
                        url: item.url,
                        size: item.size,
                        modifiedAt: item.modifiedAt,
                        lastAccessedAt: item.lastAccessedAt,
                        category: item.category,
                        safety: .review,
                        reasonKey: reasonKey,
                        duplicateGroup: item.duplicateGroup
                    )
                } else {
                    return ScanItem(
                        id: item.id,
                        url: item.url,
                        size: item.size,
                        modifiedAt: item.modifiedAt,
                        lastAccessedAt: item.lastAccessedAt,
                        category: item.category,
                        safety: .review,
                        reason: item.reason,
                        duplicateGroup: item.duplicateGroup
                    )
                }
            }
            return item
        }
        let outcome = await cleaner.moveToTrash(
            items: itemsToTrash,
            authorizedRoots: roots,
            protectedRuntimeRoots: [Bundle.main.bundleURL]
        ) { [weak self] event in
            await self?.receiveCleanupEvent(event)
        }
        cleanupOutcome = outcome
        if outcome.reclaimedBytes > 0 {
            history.add(CleanupRecord(bytesReclaimed: outcome.reclaimedBytes, itemCount: outcome.removedURLs.count))
        }
        let removed = Set(outcome.removedURLs.map { $0.standardizedFileURL.path })
        let removedIDs = Set(items.filter {
            removed.contains($0.url.standardizedFileURL.path)
        }.map(\.id))
        items.removeAll { removed.contains($0.url.standardizedFileURL.path) }
        selectedIDs.subtract(removedIDs)
        refreshModuleSummaries()
        summary.safeBytes = items.filter { $0.safety == .safe }.reduce(0) { $0 + $1.size }
        summary.reviewBytes = items.filter { $0.safety == .review }.reduce(0) { $0 + $1.size }
        let remainingDisplayTime = progressVisibleUntil.timeIntervalSinceNow
        if remainingDisplayTime > 0 {
            try? await Task.sleep(nanoseconds: UInt64(remainingDisplayTime * 1_000_000_000))
        }
        cleanupProgress = nil
        if let rootURL {
            updateVolumeStats(for: rootURL)
        }
        phase = .complete
    }

    func forgetFolder() {
        cancelScan()
        permissions.clear()
        systemAuthorization = SystemScanAuthorization()
        rootURL = nil
        organizerTargetURL = SystemPathResolver.currentUserHomeDirectory
        sessionAuthorizedRoots = []
        items = []
        selectedIDs = []
        summary = .empty
        moduleStatuses = SmartScanModuleStatus.initial
        volumeTotalBytes = 0
        volumeFreeBytes = 0
        cleanupProgress = nil
    }

    func forgetSystemAccess() {
        forgetFolder()
    }

    private func startAccessingSecurityScopes(_ roots: [URL]) -> [URL] {
        roots.filter { $0.startAccessingSecurityScopedResource() }
    }

    private func deduplicatedRoots(_ roots: [URL]) -> [URL] {
        Array(Dictionary(
            roots.map { ($0.standardizedFileURL.path, $0) },
            uniquingKeysWith: { first, _ in first }
        ).values)
    }

    private static func stopAccessingSecurityScopes(_ roots: [URL]) {
        for root in roots {
            root.stopAccessingSecurityScopedResource()
        }
    }

    private func receiveCleanupEvent(_ event: CleanupServiceEvent) {
        switch event {
        case .started(let totalItems, let startedAt):
            cleanupProgress = CleanupProgress(totalItems: totalItems, startedAt: startedAt)

        case .processing(let item):
            guard var progress = cleanupProgress else { return }
            progress.activeItems.removeAll { $0.id == item.id }
            progress.activeItems.append(item)
            progress.activeItems.sort { $0.position < $1.position }
            cleanupProgress = progress

        case .succeeded(var item, let reclaimedBytes):
            guard var progress = cleanupProgress else { return }
            item.state = .succeeded
            progress.activeItems.removeAll { $0.id == item.id }
            progress.completedItems += 1
            progress.succeededItems += 1
            progress.reclaimedBytes += reclaimedBytes
            progress.recentItems.insert(item, at: 0)
            progress.recentItems = Array(progress.recentItems.prefix(4))
            cleanupProgress = progress

        case .failed(var item, let message):
            guard var progress = cleanupProgress else { return }
            item.state = .failed(message)
            progress.activeItems.removeAll { $0.id == item.id }
            progress.completedItems += 1
            progress.failedItems += 1
            progress.recentItems.insert(item, at: 0)
            progress.recentItems = Array(progress.recentItems.prefix(4))
            cleanupProgress = progress
        }
    }

    private func updateVolumeStats(for url: URL) {
        guard let attributes = try? FileManager.default.attributesOfFileSystem(forPath: url.path) else { return }
        volumeTotalBytes = (attributes[.systemSize] as? NSNumber)?.int64Value ?? 0
        volumeFreeBytes = (attributes[.systemFreeSize] as? NSNumber)?.int64Value ?? 0
    }

    private func receiveScanProgress(_ status: ScanProgressStatus) {
        scanProgress = status.fractionCompleted
        scanProgressStatus = status
        if let index = moduleStatuses.firstIndex(where: { $0.module == status.stage.module }),
           moduleStatuses[index].phase == .scanning {
            moduleStatuses[index].currentFileName = status.currentFileName
            moduleStatuses[index].currentContainerPath = status.currentContainerPath
        }
    }

    private func receiveModuleEvent(_ event: SmartScanModuleEvent) {
        switch event {
        case .started(let module, let fileName, let containerPath):
            guard let index = moduleStatuses.firstIndex(where: { $0.module == module }) else { return }
            moduleStatuses[index].phase = .scanning
            moduleStatuses[index].currentFileName = fileName
            moduleStatuses[index].currentContainerPath = containerPath

        case .progressed(let module, let fileName, let containerPath):
            guard let index = moduleStatuses.firstIndex(where: { $0.module == module }) else { return }
            moduleStatuses[index].currentFileName = fileName
            moduleStatuses[index].currentContainerPath = containerPath

        case .completed(let module, let moduleItems):
            guard let index = moduleStatuses.firstIndex(where: { $0.module == module }) else { return }
            let existingKeys = Set(items.map {
                $0.category.rawValue
                    + "\u{0}"
                    + $0.url.standardizedFileURL.path
            })
            items.append(contentsOf: moduleItems.filter {
                let key = $0.category.rawValue
                    + "\u{0}"
                    + $0.url.standardizedFileURL.path
                return !existingKeys.contains(key)
            })
            items.sort { $0.size > $1.size }
            moduleStatuses[index].itemCount = moduleItems.count
            moduleStatuses[index].bytes = moduleItems.reduce(0) { $0 + $1.size }
            moduleStatuses[index].phase = moduleItems.contains(where: { $0.safety != .safe })
                ? .needsReview
                : .complete
            moduleStatuses[index].currentFileName = ""
            moduleStatuses[index].currentContainerPath = ""
            let nextIndex = moduleStatuses.index(after: index)
            if moduleStatuses.indices.contains(nextIndex) {
                moduleStatuses[nextIndex].phase = .scanning
                moduleStatuses[nextIndex].currentFileName = ""
                moduleStatuses[nextIndex].currentContainerPath = ""
            }
            selectedIDs.formUnion(moduleItems.filter {
                $0.safety == .safe && !settings.isProtected($0.url)
            }.map(\.id))

        case .failed(let module, let message):
            guard let index = moduleStatuses.firstIndex(where: { $0.module == module }) else { return }
            moduleStatuses[index].phase = .failed(message)
        }
    }

    private func receiveSingleModuleEvent(_ event: SmartScanModuleEvent) {
        switch event {
        case .started(let module, let fileName, let containerPath):
            guard let index = moduleStatuses.firstIndex(where: { $0.module == module }) else { return }
            moduleStatuses[index].phase = .scanning
            moduleStatuses[index].currentFileName = fileName
            moduleStatuses[index].currentContainerPath = containerPath

        case .progressed(let module, let fileName, let containerPath):
            guard let index = moduleStatuses.firstIndex(where: { $0.module == module }) else { return }
            moduleStatuses[index].currentFileName = fileName
            moduleStatuses[index].currentContainerPath = containerPath

        case .completed(let module, let moduleItems):
            guard let index = moduleStatuses.firstIndex(where: { $0.module == module }) else { return }
            moduleStatuses[index].itemCount = moduleItems.count
            moduleStatuses[index].bytes = moduleItems.reduce(0) { $0 + $1.size }
            moduleStatuses[index].phase = moduleItems.contains(where: { $0.safety != .safe })
                ? .needsReview
                : .complete
            moduleStatuses[index].currentFileName = ""
            moduleStatuses[index].currentContainerPath = ""

        case .failed(let module, let message):
            guard let index = moduleStatuses.firstIndex(where: { $0.module == module }) else { return }
            moduleStatuses[index].phase = .failed(message)
        }
    }

    private func refreshModuleSummaries() {
        for index in moduleStatuses.indices {
            let moduleItems = items(in: moduleStatuses[index].module)
            moduleStatuses[index].itemCount = moduleItems.count
            moduleStatuses[index].bytes = moduleItems.reduce(0) { $0 + $1.size }
            moduleStatuses[index].phase = moduleItems.contains(where: { $0.safety != .safe })
                ? .needsReview
                : .complete
        }
    }
}

extension ScanViewModel {
    func injectSampleDataForRendering(_ sampleItems: [ScanItem]) {
        let bytes = sampleItems.reduce(Int64(0)) { $0 + $1.size }
        self.items = sampleItems
        self.selectedIDs = Set(sampleItems.map(\.id))
        self.phase = .complete
        self.summary = ScanSummary(
            rootName: "Macintosh HD",
            filesScanned: 142580,
            totalBytesScanned: bytes,
            safeBytes: bytes,
            reviewBytes: 0,
            protectedBytes: 0,
            startedAt: Date().addingTimeInterval(-2),
            finishedAt: Date()
        )
        refreshModuleSummaries()
    }
}
