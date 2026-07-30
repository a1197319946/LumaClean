import Foundation

enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case smartScan
    case cleanupCenter
    case security
    case startup
    case applications
    case updater
    case organizer
    case spaceMap
    case upgrade
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .smartScan: return AppText.text(.smartScan)
        case .cleanupCenter: return AppText.text(.cleanupCenter)
        case .security: return AppText.text(.securityReview)
        case .startup: return AppText.text(.startupManager)
        case .applications: return AppText.text(.applications)
        case .updater: return AppText.text(.appUpdater)
        case .organizer: return AppText.text(.fileOrganizer)
        case .spaceMap: return AppText.text(.spaceMap)
        case .upgrade: return AppText.text(.lumacleanPro)
        case .settings: return AppText.text(.settings)
        }
    }

    var symbol: String {
        switch self {
        case .smartScan: return "sparkles"
        case .cleanupCenter: return "circle.grid.cross"
        case .security: return "checkmark.shield"
        case .startup: return "bolt"
        case .applications: return "app.badge"
        case .updater: return "arrow.triangle.2.circlepath"
        case .organizer: return "square.grid.2x2"
        case .spaceMap: return "circle.hexagongrid"
        case .upgrade: return "crown.fill"
        case .settings: return "gearshape"
        }
    }

    var subtitle: String {
        switch self {
        case .smartScan: return AppText.text(.oneScanFiveFocusedReviews)
        case .cleanupCenter: return AppText.text(.cachesLogsDownloadsAndBuildData)
        case .security: return AppText.text(.downloadsExtensionsAndLocalPrivacyData)
        case .startup: return AppText.text(.loginItemsAndBackgroundAgents)
        case .applications: return AppText.text(.installedAppsAndAssociatedLeftovers)
        case .updater: return AppText.text(.inAppUpdates)
        case .organizer: return AppText.text(.largeOldByteIdenticalAndVisuallySimilarPersonalFiles)
        case .spaceMap: return AppText.text(.drillIntoFolderStorageUsage)
        case .upgrade: return AppText.text(.allProFeaturesAreUnlockedOnThisMac)
        case .settings: return AppText.text(.followTheSystemOrKeepLumacleanInLightOrDarkMode)
        }
    }

    var module: SmartScanModule? {
        switch self {
        case .cleanupCenter: return .cleanup
        case .security: return .security
        case .startup: return .startup
        case .applications: return .applications
        case .updater: return .updater
        case .organizer: return .organizer
        default: return nil
        }
    }
}
