import Foundation

enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case overview
    case smartScan
    case cleanupCenter
    case security
    case startup
    case applications
    case organizer
    case spaceMap
    case activity
    case upgrade
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return AppText.text(.overview)
        case .smartScan: return AppText.text(.smartScan)
        case .cleanupCenter: return AppText.text(.cleanupCenter)
        case .security: return AppText.text(.securityReview)
        case .startup: return AppText.text(.startupManager)
        case .applications: return AppText.text(.applications)
        case .organizer: return AppText.text(.fileOrganizer)
        case .spaceMap: return AppText.text(.spaceMap)
        case .activity: return AppText.text(.activity)
        case .upgrade: return AppText.text(.lumacleanPro)
        case .settings: return AppText.text(.settings)
        }
    }

    var symbol: String {
        switch self {
        case .overview: return "chart.pie.fill"
        case .smartScan: return "sparkles"
        case .cleanupCenter: return "circle.grid.cross"
        case .security: return "checkmark.shield"
        case .startup: return "bolt"
        case .applications: return "app.badge"
        case .organizer: return "square.grid.2x2"
        case .spaceMap: return "circle.hexagongrid"
        case .activity: return "clock.arrow.circlepath"
        case .upgrade: return "crown.fill"
        case .settings: return "gearshape"
        }
    }

    var subtitle: String {
        switch self {
        case .overview: return AppText.text(.storageHealthAndRecentResults)
        case .smartScan: return AppText.text(.oneGuidedScanAcrossKeyModules)
        case .cleanupCenter: return AppText.text(.cachesLogsDownloadsAndBuildData)
        case .security: return AppText.text(.quarantinedDownloadsExtensionsAndLocalPrivacyData)
        case .startup: return AppText.text(.loginItemsAndBackgroundAgents)
        case .applications: return AppText.text(.installedAppsAndAssociatedLeftovers)
        case .organizer: return AppText.text(.fileOrganizerDescription)
        case .spaceMap: return AppText.text(.drillIntoFolderStorageUsage)
        case .activity: return AppText.text(.scansAndReversibleCleanupHistory)
        case .upgrade: return AppText.text(.unlockUnlimitedCleanup)
        case .settings: return AppText.text(.permissionsAppearanceAndProtection)
        }
    }
}
