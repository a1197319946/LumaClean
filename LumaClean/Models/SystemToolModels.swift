import Foundation

enum InstalledApplicationSource: String, Hashable, Sendable {
    case appStore
    case selfUpdating
    case manual

    var title: String {
        switch self {
        case .appStore: return AppText.text(.macAppStore)
        case .selfUpdating: return AppText.text(.inAppUpdates)
        case .manual: return AppText.text(.manualUpdates)
        }
    }

    var symbol: String {
        switch self {
        case .appStore: return "apple.logo"
        case .selfUpdating: return "arrow.triangle.2.circlepath"
        case .manual: return "safari"
        }
    }
}

struct InstalledApplication: Identifiable, Hashable, Sendable {
    let url: URL
    let name: String
    let bundleIdentifier: String?
    let version: String
    let build: String?
    let source: InstalledApplicationSource
    let size: Int64
    let lastUsedAt: Date?
    let modifiedAt: Date?

    var id: String { url.standardizedFileURL.path }
    var isUnused: Bool {
        let ageThreshold: TimeInterval = 180 * 24 * 60 * 60
        if let lastUsedAt {
            return Date().timeIntervalSince(lastUsedAt) >= ageThreshold
        }
        guard size >= 200 * 1_024 * 1_024,
              let modifiedAt else {
            return false
        }
        return Date().timeIntervalSince(modifiedAt) >= ageThreshold
    }
}

struct SpaceMapItem: Identifiable, Hashable, Sendable {
    let url: URL
    let size: Int64
    let isDirectory: Bool
    let isHidden: Bool

    var id: String { url.standardizedFileURL.path }
    var name: String { url.lastPathComponent.isEmpty ? url.path : url.lastPathComponent }
    var symbol: String {
        if isDirectory { return isHidden ? "folder.badge.questionmark" : "folder.fill" }
        return "doc.fill"
    }
}

struct SpaceMapIndex: Sendable {
    struct Node: Sendable {
        let name: String
        let parentIndex: Int
        var firstChildIndex: Int
        let nextSiblingIndex: Int
        var totalSize: Int64
        let isDirectory: Bool
        let isHidden: Bool
    }

    let root: URL
    let nodes: [Node]

    var itemCount: Int { max(0, nodes.count - 1) }

    func children(of directory: URL) -> [SpaceMapItem] {
        let normalizedDirectory = directory.standardizedFileURL
        guard let directoryIndex = nodeIndex(for: normalizedDirectory) else {
            return []
        }

        var childIndices: [Int] = []
        var childIndex = nodes[directoryIndex].firstChildIndex
        while childIndex >= 0 {
            childIndices.append(childIndex)
            childIndex = nodes[childIndex].nextSiblingIndex
        }
        childIndices.sort {
            let lhs = nodes[$0]
            let rhs = nodes[$1]
            if lhs.totalSize != rhs.totalSize {
                return lhs.totalSize > rhs.totalSize
            }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }

        return childIndices.map {
            let node = nodes[$0]
            return SpaceMapItem(
                url: normalizedDirectory.lumaAppending(
                    path: node.name,
                    directoryHint: node.isDirectory ? .isDirectory : .notDirectory
                ),
                size: node.totalSize,
                isDirectory: node.isDirectory,
                isHidden: node.isHidden
            )
        }
    }

    private func nodeIndex(for directory: URL) -> Int? {
        let rootPath = root.standardizedFileURL.path
        let directoryPath = directory.path
        if directoryPath == rootPath { return 0 }

        let descendantPrefix = rootPath == "/" ? "/" : rootPath + "/"
        guard directoryPath.hasPrefix(descendantPrefix) else { return nil }
        let relativePath = directoryPath.dropFirst(descendantPrefix.count)
        var currentIndex = 0
        for component in relativePath.split(separator: "/") {
            var childIndex = nodes[currentIndex].firstChildIndex
            var matchingIndex: Int?
            while childIndex >= 0 {
                let child = nodes[childIndex]
                if child.isDirectory && child.name == component {
                    matchingIndex = childIndex
                    break
                }
                childIndex = child.nextSiblingIndex
            }
            guard let matchingIndex else { return nil }
            currentIndex = matchingIndex
        }
        return currentIndex
    }
}

enum SpaceMapPhase: Equatable {
    case idle
    case scanning
    case complete
    case failed(String)
}

struct CloudStorageLocation: Identifiable, Hashable {
    let name: String
    let url: URL
    let symbol: String
    let isAvailable: Bool

    var id: String { name }
}
