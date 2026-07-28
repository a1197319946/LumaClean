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

    let history: HistoryStore
    let settings: SettingsStore

    private let scanner: FileScanService
    private let cleaner: CleanupService
    private let permissions: PermissionStore
    private let quota: FreeQuotaStore
    private var scanTask: Task<Void, Never>?

    init(
        scanner: FileScanService = FileScanService(),
        cleaner: CleanupService = CleanupService(),
        permissions: PermissionStore = PermissionStore(),
        quota: FreeQuotaStore = FreeQuotaStore(),
        history: HistoryStore? = nil,
        settings: SettingsStore? = nil
    ) {
        self.scanner = scanner
        self.cleaner = cleaner
        self.permissions = permissions
        self.quota = quota
        self.history = history ?? HistoryStore()
        self.settings = settings ?? SettingsStore()
    }

    deinit { scanTask?.cancel() }

    var selectedItems: [ScanItem] { items.filter { selectedIDs.contains($0.id) } }
    var selectedBytes: Int64 { selectedItems.reduce(Int64(0)) { $0 + $1.size } }
    var freeBytesRemaining: Int64 { quota.remainingBytes }
    var hasResults: Bool { phase == .complete || phase == .cleaning }
    var hasSystemScanAccess: Bool { systemAuthorization.isComplete }
    var authorizedRoots: [URL] { systemAuthorization.authorizedRoots }
    var homeURL: URL? { systemAuthorization.homeURL }
    var applicationsURL: URL? { systemAuthorization.applicationsURL }
    var applicationScanRoots: [URL] {
        var roots: [URL] = []
        if let applicationsURL {
            roots.append(applicationsURL)
        }
        if let homeURL {
            let userApplications = homeURL.appending(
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
                self.systemAuthorization = SystemScanAuthorization(locations: [
                    .home: url,
                    .applications: url.appending(path: "Applications", directoryHint: .isDirectory)
                ])
                self.rootURL = url
                self.loadPersistedScanResult()
            }
            return
        }
        if let index = arguments.firstIndex(of: "--fixture-path"), arguments.indices.contains(index + 1) {
            let url = URL(fileURLWithPath: arguments[index + 1], isDirectory: true)
            DispatchQueue.main.async {
                self.systemAuthorization = SystemScanAuthorization(locations: [
                    .home: url,
                    .applications: url.appending(path: "Applications", directoryHint: .isDirectory)
                ])
                self.rootURL = url
                self.loadPersistedScanResult()
            }
            return
        }
        #endif
        do {
            let authorization = try permissions.restoreSystemAuthorization()
            DispatchQueue.main.async {
                self.systemAuthorization = authorization
                self.rootURL = authorization.homeURL
                self.loadPersistedScanResult()
            }
        } catch {
            DispatchQueue.main.async {
                self.systemAuthorization = SystemScanAuthorization()
                self.rootURL = nil
                self.loadPersistedScanResult()
            }
        }
    }

    func resetToFullDisk() {
        permissions.clear()
        systemAuthorization = SystemScanAuthorization()
        rootURL = nil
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
        var locations = systemAuthorization.locations
        for location in SystemScanLocation.allCases where locations[location] == nil {
            let expectedURL = permissions.expectedURL(for: location)
            let panel = NSOpenPanel()
            panel.title = location == .home
                ? AppText.text(.grantHomeFolderAccess)
                : AppText.text(.grantApplicationsFolderAccess)
            panel.message = location == .home
                ? AppText.text(.grantHomeFolderAccessDescription)
                : AppText.text(.grantApplicationsFolderAccessDescription)
            panel.prompt = AppText.text(.grantAccess)
            panel.directoryURL = expectedURL.deletingLastPathComponent()
            panel.nameFieldStringValue = expectedURL.lastPathComponent
            panel.canChooseFiles = false
            panel.canChooseDirectories = true
            panel.allowsMultipleSelection = false
            panel.canCreateDirectories = false
            guard panel.runModal() == .OK, let url = panel.url else { return false }
            do {
                try permissions.save(url: url, for: location)
                locations[location] = url
                systemAuthorization = SystemScanAuthorization(locations: locations)
                rootURL = systemAuthorization.homeURL
            } catch {
                phase = .failed(error.localizedDescription)
                return false
            }
        }

        systemAuthorization = SystemScanAuthorization(locations: locations)
        rootURL = systemAuthorization.homeURL
        return systemAuthorization.isComplete
    }

    func grantSystemAccessWithoutScanning() {
        _ = authorizeMissingSystemLocations()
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
                self.savePersistedScanResult()
                self.moduleScanDurations[module] = Date().timeIntervalSince(startedAt)
                self.phase = .complete
            } catch is CancellationError {
                self.phase = .idle
            } catch {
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
        phase = .scanning
        scanProgress = 0
        scanProgressStatus = nil
        moduleStatuses = SmartScanModuleStatus.initial
        moduleScanDurations = [:]
        items = []
        selectedIDs = []
        summary = .empty
        cleanupOutcome = nil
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
                phase = .complete
                savePersistedScanResult()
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
                phase = .idle
            } catch {
                scanProgressStatus = nil
                if let activeIndex = moduleStatuses.firstIndex(where: { $0.phase == .scanning }) {
                    moduleStatuses[activeIndex].phase = .failed(error.localizedDescription)
                }
                phase = .failed(error.localizedDescription)
            }
        }
    }

    private var snapshotURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("LumaClean", isDirectory: true)
        try? FileManager.default.createDirectory(at: appSupport, withIntermediateDirectories: true)
        return appSupport.appendingPathComponent("last_scan.json")
    }

    private struct ScanSnapshot: Codable {
        let authorizedRootPaths: [String]
        let summary: ScanSummary
        let items: [ScanItem]
    }

    private func savePersistedScanResult() {
        guard !ProcessInfo.processInfo.arguments.contains("--ui-test-fixture"),
              hasSystemScanAccess else { return }
        let snapshot = ScanSnapshot(
            authorizedRootPaths: authorizedRoots
                .map { $0.standardizedFileURL.path }
                .sorted(),
            summary: summary,
            items: items
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            try? data.write(to: snapshotURL)
        }
    }

    private func loadPersistedScanResult() {
        guard !ProcessInfo.processInfo.arguments.contains("--ui-test-fixture"),
              hasSystemScanAccess,
              let rootURL else {
            self.phase = .idle
            return
        }
        let rootPaths = authorizedRoots.map { $0.standardizedFileURL.path }.sorted()
        guard let data = try? Data(contentsOf: snapshotURL),
              let snapshot = try? JSONDecoder().decode(ScanSnapshot.self, from: data),
              snapshot.authorizedRootPaths == rootPaths,
              snapshot.items.allSatisfy({ item in
                  authorizedRoots.contains { root in
                      CleanupPathPolicy.isSameOrDescendant(item.url, of: root)
                  }
              }),
              !snapshot.items.isEmpty else {
            self.phase = .idle
            return
        }
        self.items = snapshot.items
        self.summary = snapshot.summary
        self.phase = .complete
        refreshModuleSummaries()
        updateVolumeStats(for: rootURL)
    }

    func cancelScan() {
        scanTask?.cancel()
        scanTask = nil
        scanProgressStatus = nil
        moduleStatuses = SmartScanModuleStatus.initial
        items = []
        selectedIDs = []
        phase = .idle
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
        guard item.safety != .protected, !settings.isProtected(item.url) else { return }
        if selectedIDs.contains(item.id) { selectedIDs.remove(item.id) } else { selectedIDs.insert(item.id) }
    }

    func selectAll(in category: ScanCategory) {
        for item in items(in: category) where item.safety != .protected && !settings.isProtected(item.url) {
            selectedIDs.insert(item.id)
        }
    }

    func deselectAll(in category: ScanCategory) {
        selectedIDs.subtract(items(in: category).map(\.id))
    }

    func select(_ requestedItems: [ScanItem]) {
        let validIDs = Set(items.map(\.id))
        for item in requestedItems
            where validIDs.contains(item.id)
                && item.safety != .protected
                && !settings.isProtected(item.url) {
            selectedIDs.insert(item.id)
        }
    }

    func deselect(_ requestedItems: [ScanItem]) {
        selectedIDs.subtract(requestedItems.map(\.id))
    }

    func toggleProtection(_ item: ScanItem) {
        settings.toggleProtection(for: item.url)
        selectedIDs.remove(item.id)
    }

    func clearProtectedItems() {
        settings.clearProtectedPaths()
    }

    func reveal(_ item: ScanItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }

    func cleanSelected(isPro: Bool) async {
        await clean(selectedItems, isPro: isPro)
    }

    func clean(_ requestedItems: [ScanItem], isPro: Bool) async {
        guard phase != .cleaning else { return }
        let requestedIDs = Set(requestedItems.map(\.id))
        let selection = items.filter {
            requestedIDs.contains($0.id)
                && selectedIDs.contains($0.id)
                && $0.safety != .protected
                && !settings.isProtected($0.url)
        }
        guard !selection.isEmpty else { return }
        let selectionBytes = selection.reduce(Int64(0)) {
            $0 + $1.size
        }
        if !isPro && selectionBytes > quota.remainingBytes {
            showUpgrade = true
            return
        }
        phase = .cleaning
        cleanupOutcome = nil
        let progressVisibleUntil = Date().addingTimeInterval(0.7)
        let roots = authorizedRoots
        let scopedRoots = startAccessingSecurityScopes(roots)
        defer { Self.stopAccessingSecurityScopes(scopedRoots) }
        let outcome = await cleaner.moveToTrash(
            items: selection,
            authorizedRoots: roots,
            protectedRuntimeRoots: [Bundle.main.bundleURL]
        ) { [weak self] event in
            await self?.receiveCleanupEvent(event)
        }
        cleanupOutcome = outcome
        if outcome.reclaimedBytes > 0 {
            quota.record(bytes: outcome.reclaimedBytes)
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
