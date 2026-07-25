import AppKit
import Foundation

@MainActor
final class SpaceMapViewModel: ObservableObject {
    @Published private(set) var phase: SpaceMapPhase = .idle
    @Published private(set) var progress: Double = 0
    @Published private(set) var rootURL: URL?
    @Published private(set) var currentURL: URL?
    @Published private(set) var history: [URL] = []
    @Published private(set) var items: [SpaceMapItem] = []
    @Published var selectedPaths = Set<String>()
    @Published var cleanupMessage: String?

    private let service: SpaceMapService
    private var task: Task<Void, Never>?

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

    func scan(root: URL) {
        task?.cancel()
        if rootURL == nil || !CleanupPathPolicy.isSameOrDescendant(root, of: rootURL ?? root) {
            rootURL = root
            history = [root]
        } else if history.last != root {
            history.append(root)
        }
        currentURL = root
        selectedPaths = []
        items = []
        progress = 0
        phase = .scanning
        task = Task { [weak self] in
            guard let self else { return }
            do {
                let output = try await service.scan(root: root) { [weak self] fraction in
                    await self?.receiveProgress(fraction)
                }
                guard !Task.isCancelled else { return }
                items = output
                progress = 1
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
        scan(root: url)
    }

    private func receiveProgress(_ fraction: Double) {
        progress = fraction
    }

    func drillInto(_ item: SpaceMapItem) {
        guard item.isDirectory else { return }
        scan(root: item.url)
    }

    func goBack() {
        guard history.count > 1 else { return }
        history.removeLast()
        let parent = history.removeLast()
        scan(root: parent)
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
    }

    func moveSelectedToTrash() async {
        guard let rootURL, !selectedItems.isEmpty else { return }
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
            authorizedRoots: [rootURL],
            protectedRuntimeRoots: [Bundle.main.bundleURL]
        )
        cleanupMessage = AppText.format(
            .movedValueItemsToTrashValueItemsCouldNotBeMoved,
            outcome.removedURLs.count,
            outcome.failures.count
        )
        if let currentURL { scan(root: currentURL) }
    }
}

enum CloudStorageLocator {
    static func locations(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [CloudStorageLocation] {
        let candidates: [(String, URL, String)] = [
            (
                "iCloud Drive",
                home.appending(path: "Library/Mobile Documents/com~apple~CloudDocs", directoryHint: .isDirectory),
                "icloud"
            ),
            (
                "Google Drive",
                home.appending(path: "Library/CloudStorage/GoogleDrive", directoryHint: .isDirectory),
                "externaldrive"
            ),
            (
                "OneDrive",
                home.appending(path: "Library/CloudStorage/OneDrive-Personal", directoryHint: .isDirectory),
                "externaldrive"
            ),
            (
                "Dropbox",
                home.appending(path: "Library/CloudStorage/Dropbox", directoryHint: .isDirectory),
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
