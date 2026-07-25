import Foundation

actor CleanupService {
    private let fileManager: FileManager
    private let maxConcurrentOperations: Int

    init(fileManager: FileManager = .default, maxConcurrentOperations: Int = 4) {
        self.fileManager = fileManager
        self.maxConcurrentOperations = max(1, maxConcurrentOperations)
    }

    func moveToTrash(
        items: [ScanItem],
        authorizedRoots: [URL]? = nil,
        protectedRuntimeRoots: [URL] = [],
        progress: (@Sendable (CleanupServiceEvent) async -> Void)? = nil
    ) async -> CleanupOutcome {
        let cleanupFileManager = fileManager
        var visitedPaths = Set<String>()
        var preliminaryFailures: [CleanupFailure] = []
        let workItems = items.filter { item in
            guard item.safety != .protected else { return false }
            guard visitedPaths.insert(item.url.standardizedFileURL.path).inserted else { return false }
            guard let authorizedRoots else { return true }
            switch CleanupPathPolicy.decision(
                for: item.url,
                authorizedRoots: authorizedRoots,
                protectedRuntimeRoots: protectedRuntimeRoots,
                fileManager: cleanupFileManager
            ) {
            case .allowed:
                return true
            case .denied(let message):
                preliminaryFailures.append(CleanupFailure(url: item.url, message: message))
                return false
            }
        }

        let startedAt = Date()
        await progress?(.started(totalItems: workItems.count, at: startedAt))
        guard !workItems.isEmpty else {
            return CleanupOutcome(reclaimedBytes: 0, removedURLs: [], failures: preliminaryFailures)
        }

        let operationLimit = min(maxConcurrentOperations, workItems.count)
        var results: [WorkResult] = []
        var nextIndex = 0

        await withTaskGroup(of: WorkResult.self) { group in
            func enqueue(_ index: Int) {
                let item = workItems[index]
                let progressItem = CleanupProgressItem(
                    id: item.id,
                    displayName: item.displayName,
                    containerPath: item.url.deletingLastPathComponent().path(percentEncoded: false),
                    position: index + 1,
                    startedAt: .now,
                    state: .active
                )

                group.addTask(priority: .userInitiated) {
                    await progress?(.processing(progressItem))
                    return Self.moveToTrash(item, progressItem: progressItem, fileManager: cleanupFileManager)
                }
            }

            while nextIndex < operationLimit {
                enqueue(nextIndex)
                nextIndex += 1
            }

            while let result = await group.next() {
                results.append(result)
                switch result.result {
                case .success:
                    await progress?(.succeeded(result.progressItem, reclaimedBytes: result.item.size))
                case .failure(let message):
                    await progress?(.failed(result.progressItem, message: message))
                }

                if nextIndex < workItems.count {
                    enqueue(nextIndex)
                    nextIndex += 1
                }
            }
        }

        results.sort { $0.progressItem.position < $1.progressItem.position }
        var reclaimed: Int64 = 0
        var removed: [URL] = []
        var failures = preliminaryFailures

        for result in results {
            switch result.result {
            case .success:
                reclaimed += result.item.size
                removed.append(result.item.url)
            case .failure(let message):
                failures.append(CleanupFailure(url: result.item.url, message: message))
            }
        }

        return CleanupOutcome(reclaimedBytes: reclaimed, removedURLs: removed, failures: failures)
    }

    private nonisolated static func moveToTrash(
        _ item: ScanItem,
        progressItem: CleanupProgressItem,
        fileManager: FileManager
    ) -> WorkResult {
        guard fileManager.fileExists(atPath: item.url.path) else {
            return WorkResult(
                item: item,
                progressItem: progressItem,
                result: .failure(AppText.text(.fileNoLongerExists))
            )
        }

        do {
            var trashedURL: NSURL?
            try fileManager.trashItem(at: item.url, resultingItemURL: &trashedURL)
            return WorkResult(item: item, progressItem: progressItem, result: .success)
        } catch {
            return WorkResult(item: item, progressItem: progressItem, result: .failure(error.localizedDescription))
        }
    }

    private struct WorkResult: Sendable {
        enum Result: Sendable {
            case success
            case failure(String)
        }

        let item: ScanItem
        let progressItem: CleanupProgressItem
        let result: Result
    }
}
