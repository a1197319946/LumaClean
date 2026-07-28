import Foundation

actor SpaceMapService {
    func scan(
        root: URL,
        knownRestrictedItems: [ScanItem] = [],
        progress: @escaping @Sendable (Double) async -> Void = { _ in }
    ) async throws -> [SpaceMapItem] {
        let keys: [URLResourceKey] = [
            .isDirectoryKey,
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .isHiddenKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey
        ]
        guard let children = try? FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: keys,
            options: []
        ) else {
            throw CocoaError(.fileReadNoPermission)
        }

        let operationLimit = min(4, children.count)
        var nextIndex = 0
        var completed = 0
        var results: [SpaceMapItem] = []
        try await withThrowingTaskGroup(of: SpaceMapItem?.self) { group in
            while nextIndex < operationLimit {
                let child = children[nextIndex]
                let knownBytes = Self.knownRestrictedBytes(
                    under: child,
                    items: knownRestrictedItems
                )
                group.addTask(priority: .utility) {
                    try Self.measureItem(
                        at: child,
                        keys: Set(keys),
                        knownRestrictedBytes: knownBytes
                    )
                }
                nextIndex += 1
            }
            while let item = try await group.next() {
                try Task.checkCancellation()
                completed += 1
                if let item { results.append(item) }
                await progress(Double(completed) / Double(max(1, children.count)))
                if nextIndex < children.count {
                    let child = children[nextIndex]
                    let knownBytes = Self.knownRestrictedBytes(
                        under: child,
                        items: knownRestrictedItems
                    )
                    group.addTask(priority: .utility) {
                        try Self.measureItem(
                            at: child,
                            keys: Set(keys),
                            knownRestrictedBytes: knownBytes
                        )
                    }
                    nextIndex += 1
                }
            }
        }
        return results.sorted { $0.size > $1.size }
    }

    private nonisolated static func measureItem(
        at url: URL,
        keys: Set<URLResourceKey>,
        knownRestrictedBytes: Int64
    ) throws -> SpaceMapItem? {
        try Task.checkCancellation()
        let values = try? url.resourceValues(forKeys: keys)
        guard values?.isSymbolicLink != true,
              values?.isDirectory == true || values?.isRegularFile == true else {
            return nil
        }
        let isDirectory = values?.isDirectory == true
        let size = isDirectory
            ? directorySize(at: url) + knownRestrictedBytes
            : Int64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
        return SpaceMapItem(
            url: url,
            size: max(0, size),
            isDirectory: isDirectory,
            isHidden: values?.isHidden == true || url.lastPathComponent.hasPrefix(".")
        )
    }

    private nonisolated static func directorySize(at root: URL) -> Int64 {
        max(4_096, FastDirectorySizer.allocatedSize(at: root))
    }

    private nonisolated static func knownRestrictedBytes(
        under root: URL,
        items: [ScanItem]
    ) -> Int64 {
        var seen = Set<String>()
        return items.reduce(Int64(0)) { total, item in
            let path = item.url.standardizedFileURL.path
            guard item.size > 0,
                  seen.insert(path).inserted,
                  CleanupPathPolicy.isSameOrDescendant(item.url, of: root),
                  FastDirectorySizer.isPrivacyRestrictedContainerData(item.url) else {
                return total
            }
            return total + item.size
        }
    }
}
