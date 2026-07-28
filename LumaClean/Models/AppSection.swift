import Foundation

enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case overview
    case smartScan
    case cleanupCenter
    case security
    case startup
    case applications
    case updater
    case extensions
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
        case .updater: return AppText.text(.appUpdater)
        case .extensions: return AppText.text(.extensions)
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
        case .updater: return "arrow.triangle.2.circlepath"
        case .extensions: return "puzzlepiece.extension"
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
        case .smartScan: return AppText.text(.oneScanFiveFocusedReviews)
        case .cleanupCenter: return AppText.text(.cachesLogsDownloadsAndBuildData)
        case .security: return AppText.text(.downloadsExtensionsAndLocalPrivacyData)
        case .startup: return AppText.text(.loginItemsAndBackgroundAgents)
        case .applications: return AppText.text(.installedAppsAndAssociatedLeftovers)
        case .updater: return AppText.text(.inAppUpdates)
        case .extensions: return AppText.text(.extensionManagerDescription)
        case .organizer: return AppText.text(.largeOldByteIdenticalAndVisuallySimilarPersonalFiles)
        case .spaceMap: return AppText.text(.drillIntoFolderStorageUsage)
        case .activity: return AppText.text(.completedCleanups)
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
        case .organizer: return .organizer
        default: return nil
        }
    }
}
