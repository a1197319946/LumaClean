import Foundation

enum ScanCategory: String, Codable, CaseIterable, Identifiable {
    case systemCache
    case appUpdaterCache
    case xcodeJunk
    case packageCache
    case downloadsInstallers
    case trash
    case browserCache
    case projectBuildCache
    case systemLogs
    case mailAttachments
    case iosBackups
    case chatCaches
    case privacyData
    case browserExtensions
    case quarantineItems
    case loginItems
    case backgroundItems
    case appLeftovers
    case applicationBundles
    case largeFiles
    case oldFiles
    case duplicateFiles
    case similarImages
    case dockerData
    case timeMachineSnapshots
    case unusedLanguageFiles
    case malwareSignals

    var id: String { rawValue }

    var title: String {
        switch self {
        case .systemCache: return AppText.text(.systemAppCaches)
        case .appUpdaterCache: return AppText.text(.appUpdateCaches)
        case .xcodeJunk: return AppText.text(.xcodeData)
        case .packageCache: return AppText.text(.packageCaches)
        case .downloadsInstallers: return AppText.text(.downloadedInstallers)
        case .trash: return AppText.text(.trash)
        case .browserCache: return AppText.text(.browserCaches)
        case .projectBuildCache: return AppText.text(.projectBuildData)
        case .systemLogs: return AppText.text(.logs)
        case .mailAttachments: return AppText.text(.mailAttachments)
        case .iosBackups: return AppText.text(.iosBackups)
        case .chatCaches: return AppText.text(.chatAppCaches)
        case .privacyData: return AppText.text(.localPrivacyData)
        case .browserExtensions: return AppText.text(.browserExtensions)
        case .quarantineItems: return AppText.text(.quarantinedDownloads)
        case .loginItems: return AppText.text(.loginItems)
        case .backgroundItems: return AppText.text(.backgroundItems)
        case .appLeftovers: return AppText.text(.appLeftovers)
        case .applicationBundles: return AppText.text(.applications)
        case .largeFiles: return AppText.text(.largeFiles)
        case .oldFiles: return AppText.text(.oldFiles)
        case .duplicateFiles: return AppText.text(.duplicateFiles)
        case .similarImages: return AppText.text(.similarImages)
        case .dockerData: return AppText.text(.dockerData)
        case .timeMachineSnapshots: return AppText.text(.timeMachineSnapshots)
        case .unusedLanguageFiles: return AppText.text(.unusedLanguageFiles)
        case .malwareSignals: return AppText.text(.malwareSignals)
        }
    }

    var explanationKey: AppTextKey {
        switch self {
        case .systemCache: return .reCreatableCachesProducedByMacOsAndApplications
        case .appUpdaterCache: return .downloadedUpdateDataThatCanBeFetchedAgain
        case .xcodeJunk: return .derivedDataDocumentationCachesAndDeviceSupportFiles
        case .packageCache: return .packageManagerDownloadsAndDependencyCaches
        case .downloadsInstallers: return .largeInstallersAndArchivesInDownloads
        case .trash: return .itemsAlreadyPlacedInTheCurrentUserSTrash
        case .browserCache: return .browserCachesThatAreReCreatedDuringNormalUse
        case .projectBuildCache: return .buildAndDependencyFoldersThatProjectsCanRebuild
        case .systemLogs: return .userLevelDiagnosticLogsReviewAnythingNeededForTroubleshooting
        case .mailAttachments: return .locallyCachedMailAttachmentsThatMayBeDownloadedAgain
        case .iosBackups: return .localIphoneAndIpadBackupsThatRequireCarefulReview
        case .chatCaches: return .localChatApplicationCachesPreferTheAppSOwnStorageManager
        case .privacyData: return .localBrowserSiteDataAndServiceWorkerCaches
        case .browserExtensions: return .installedBrowserExtensionFoldersForManualReview
        case .quarantineItems: return .internetDownloadsMarkedByMacOsQuarantine
        case .loginItems: return .itemsConfiguredToStartWhenYouSignIn
        case .backgroundItems: return .userAgentsAndBackgroundComponents
        case .appLeftovers: return .supportFilesAssociatedWithRemovedApplications
        case .applicationBundles: return .installedAppBundlesAndTheirStorageFootprint
        case .largeFiles: return .personalFilesLargeEnoughToReviewIndividually
        case .oldFiles: return .filesNotOpenedForAtLeastSixMonths
        case .duplicateFiles: return .byteForByteIdenticalFilesWithOneCopyProtected
        case .similarImages: return .visuallySimilarImagesFoundUsingOnDeviceAnalysis
        case .dockerData: return .dockerVirtualMachineAndContainerDataManageItInDockerDesktop
        case .timeMachineSnapshots: return .localSnapshotsAreShownForAwarenessAndAreNotDeletedHere
        case .unusedLanguageFiles: return .unusedLanguagesInApplications
        case .malwareSignals: return .suspiciousLaunchSignals
        }
    }

    var explanation: String { AppText.text(explanationKey) }

    var symbol: String {
        switch self {
        case .systemCache: return "sparkles"
        case .appUpdaterCache: return "arrow.triangle.2.circlepath"
        case .xcodeJunk: return "hammer"
        case .packageCache: return "shippingbox"
        case .downloadsInstallers: return "tray.and.arrow.down"
        case .trash: return "trash"
        case .browserCache: return "globe"
        case .projectBuildCache: return "curlybraces.square"
        case .systemLogs: return "doc.text.magnifyingglass"
        case .mailAttachments: return "paperclip"
        case .iosBackups: return "iphone"
        case .chatCaches: return "message"
        case .privacyData: return "eye.slash"
        case .browserExtensions: return "puzzlepiece.extension"
        case .quarantineItems: return "exclamationmark.shield"
        case .loginItems: return "power"
        case .backgroundItems: return "gearshape.2"
        case .appLeftovers: return "app.dashed"
        case .applicationBundles: return "app.badge"
        case .largeFiles: return "externaldrive.fill"
        case .oldFiles: return "clock.arrow.circlepath"
        case .duplicateFiles: return "square.on.square"
        case .similarImages: return "photo.stack"
        case .dockerData: return "shippingbox.circle"
        case .timeMachineSnapshots: return "clock.arrow.circlepath"
        case .unusedLanguageFiles: return "character.book.closed"
        case .malwareSignals: return "shield.trianglebadge.exclamationmark"
        }
    }

    var section: AppSection {
        switch self {
        case .systemCache, .appUpdaterCache, .xcodeJunk, .packageCache, .downloadsInstallers,
             .trash, .browserCache, .projectBuildCache, .systemLogs, .mailAttachments,
             .iosBackups, .chatCaches, .dockerData, .timeMachineSnapshots, .unusedLanguageFiles:
            return .cleanupCenter
        case .privacyData, .browserExtensions, .quarantineItems, .malwareSignals:
            return .security
        case .loginItems, .backgroundItems:
            return .startup
        case .appLeftovers, .applicationBundles:
            return .applications
        case .largeFiles, .oldFiles, .duplicateFiles, .similarImages:
            return .organizer
        }
    }

    var isAutomaticallySelectable: Bool {
        switch self {
        case .systemCache, .appUpdaterCache, .browserCache, .projectBuildCache:
            return true
        default:
            return false
        }
    }
}

enum SmartScanModule: String, CaseIterable, Identifiable, Sendable {
    case cleanup
    case security
    case startup
    case applications
    case updater
    case organizer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cleanup: return AppText.text(.cleanup)
        case .security: return AppText.text(.security)
        case .startup: return AppText.text(.performance)
        case .applications: return AppText.text(.applications)
        case .updater: return AppText.text(.appUpdater)
        case .organizer: return AppText.text(.fileClutter)
        }
    }

    var symbol: String {
        switch self {
        case .cleanup: return "sparkles"
        case .security: return "checkmark.shield"
        case .startup: return "bolt"
        case .applications: return "app.badge"
        case .updater: return "arrow.triangle.2.circlepath"
        case .organizer: return "square.grid.2x2"
        }
    }

    var section: AppSection {
        switch self {
        case .cleanup: return .cleanupCenter
        case .security: return .security
        case .startup: return .startup
        case .applications: return .applications
        case .updater: return .updater
        case .organizer: return .organizer
        }
    }

    var supportsAutomaticSelection: Bool {
        self == .cleanup
    }
}

enum SmartScanModulePhase: Equatable, Sendable {
    case waiting
    case scanning
    case complete
    case needsReview
    case failed(String)
}

struct SmartScanModuleStatus: Identifiable, Equatable, Sendable {
    let module: SmartScanModule
    var phase: SmartScanModulePhase = .waiting
    var itemCount = 0
    var bytes: Int64 = 0
    var currentFileName = ""
    var currentContainerPath = ""

    var id: SmartScanModule { module }

    static var initial: [SmartScanModuleStatus] {
        SmartScanModule.allCases.map { SmartScanModuleStatus(module: $0) }
    }
}

enum SmartScanModuleEvent: Sendable {
    case started(SmartScanModule, fileName: String, containerPath: String)
    case progressed(SmartScanModule, fileName: String, containerPath: String)
    case completed(SmartScanModule, items: [ScanItem])
    case failed(SmartScanModule, message: String)
}

enum SafetyLevel: String, Codable {
    case safe
    case review
    case protected

    var title: String {
        switch self {
        case .safe: return AppText.text(.safeToRemove)
        case .review: return AppText.text(.reviewNeeded)
        case .protected: return AppText.text(.protected)
        }
    }
}

struct ScanItem: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let url: URL
    let size: Int64
    let modifiedAt: Date?
    let lastAccessedAt: Date?
    let category: ScanCategory
    let safety: SafetyLevel
    private let customReason: String?
    let reasonKey: AppTextKey?
    let duplicateGroup: String?

    init(
        id: UUID = UUID(),
        url: URL,
        size: Int64,
        modifiedAt: Date?,
        lastAccessedAt: Date? = nil,
        category: ScanCategory,
        safety: SafetyLevel,
        reason: String,
        duplicateGroup: String? = nil
    ) {
        self.id = id
        self.url = url
        self.size = size
        self.modifiedAt = modifiedAt
        self.lastAccessedAt = lastAccessedAt
        self.category = category
        self.safety = safety
        self.customReason = reason
        self.reasonKey = nil
        self.duplicateGroup = duplicateGroup
    }

    init(
        id: UUID = UUID(),
        url: URL,
        size: Int64,
        modifiedAt: Date?,
        lastAccessedAt: Date? = nil,
        category: ScanCategory,
        safety: SafetyLevel,
        reasonKey: AppTextKey,
        duplicateGroup: String? = nil
    ) {
        self.id = id
        self.url = url
        self.size = size
        self.modifiedAt = modifiedAt
        self.lastAccessedAt = lastAccessedAt
        self.category = category
        self.safety = safety
        self.customReason = nil
        self.reasonKey = reasonKey
        self.duplicateGroup = duplicateGroup
    }

    var displayName: String { url.lastPathComponent }
    var reason: String {
        if let reasonKey { return AppText.text(reasonKey) }
        return customReason ?? category.explanation
    }
}

struct ScanSummary: Codable, Equatable {
    var rootName: String
    var filesScanned: Int
    var totalBytesScanned: Int64
    var safeBytes: Int64
    var reviewBytes: Int64
    var protectedBytes: Int64
    var startedAt: Date
    var finishedAt: Date

    static let empty = ScanSummary(
        rootName: "—",
        filesScanned: 0,
        totalBytesScanned: 0,
        safeBytes: 0,
        reviewBytes: 0,
        protectedBytes: 0,
        startedAt: .now,
        finishedAt: .now
    )

    var reclaimableBytes: Int64 { safeBytes + reviewBytes }
}

struct ScanOutput {
    var items: [ScanItem]
    var summary: ScanSummary
}

enum ScanProgressStage: Equatable, Sendable {
    case discovering
    case cleanup
    case security
    case startup
    case applications
    case comparingDuplicates
    case analyzingImages
    case finalizing

    var title: String {
        switch self {
        case .discovering: return AppText.text(.discoveringFiles)
        case .cleanup: return AppText.text(.findingCleanupOpportunities)
        case .security: return AppText.text(.reviewingLocalSecuritySignals)
        case .startup: return AppText.text(.checkingStartupItems)
        case .applications: return AppText.text(.readingApplications)
        case .comparingDuplicates: return AppText.text(.checkingForDuplicates)
        case .analyzingImages: return AppText.text(.comparingSimilarImages)
        case .finalizing: return AppText.text(.preparingRecommendations)
        }
    }

    var module: SmartScanModule {
        switch self {
        case .discovering, .cleanup: return .cleanup
        case .security: return .security
        case .startup: return .startup
        case .applications: return .applications
        case .comparingDuplicates, .analyzingImages, .finalizing: return .organizer
        }
    }
}

struct ScanProgressStatus: Equatable, Sendable {
    let stage: ScanProgressStage
    let fractionCompleted: Double
    let filesDiscovered: Int
    let completedStageItems: Int
    let totalStageItems: Int?
    let currentFileName: String
    let currentContainerPath: String
    let startedAt: Date
}

struct CleanupRecord: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let bytesReclaimed: Int64
    let itemCount: Int

    init(id: UUID = UUID(), date: Date = .now, bytesReclaimed: Int64, itemCount: Int) {
        self.id = id
        self.date = date
        self.bytesReclaimed = bytesReclaimed
        self.itemCount = itemCount
    }
}

struct ScanActivityRecord: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let filesScanned: Int
    let recommendationCount: Int
    let recommendationBytes: Int64
    let duration: TimeInterval

    init(
        id: UUID = UUID(),
        date: Date = .now,
        filesScanned: Int,
        recommendationCount: Int,
        recommendationBytes: Int64,
        duration: TimeInterval
    ) {
        self.id = id
        self.date = date
        self.filesScanned = filesScanned
        self.recommendationCount = recommendationCount
        self.recommendationBytes = recommendationBytes
        self.duration = duration
    }
}

struct CleanupFailure: Identifiable, Equatable {
    let id = UUID()
    let url: URL
    let message: String
}

struct CleanupOutcome: Equatable {
    var reclaimedBytes: Int64
    var removedURLs: [URL]
    var failures: [CleanupFailure]
}

enum CleanupProgressItemState: Equatable, Sendable {
    case active
    case succeeded
    case failed(String)
}

struct CleanupProgressItem: Identifiable, Equatable, Sendable {
    let id: UUID
    let displayName: String
    let containerPath: String
    let position: Int
    let startedAt: Date
    var state: CleanupProgressItemState
}

struct CleanupProgress: Equatable, Sendable {
    let totalItems: Int
    let startedAt: Date
    var completedItems = 0
    var succeededItems = 0
    var failedItems = 0
    var reclaimedBytes: Int64 = 0
    var activeItems: [CleanupProgressItem] = []
    var recentItems: [CleanupProgressItem] = []

    var fractionCompleted: Double {
        guard totalItems > 0 else { return 0 }
        return min(1, Double(completedItems) / Double(totalItems))
    }
}

enum CleanupServiceEvent: Sendable {
    case started(totalItems: Int, at: Date)
    case processing(CleanupProgressItem)
    case succeeded(CleanupProgressItem, reclaimedBytes: Int64)
    case failed(CleanupProgressItem, message: String)
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return AppText.text(.system)
        case .light: return AppText.text(.light)
        case .dark: return AppText.text(.dark)
        }
    }
}

extension Int64 {
    var formattedBytes: String {
        ByteCountFormatter.string(fromByteCount: self, countStyle: .file)
    }
}
