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
    @Published private(set) var items: [ScanItem] = []
    @Published private(set) var summary: ScanSummary = .empty
    @Published private(set) var selectedIDs = Set<UUID>()
    @Published private(set) var rootURL: URL?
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

    func bootstrap() {
        let arguments = ProcessInfo.processInfo.arguments
        #if DEBUG
        if arguments.contains("--ui-test-fixture"), let url = try? UITestFixtureFactory.create() {
            rootURL = url
            phase = .idle
            return
        }
        if let index = arguments.firstIndex(of: "--fixture-path"), arguments.indices.contains(index + 1) {
            let url = URL(fileURLWithPath: arguments[index + 1], isDirectory: true)
            rootURL = url
            phase = .idle
            return
        }
        #endif
        do {
            if let restored = try permissions.restore() {
                rootURL = restored
            } else {
                rootURL = URL(fileURLWithPath: "/")
            }
            phase = .idle
        } catch {
            rootURL = URL(fileURLWithPath: "/")
            phase = .idle
        }
    }

    func resetToFullDisk() {
        permissions.clear()
        rootURL = URL(fileURLWithPath: "/")
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = AppText.text(.chooseAFolderToScan)
        panel.message = AppText.text(.lumacleanOnlyReceivesAccessToTheFolderYouSelect)
        panel.prompt = AppText.text(.useThisFolder)
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try permissions.save(url: url)
            rootURL = url
            startScan()
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    func startScan() {
        guard let rootURL else { chooseFolder(); return }
        scanTask?.cancel()
        phase = .scanning
        scanProgress = 0
        scanProgressStatus = nil
        moduleStatuses = SmartScanModuleStatus.initial
        items = []
        selectedIDs = []
        summary = .empty
        cleanupOutcome = nil
        let didStart = rootURL.startAccessingSecurityScopedResource()
        scanTask = Task { [weak self] in
            guard let self else { return }
            defer { if didStart { rootURL.stopAccessingSecurityScopedResource() } }
            do {
                let output = try await scanner.scan(
                    root: rootURL,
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
        guard phase != .cleaning else { return }
        let selection = selectedItems
        guard !selection.isEmpty else { return }
        if !isPro && selectedBytes > quota.remainingBytes {
            showUpgrade = true
            return
        }
        phase = .cleaning
        cleanupOutcome = nil
        let progressVisibleUntil = Date().addingTimeInterval(0.7)
        let didStart = rootURL?.startAccessingSecurityScopedResource() ?? false
        defer { if didStart { rootURL?.stopAccessingSecurityScopedResource() } }
        let outcome = await cleaner.moveToTrash(
            items: selection,
            authorizedRoots: rootURL.map { [$0] },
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
        items.removeAll { removed.contains($0.url.standardizedFileURL.path) }
        selectedIDs.removeAll()
        refreshModuleSummaries()
        summary.safeBytes = items.filter { $0.safety == .safe }.reduce(0) { $0 + $1.size }
        summary.reviewBytes = items.filter { $0.safety == .review }.reduce(0) { $0 + $1.size }
        let remainingDisplayTime = progressVisibleUntil.timeIntervalSinceNow
        if remainingDisplayTime > 0 {
            try? await Task.sleep(nanoseconds: UInt64(remainingDisplayTime * 1_000_000_000))
        }
        cleanupProgress = nil
        updateVolumeStats(for: rootURL ?? URL(fileURLWithPath: "/"))
        phase = .complete
    }

    func forgetFolder() {
        cancelScan()
        permissions.clear()
        rootURL = nil
        items = []
        selectedIDs = []
        summary = .empty
        moduleStatuses = SmartScanModuleStatus.initial
        volumeTotalBytes = 0
        volumeFreeBytes = 0
        cleanupProgress = nil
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
            let existingPaths = Set(items.map { $0.url.standardizedFileURL.path })
            items.append(contentsOf: moduleItems.filter {
                !existingPaths.contains($0.url.standardizedFileURL.path)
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
