import Foundation

enum MaintenanceTaskType: String, CaseIterable, Identifiable, Sendable {
    case flushDnsCache
    case purgeRamMemory
    case reindexSpotlight
    case rebuildLaunchServices

    var id: String { rawValue }

    var titleKey: AppTextKey {
        switch self {
        case .flushDnsCache: return .flushDnsCache
        case .purgeRamMemory: return .purgeRamMemory
        case .reindexSpotlight: return .reindexSpotlight
        case .rebuildLaunchServices: return .rebuildLaunchServices
        }
    }
}

actor MaintenanceService {
    static let shared = MaintenanceService()

    func execute(task: MaintenanceTaskType) async -> Bool {
        // These operations require privileges that a Mac App Store sandboxed app
        // cannot obtain. Returning immediately avoids blocking on processes that
        // will predictably fail and prevents the UI from reporting false success.
        _ = task
        return false
    }
}
