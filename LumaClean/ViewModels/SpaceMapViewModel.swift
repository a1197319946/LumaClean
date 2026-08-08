import AppKit
import Foundation

@MainActor
final class SpaceMapViewModel: ObservableObject {
    @Published private(set) var phase: SpaceMapPhase = .idle
    @Published private(set) var progress: Double = 0
    @Published private(set) var scanTargetURL = URL(fileURLWithPath: "/", isDirectory: true)
    @Published private(set) var rootURL: URL?
    @Published private(set) var currentURL: URL?
    @Published private(set) var history: [URL] = []
    @Published private(set) var items: [SpaceMapItem] = []
    @Published private(set) var scanDuration: TimeInterval?
    @Published var selectedPaths = Set<String>()
    @Published var cleanupMessage: String?

    private let service: SpaceMapService
    private var task: Task<Void, Never>?
    private var securityScopeRoot: URL?
    private var index: SpaceMapIndex?
    private var knownRestrictedItems: [ScanItem] = []

    init(service: SpaceMapService = SpaceMapService()) {
        self.service = service
    }

    deinit { task?.cancel() }

    var selectedItems: [SpaceMapItem] {
        items.filter { selectedPaths.contains($0.id) }
    }

    var selectedBytes: Int64 {
        selectedItems.reduce(0) { $0 + $1.size }
    }

    func scan(
        root: URL,
        securityScopeRoot explicitScopeRoot: URL? = nil,
        knownRestrictedItems explicitKnownItems: [ScanItem]? = nil
    ) {
        task?.cancel()
        if let explicitKnownItems {
            knownRestrictedItems = explicitKnownItems
        }
        scanTargetURL = root
        let isNewScope = explicitScopeRoot.map {
            $0.standardizedFileURL != securityScopeRoot?.standardizedFileURL
        } ?? false
        if isNewScope
            || rootURL == nil
            || !CleanupPathPolicy.isSameOrDescendant(root, of: rootURL ?? root) {
            rootURL = root
            history = [root]
        } else if history.last != root {
            history.append(root)
        }
        if let explicitScopeRoot {
            securityScopeRoot = explicitScopeRoot
        } else if securityScopeRoot == nil {
            securityScopeRoot = root
        }
        let activeScopeRoot = securityScopeRoot
        currentURL = root
        selectedPaths = []
        items = []
        index = nil
        progress = 0
        scanDuration = nil
        phase = .scanning
        task = Task { [weak self] in
            guard let self else { return }
            let startedAt = Date()
            let startedScope = activeScopeRoot?.startAccessingSecurityScopedResource() == true
            defer {
                if startedScope {
                    activeScopeRoot?.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let output = try await service.scan(
                    root: root,
                    knownRestrictedItems: knownRestrictedItems
                ) { [weak self] fraction in
                    await self?.receiveProgress(fraction)
                }
                guard !Task.isCancelled else { return }
                index = output
                items = output.children(of: root)
                progress = 1
                scanDuration = Date().timeIntervalSince(startedAt)
                phase = .complete
            } catch is CancellationError {
                phase = .idle
            } catch {
                phase = .failed(error.localizedDescription)
            }
        }
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = AppText.text(.chooseAFolderToScan)
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        scan(root: url, securityScopeRoot: url)
    }

    func selectStartupDisk() {
        scanTargetURL = URL(fileURLWithPath: "/", isDirectory: true)
    }

    func selectTarget(_ url: URL, securityScopeRoot: URL? = nil) {
        scanTargetURL = url
        if let securityScopeRoot {
            self.securityScopeRoot = securityScopeRoot
        }
    }

    private func receiveProgress(_ fraction: Double) {
        progress = fraction
    }

    func drillInto(_ item: SpaceMapItem) {
        guard item.isDirectory, let index else { return }
        currentURL = item.url
        history.append(item.url)
        selectedPaths = []
        items = index.children(of: item.url)
    }

    func goBack() {
        guard history.count > 1, let index else { return }
        history.removeLast()
        guard let parent = history.last else { return }
        currentURL = parent
        selectedPaths = []
        items = index.children(of: parent)
    }

    func toggle(_ item: SpaceMapItem) {
        if selectedPaths.contains(item.id) {
            selectedPaths.remove(item.id)
        } else {
            selectedPaths.insert(item.id)
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
        phase = .idle
        scanDuration = nil
    }

    func moveSelectedToTrash() async {
        guard let rootURL, !selectedItems.isEmpty else { return }
        let activeScopeRoot = securityScopeRoot ?? rootURL
        let startedScope = activeScopeRoot.startAccessingSecurityScopedResource()
        defer {
            if startedScope {
                activeScopeRoot.stopAccessingSecurityScopedResource()
            }
        }
        let scanItems = selectedItems.map {
            ScanItem(
                url: $0.url,
                size: $0.size,
                modifiedAt: nil,
                category: .largeFiles,
                safety: .review,
                reasonKey: .selectedInSpaceMap
            )
        }
        let outcome = await CleanupService().moveToTrash(
            items: scanItems,
            authorizedRoots: [activeScopeRoot],
            protectedRuntimeRoots: [Bundle.main.bundleURL]
        )
        cleanupMessage = AppText.format(
            .movedValueItemsToTrashValueItemsCouldNotBeMoved,
            outcome.removedURLs.count,
            outcome.failures.count
        )
        scan(root: rootURL, securityScopeRoot: activeScopeRoot)
    }
}

enum CloudStorageLocator {
    static func locations(home: URL = SystemPathResolver.currentUserHomeDirectory) -> [CloudStorageLocation] {
        let candidates: [(String, URL, String)] = [
            (
                "iCloud Drive",
                home.lumaAppending(path: "Library/Mobile Documents/com~apple~CloudDocs", directoryHint: .isDirectory),
                "icloud"
            ),
            (
                "Google Drive",
                home.lumaAppending(path: "Library/CloudStorage/GoogleDrive", directoryHint: .isDirectory),
                "externaldrive"
            ),
            (
                "OneDrive",
                home.lumaAppending(path: "Library/CloudStorage/OneDrive-Personal", directoryHint: .isDirectory),
                "externaldrive"
            ),
            (
                "Dropbox",
                home.lumaAppending(path: "Library/CloudStorage/Dropbox", directoryHint: .isDirectory),
                "shippingbox"
            )
        ]
        return candidates.map {
            CloudStorageLocation(
                name: $0.0,
                url: $0.1,
                symbol: $0.2,
                isAvailable: FileManager.default.fileExists(atPath: $0.1.path)
            )
        }
    }
}

extension SpaceMapViewModel {
    func injectSampleDataForRendering(_ sampleItems: [SpaceMapItem], root: URL) {
        self.items = sampleItems
        self.rootURL = root
        self.currentURL = root
        self.scanTargetURL = root
        self.phase = .complete
        self.progress = 1.0
        self.scanDuration = 1.5
    }
}
