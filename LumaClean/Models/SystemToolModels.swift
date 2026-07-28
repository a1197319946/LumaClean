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
