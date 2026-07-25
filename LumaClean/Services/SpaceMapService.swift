import Foundation

actor SpaceMapService {
    func scan(
        root: URL,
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

        var results: [SpaceMapItem] = []
        let total = max(1, children.count)
        for (index, child) in children.enumerated() {
            try Task.checkCancellation()
            let values = try? child.resourceValues(forKeys: Set(keys))
            guard values?.isSymbolicLink != true,
                  values?.isDirectory == true || values?.isRegularFile == true else {
                continue
            }
            let isDirectory = values?.isDirectory == true
            let size = isDirectory
                ? Self.directorySize(at: child)
                : Int64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
            results.append(SpaceMapItem(
                url: child,
                size: max(0, size),
                isDirectory: isDirectory,
                isHidden: values?.isHidden == true || child.lastPathComponent.hasPrefix(".")
            ))
            await progress(Double(index + 1) / Double(total))
        }
        return results.sorted { $0.size > $1.size }
    }

    private nonisolated static func directorySize(at root: URL) -> Int64 {
        let keys: [URLResourceKey] = [
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey
        ]
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: keys,
            options: [.skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else { return 0 }
        var total: Int64 = 0
        var visited = 0
        for case let url as URL in enumerator {
            visited += 1
            if visited.isMultiple(of: 200), Task.isCancelled { break }
            let values = try? url.resourceValues(forKeys: Set(keys))
            guard values?.isRegularFile == true, values?.isSymbolicLink != true else { continue }
            total += Int64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
        }
        return total
    }
}
