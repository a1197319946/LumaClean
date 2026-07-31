import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case simplifiedChinese
    case english

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return AppText.text(.followSystem)
        case .simplifiedChinese: return AppText.text(.simplifiedChinese)
        case .english: return AppText.text(.english)
        }
    }

    var locale: Locale {
        switch self {
        case .system: return .autoupdatingCurrent
        case .simplifiedChinese: return Locale(identifier: "zh-Hans")
        case .english: return Locale(identifier: "en")
        }
    }
}

enum AppTextKey: String, CaseIterable, Codable, Sendable {
    case aLocalSyncedFolderWasDetected
    case aPassiveViewOfStorageHealthRecentScanResultsAndCleanupActivity
    case aPrivateTotalsOnlyHistoryOfSmartScansAndCompletedCleanups
    case accessIsGrantedByMacOsAndStoredAsASecurityScopedBookmarkOnThisMac
    case accessGranted
    case accessRequired
    case active
    case activity
    case addToProtectedList
    case allProFeaturesAreUnlockedOnThisMac
    case allValue
    case analysisHappensOnThisMacNoFilenamesOrFileContentsAreUploaded
    case analyzeLocalFiles
    case analyzeScanFolder
    case appBundlesFoundInTheSelectedFolder
    case appLanguage
    case appLeftovers
    case appStorePricesAreUnavailable
    case appUpdateCaches
    case appearance
    case applicationBundleReviewBeforeMovingToTrash
    case applicationBundleReviewItsVersionAndSourceBeforeMovingItToTrash
    case applicationRemoval
    case applicationReview
    case applicationView
    case applications
    case applicationsNotOpenedForAtLeastSixMonths
    case applicationsFolder
    case applyingSelectedRecommendations
    case apps
    case appsVersionsAndAssociatedFiles
    case available
    case back
    case backgroundItems
    case beforeContactingSupportNoteTheMacOsVersionLumacleanVersionSelectedFolderTypeAndTheExactMessageSh
    case bestOpportunities
    case bestReferenceKeptAutomatically
    case bestValue
    case billedMonthlyCancelAnytime
    case browserCaches
    case browserCachesThatAreReCreatedDuringNormalUse
    case browserExtensions
    case buildAndDependencyFoldersThatProjectsCanRebuild
    case byteForByteDuplicateAnotherCopyIsProtected
    case byteForByteIdenticalFilesWithOneCopyProtected
    case cacheFileThatItsAppCanRecreate
    case cachesLogsAndDeveloperData
    case cachesLogsDownloadsAndBuildData
    case cachesLogsDownloadsMailAttachmentsAndDeveloperData
    case cancel
    case changeFolder
    case changesAndContact
    case chatAppCaches
    case checkYourInternetConnectionAndAppStoreAccountThenTryAgain
    case checkingForDuplicates
    case checkingStartupAndBackgroundItems
    case checkingStartupItems
    case children
    case choose
    case chooseAFolder
    case chooseAFolderAndLumacleanWillExplainWhatIsUsingSpaceBeforeAnythingIsRemoved
    case chooseAFolderContainingApplicationsOrGrantAccessToYourApplicationsFolder
    case chooseAFolderToScan
    case chooseAScanFolderFirst
    case chooseFolder
    case chooseFolderScan
    case chooseItemsToRemoveInCleanup
    case chooseTheDisplayLanguageSystemFollowsThePrimaryMacOsLanguage
    case clickStartScanToAnalyzeThisModule
    case reviewWithProTools
    case cleaningInProgress
    case cleanup
    case cleanupCenter
    case cleanupCompleted
    case cleanupFinished
    case cleanupHistory
    case cleanupReview
    case cleanupSecurityStartupApplicationsAndFileClutterRunTogetherWithoutRemovingAnythingAutomatically
    case cleanups
    case clearActivity
    case clearHistory
    case clearLocalActivityHistory
    case clearProtectedList
    case close
    case cloudStorage
    case commonQuestions
    case comparingLargeOldDuplicateAndSimilarFiles
    case comparingSimilarImages
    case completedCleanups
    case completedCleanupsWillAppearHereWithoutStoringFilePaths
    case completedSmartScansAndCleanupsWillAppearHereWithoutStoringFilenamesOrPaths
    case contactLegalLumacleanAppForLegalQuestions
    case couldNotComplete
    case couldNotMove
    case currentFile
    case dark
    case dataCollection
    case deletionAndChoices
    case derivedDataDocumentationCachesAndDeviceSupportFiles
    case diagnosticLogThatIsNoLongerNeededForDailyUse
    case discoveringFiles
    case doNotUseLumacleanToAccessFilesYouDoNotOwnOrHavePermissionToManageInterfereWithSystemSecurityOrVi
    case dockerData
    case dockerVirtualMachineAndContainerDataManageItInDockerDesktop
    case doesLumacleanPermanentlyDeleteFiles
    case done
    case downloadedInstallers
    case downloadedUpdateDataThatCanBeFetchedAgain
    case downloadsExtensionsAndLocalPrivacyData
    case drillIntoFolderStorageUsage
    case duplicateFiles
    case duplicateGroupsAlwaysKeepOneCopyAndYouCanAddAnyItemToTheProtectedList
    case duplicates
    case eachModuleReportsItsResultAsSoonAsItFinishesYouCanStopSafelyAtAnyTime
    case effectiveDateJuly182026
    case emailSupportLumacleanAppOrVisitHttpsLumacleanAppSupportTypicalResponseTargetTwoBusinessDays
    case english
    case fileClutter
    case fileNoLongerExists
    case fileOrganizer
    case filesNotChangedForAtLeastSixMonths
    case filesNotOpenedForAtLeastSixMonths
    case filesStayRecoverableInTrash
    case filesStayRecoverableInTrash2
    case findingCleanupOpportunities
    case findingCleanupOpportunities2
    case focusedMaintenanceShortcuts
    case focusedShortcutsForCommonCleanupAndMaintenanceJobs
    case folder
    case folderAccess
    case folderAccessExpiredPleaseChooseTheFolderAgain
    case fullDiskRoot
    case followSystem
    case followTheSystemOrKeepLumacleanInLightOrDarkMode
    case forgetAccess
    case forgetSystemAccess
    case foundForReview
    case free
    case freeAllowanceValue
    case grantAccess
    case grantApplicationsFolderAccess
    case grantApplicationsFolderAccessDescription
    case grantHomeFolderAccess
    case grantHomeFolderAccessDescription
    case grantStartupDiskAccess
    case grantStartupDiskAccessDescription
    case grantTheRequestedSystemFolderToContinue
    case good
    case hiddenItem
    case history
    case homeFolder
    case howDoIRestorePro
    case inAppUpdates
    case individualReviewRequired
    case inspectLocalSyncedCopiesWithoutConnectingLumacleanToACloudAccountCloudOnlyFilesAndRemoteDeletion
    case installedAppBundlesAndTheirStorageFootprint
    case installedApplicationsVersionSourcesAndAssociatedLeftovers
    case installedAppsAndAssociatedLeftovers
    case installedBrowserExtensionFoldersForManualReview
    case internetDownloadsMarkedByMacOsQuarantine
    case inventory
    case iosBackups
    case itemsAlreadyPlacedInTheCurrentUserSTrash
    case itemsConfiguredToStartWhenYouSignIn
    case language
    case largeDuplicateFiles
    case largeFiles
    case largeInstallersAndArchivesInDownloads
    case largeOldByteIdenticalAndVisuallySimilarPersonalFiles
    case largeOldDuplicateAndSimilarFiles
    case largePersonalFileOpenOrRevealItBeforeRemoving
    case lastOpenedValue
    case lastSmartScanWasToday
    case lastSmartScanWasValueDaysAgo
    case lastSmartScanCheckedValueFilesInValue
    case lastUsed
    case library
    case light
    case loadingAppStorePrices
    case localBrowserSiteDataAndServiceWorkerCaches
    case localChatApplicationCachesPreferTheAppSOwnStorageManager
    case localData
    case localIphoneAndIpadBackupsThatRequireCarefulReview
    case localPrivacyData
    case localSecurityReview
    case localSnapshotsAreShownForAwarenessAndAreNotDeletedHere
    case locallyCachedMailAttachmentsThatMayBeDownloadedAgain
    case loginItems
    case loginItemsAndBackgroundAgents
    case loginItemsAndBackgroundComponentsThatCanAffectStartup
    case loginItemsAndUserAgents
    case logs
    case lowRisk
    case lowRiskItemsCanBeSelectedTogether
    case lowStorage
    case lumaclean
    case lumacleanCouldNotAccessTheSelectedFolderChooseItAgainInSettings
    case lumacleanCouldNotRememberThisFolder
    case lumacleanDoesNotCollectPersonalDataUsageAnalyticsAdvertisingIdentifiersDiagnosticsOrTrackingData
    case lumacleanIsAGeneralAudienceUtilityAndDoesNotKnowinglyCollectInformationFromChildrenOrAnyoneElse
    case lumacleanIsPrivateByDesignTheAppScansOnlyFoldersYouExplicitlySelectThroughTheMacOsFolderPickerFi
    case lumacleanNeedsPermissionThroughTheStandardMacOsFolderPicker
    case lumacleanOnlyReceivesAccessToTheFolderYouSelect
    case lumacleanPro
    case lumacleanProIsActive
    case lumacleanProvidesStorageAnalysisAndFileManagementRecommendationsOnAnAsAvailableBasisClassificati
    case lumacleanStoresYourAppearancePreferenceASecurityScopedBookmarkForTheFolderYouSelectedProtectedFi
    case lumacleanSupport
    case macAppStore
    case macAppStoreAppsMustBeRemovedInFinderOrLaunchpad
    case macintoshHd
    case macOsGrantsAccessOnlyThroughItsStandardFolderPicker
    case macStorageHealth
    case mailAttachments
    case makeSpaceKeepControl
    case manageSystemScanAccess
    case manageSubscription
    case manualUpdates
    case materialPolicyChangesWillBeReflectedInTheAppAndAtHttpsLumacleanAppPrivacyContactPrivacyLumaclean
    case measuringFolders
    case moveSelectedItemsToTrash
    case moveSelectedSmartScanItemsToTrash
    case moveSelectedSpaceMapItemsToTrash
    case moveToTrash
    case moveValueItemsToTrash
    case moved
    case movedValueItemsToTrashAndReclaimedValueValueItemsCouldNotBeMoved
    case moving
    case movingSelectedItemsToTrash
    case movingValueToTrash
    case needsAttention
    case newestCopyKeptAutomatically
    case noActionNeeded
    case noActivityYet
    case noApplicationsInThisScan
    case noCleanupHasBeenCompletedYetOverviewNeverStoresFilenames
    case noCleanupUsesTheSystemTrashOpenTrashInFinderToRestoreAnItem
    case noCleanupsYet
    case noFilenamesLeaveYourMac
    case noFilenamesOrFileContentsLeaveThisMac
    case noFolderSelected
    case noLocalRisksFound
    case noSoftwareUpdateCacheRunACheckWhenYouAreReady
    case noLocalSyncedFolderWasDetected
    case none
    case noneInValue
    case notModifiedForAtLeastSixMonths
    case notOpenedForAtLeastSixMonths
    case nothingIsPermanentlyDeletedProtectedPathsRemainBlocked
    case nothingIsPermanentlyDeletedYouCanRestoreItemsFromTrash
    case nothingToReview
    case nothingToReviewHere
    case nowProcessing
    case oldFiles
    case onDevice
    case onDeviceAnalysis
    case onDeviceExplainedReversible
    case oneGuidedScanAcrossKeyModules
    case oneScanFiveFocusedReviews
    case oneTimePurchaseNoRenewal
    case onlyItemsYouSelectedWillMoveTheyRemainRecoverableInTrash
    case openFullDiskAccessSettings
    case openLoginItemSettings
    case openSettingsAndChooseRestorePurchasesWhileSignedIntoTheAppStoreAccountUsedForPurchase
    case openSmartScan
    case openValue
    case overview
    case packageCaches
    case packageManagerDownloadsAndDependencyCaches
    case performance
    case permissionsAppearanceAndProtection
    case personalFilesAndAppsAreNeverSelectedAutomatically
    case personalFilesAppsStartupItemsAndSimilarImagesAreNeverSelectedAutomatically
    case personalFilesLargeEnoughToReviewIndividually
    case personalFilesThatAlwaysRequireReview
    case possibleSupportDataLeftByAnApplicationThatIsNoLongerInstalledConfirmTheNameAndPathFirst
    case preparingModule
    case preparingRecommendations
    case privacyPolicy
    case privacySupport
    case proActive
    case proSubscriptionsRenewAutomaticallyUnlessCancelledAtLeast24HoursBeforeTheEndOfTheCurrentPeriodPay
    case processSelected
    case processing
    case projectBuildData
    case protected
    case protectedValue
    case purchases
    case purchasesAreProcessedByAppleThroughTheAppStoreAppleMayProcessPurchaseAndAccountInformationUnderA
    case quarantinedDownloads
    case quarantinedDownloadsBrowserExtensionsAndLocalPrivacyDataNotAFullAntivirusEngine
    case quarantinedDownloadsExtensionsAndLocalPrivacyData
    case reCreatableCachesProducedByMacOsAndApplications
    case readingApplicationDetails
    case readingApplications
    case readingApplicationsAndUpdateSources
    case readyToScan
    case recentActivity
    case reclaimed
    case relativeSize
    case removalIsReversible
    case removalReview
    case remove
    case removeFromProtectedList
    case resetToFullDisk
    case restorePurchases
    case reveal
    case revealInFinder
    case review
    case reviewClean
    case reviewEachModuleAdjustTheSafeRecommendationsThenProcessOnlyWhatYouSelected
    case reviewInstalledAppsUpdateSourcesAndAssociatedFilesBeforeRemovingAnything
    case reviewLocallySyncedCloudFolders
    case reviewNeeded
    case reviewingLocalSecuritySignals
    case reviewingLocalSecuritySignals2
    case safe
    case safeCleanup
    case safeToRemove
    case safelyReclaimable
    case scanAgain
    case scanNotStartedYet
    case scanning
    case scanningLocallyOnThisMac
    case scanningValue
    case scanningValue2
    case scansAndReversibleCleanupHistory
    case searchResults
    case security
    case securityReview
    case seeHiddenFilesAndLargeFoldersThenDrillDownBeforeDecidingWhatBelongsInTrash
    case select
    case selectFolder
    case selectedFilesAreMovingToTrashAndRemainRecoverable
    case selectedFolder
    case selectedInSpaceMap
    case selectedItemsGoToTrashNotPermanentDeletion
    case separator
    case settings
    case similarImages
    case simplifiedChinese
    case smartScan
    case smartScanCompleted
    case smartScanCompletedValue
    case smartScanFeatureModulesAndSystemMessagesUpdateTogether
    case smartScanIsCheckingEveryCoreModule
    case smartScanIsTheSinglePlaceThatRunsCleanupSecurityStartupApplicationAndFileClutterAnalysisOverview
    case smartScanNeedsAttention
    case smartScanSnapshot
    case smartScans
    case spaceMap
    case spaceMapCouldNotReadThisFolder
    case softwareUpdate
    case spaceMapUsesTheSameExplicitFolderPermissionAsSmartScan
    case startSmartScan
    case startupBackground
    case startupManager
    case status
    case stopScan
    case storage
    case storageHealthAndRecentResults
    case storageHealthAppearsAfterYourFirstSmartScan
    case storageValueUsedValueAvailableValueReclaimable
    case store
    case subscriptionsRenewAutomaticallyUnlessCancelledTheAppStoreShowsTheLocalizedPriceAndExactBillingTe
    case support
    case supportFilesAssociatedWithRemovedApplications
    case symbolicLinksAreNeverRemovedDirectly
    case system
    case systemAppCaches
    case systemCleanup
    case systemScanAccess
    case systemScanAccessDescription
    case systemScanAccessReady
    case systemScanAccessRequired
    case temporaryCachesAndLogsThatAppsCanRecreate
    case temporaryFileCreatedDuringNormalAppActivity
    case termsOfUse
    case text7DaysFreeThenBilledYearly
    case theAppStoreCouldNotVerifyThisPurchase
    case theAppStoreTookTooLongToRespondTryAgain
    case theDiskRootIsProtected
    case theItemIsOutsideAFolderYouExplicitlyAuthorized
    case theMacAppStoreSandboxAllowsLumacleanToAccessOnlyFoldersYouSelectThroughTheStandardMacOsPicker
    case theSelectedFolderHasNoMatchingItemsInThisCategory
    case theme
    case thereAreNoVisibleOrHiddenItemsToMap
    case theseTermsGovernUseOfLumacleanYouRemainInControlOfEverySelectedFileAndAreResponsibleForReviewing
    case thisCanTakeLongerForFoldersWithManyNestedFiles
    case thisFolderIsEmpty
    case thisLocationIsCurrentlyUsedByLumaclean
    case thisRemovesScanAndCleanupSummariesFromThisMac
    case thisSystemLocationIsProtected
    case timeMachineSnapshots
    case toAnalyzeADetectedCloudFolderChooseAParentFolderThatIncludesItInSmartScanFirst
    case toTheMaximumExtentPermittedByLawLumacleanSLiabilityIsLimitedToTheAmountPaidForTheAppDuringThePre
    case toggleCleanupRecommendations
    case toggleValue
    case toggleValueRecommendations
    case tools
    case trash
    case tryAgain
    case unknown
    case smartDuplicateSelectionAppReviewProtectedItemsAndFutureCategoryUpdates
    case upgradeToPro
    case unusedLanguageFiles
    case unusedApplications
    case malwareSignals
    case appUpdater
    case outdatedApps
    case allAppsUpToDate
    case checkForUpdates
    case scanCompletedInValueSeconds
    case updateInformationUnavailable
    case macAppStoreUpdateInformationIsUnavailableForThisApplication
    case quickLookPlugins
    case preferencePanes
    case internetPlugins
    case inputMethods
    case audioPlugins
    case menuBarCompanion
    case showMenuBarCompanionInTopMenuBar
    case realTimeMonitoringOfCpuMemoryDiskBatteryAndNetworkSpeed
    case cpuUsage
    case ramUsage
    case networkSpeed
    case batteryHealth
    case batteryLevel
    case batteryPower
    case batteryStatus
    case freeRamNow
    case flushDnsCache
    case purgeRamMemory
    case reindexSpotlight
    case rebuildLaunchServices
    case runSelectedMaintenance
    case maintenanceTasksCompleted
    case maintenanceRequiresAPrivilegedHelperAndIsUnavailableInThisAppStoreBuild
    case extensions
    case moveThisExtensionToTrash
    case manageSystemExtensionsAndPlugins
    case softwareUpdater
    case scanForOutdatedApplications
    case unusedLanguagesInApplications
    case suspiciousLaunchSignals
    case appUpdaterDescription
    case extensionManagerDescription
    case noItemsFound
    case upToDate
    case useThisFolder
    case used
    case userAgentsAndBackgroundComponents
    case userLaunchagentsCanBeReviewedHereModernLoginItemsAndProtectedBackgroundServicesRemainManagedByMa
    case userLevelDiagnosticLogsReviewAnythingNeededForTroubleshooting
    case valueAvailable
    case valueFailed
    case valueFiles
    case valueFilesCheckedValueRecommendationsValueSec
    case valueFilesIndexed
    case valueItemsMovedToTrash
    case valueItemsValue
    case valueItems
    case valueManuallyProtectedItems
    case valueOfValue
    case valueOfValueChecked
    case valueOfValueUsed
    case valueReclaimedAcrossValueCleanupsHistoryContainsTotalsOnlyNeverFilenames
    case valueReclaimed
    case valueReclaimedSoFar
    case valueSelectedValue
    case valueItemsSelected
    case valueSelectedYouWillReviewBeforeRemoval
    case valueUsedOfValue
    case versionValue
    case versionValueNoAnalyticsNoTracking
    case versionValueValue
    case visuallySimilarImagesFoundUsingOnDeviceAnalysis
    case visuallySimilarToAProtectedReferenceCompareBothBeforeRemoving
    case waiting
    case weAnalyzedValueAndFoundSpaceYouCanReclaimWithoutAffectingWhatMatters
    case whyAreSomeFilesProtected
    case whyDoesLumacleanAskMeToChooseAFolder
    case whyThese
    case xcodeData
    case youCanRestoreTheseItemsFromTrashUntilItIsEmptied
    case youCanRevokeFolderAccessWithForgetAccessClearCleanupHistoryRemoveProtectedPathsOrDeleteTheAppAnd
    case youChooseTheFolder
    case youReviewEveryItem
    case yourRecommendationsAreReady
    case movedValueItemsToTrashValueItemsCouldNotBeMoved
    case percentComplete
    case privacyPolicyContent
    case termsOfUseContent
    case supportContent
    case currentUserFolder
    case duplicateFilesCategory
    case largeFilesCategory
    case oldFilesCategory
    case olderThanOneMonth
    case olderThanOneYear
    case fileOrganizerDescription
    case reScan
    case selectFolderToAnalyze
    case allSizes
    case over50Mb
    case over100Mb
    case over500Mb
    case allTimeRanges
    case keepOneCopyProtected
    case cpuLoad
    case memoryDetails
    case topProcesses
    case systemUsage
    case userUsage
    case idleUsage
    case appMemory
    case wiredMemory
    case compressedMemory
    case compactKilobytesValue
    case compactMegabytesValue
    case decimalPercentValue
    case swapUsed
    case diskReadWrite
    case diskReadWriteValue
    case downloadSpeed
    case kilobytesPerSecondValue
    case localAddress
    case megabytesPerSecondValue
    case menuBarCpuLabel
    case menuBarCpuValue
    case menuBarDiskLabel
    case menuBarDiskValue
    case menuBarNetworkValue
    case menuBarRamLabel
    case menuBarRamValue
    case networkTraffic
    case networkInterface
    case notAvailable
    case powerSource
    case processCpuValue
    case speedPerSecondValue
    case charging
    case uploadSpeed
    case wholePercentValue
    case scanThisModule
    case startSpaceMapScan
    case spaceMapNotScannedYet
    case newVersionAvailable
    case update
    case appExtensions
    case showCpuInMenuBar
    case showRamInMenuBar
    case showDiskInMenuBar
    case showNetInMenuBar
    case systemJunk
    case userCacheFiles
    case userLogFiles
    case selectSmart
    case startScan
    case selectAll
    case deselectAll
    case loginItemsDescription
    case backgroundItemsDescription
    case weChat
    case google
    case dingTalk
    case weChatDeveloperTools
    case chrome360
    case microsoftEdge
    case safari
    case doubao
    case figma
}

enum AppText {
    struct Entry: Sendable {
        let english: String
        let simplifiedChinese: String
    }

    private static let lock = NSLock()
    private static var language: AppLanguage = {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: "appLanguage") ?? "") ?? .system
    }()

    private static let entries: [AppTextKey: Entry] = [
        .accessIsGrantedByMacOsAndStoredAsASecurityScopedBookmarkOnThisMac: Entry(english: "Access is granted by macOS and stored as a security-scoped bookmark on this Mac.", simplifiedChinese: "访问权限由 macOS 授予，并以安全范围书签保存在本机。"),
        .accessGranted: Entry(english: "Access granted", simplifiedChinese: "已授权"),
        .accessRequired: Entry(english: "Access required", simplifiedChinese: "需要授权"),
        .active: Entry(english: "Active", simplifiedChinese: "已激活"),
        .activity: Entry(english: "Activity", simplifiedChinese: "活动记录"),
        .addToProtectedList: Entry(english: "Add to Protected List", simplifiedChinese: "添加到保护列表"),
        .allProFeaturesAreUnlockedOnThisMac: Entry(english: "All Pro features are unlocked on this Mac.", simplifiedChinese: "这台 Mac 已解锁全部 Pro 功能。"),
        .allValue: Entry(english: "All %@", simplifiedChinese: "全部 %@"),
        .aLocalSyncedFolderWasDetected: Entry(english: "A local synced folder was detected.", simplifiedChinese: "检测到本机同步文件夹。"),
        .analysisHappensOnThisMacNoFilenamesOrFileContentsAreUploaded: Entry(english: "Analysis happens on this Mac. No filenames or file contents are uploaded.", simplifiedChinese: "分析完全在这台 Mac 上进行，不会上传文件名或文件内容。"),
        .analyzeLocalFiles: Entry(english: "Analyze Local Files", simplifiedChinese: "分析本机文件"),
        .analyzeScanFolder: Entry(english: "Analyze Scan Folder", simplifiedChinese: "分析扫描文件夹"),
        .aPassiveViewOfStorageHealthRecentScanResultsAndCleanupActivity: Entry(english: "A passive view of storage health, recent scan results, and cleanup activity.", simplifiedChinese: "集中查看存储健康、最近扫描结果和清理活动。"),
        .appBundlesFoundInTheSelectedFolder: Entry(english: "App bundles found in the authorized Applications locations.", simplifiedChinese: "在已授权的应用程序位置中找到的应用包。"),
        .appearance: Entry(english: "Appearance", simplifiedChinese: "外观"),
        .appLanguage: Entry(english: "App Language", simplifiedChinese: "应用语言"),
        .appLeftovers: Entry(english: "App Leftovers", simplifiedChinese: "应用残留"),
        .applicationBundleReviewBeforeMovingToTrash: Entry(english: "Application bundle. Review before moving to Trash.", simplifiedChinese: "应用程序包；移入废纸篓前请先检查。"),
        .applicationBundleReviewItsVersionAndSourceBeforeMovingItToTrash: Entry(english: "Application bundle. Review its version and source before moving it to Trash.", simplifiedChinese: "应用程序包；移入废纸篓前请检查版本和来源。"),
        .applicationRemoval: Entry(english: "Application Removal", simplifiedChinese: "应用移除"),
        .applicationReview: Entry(english: "Application Review", simplifiedChinese: "应用检查"),
        .applications: Entry(english: "Applications", simplifiedChinese: "应用程序"),
        .applicationsNotOpenedForAtLeastSixMonths: Entry(english: "Apps with no recent Spotlight use record. When usage is unknown, only large apps older than six months are shown.", simplifiedChinese: "近期没有 Spotlight 使用记录的应用；使用时间未知时，仅显示超过半年且体积较大的应用。"),
        .applicationsFolder: Entry(english: "Applications Folder", simplifiedChinese: "应用程序文件夹"),
        .applicationView: Entry(english: "Application view", simplifiedChinese: "应用视图"),
        .applyingSelectedRecommendations: Entry(english: "Applying selected recommendations", simplifiedChinese: "正在处理所选建议"),
        .apps: Entry(english: "Apps", simplifiedChinese: "应用"),
        .appStorePricesAreUnavailable: Entry(english: "App Store prices are unavailable", simplifiedChinese: "暂时无法获取 App Store 价格"),
        .appsVersionsAndAssociatedFiles: Entry(english: "Apps, versions, and associated files", simplifiedChinese: "应用、版本和关联文件"),
        .appUpdateCaches: Entry(english: "App Update Caches", simplifiedChinese: "应用更新缓存"),
        .aPrivateTotalsOnlyHistoryOfSmartScansAndCompletedCleanups: Entry(english: "A private, totals-only history of Smart Scans and completed cleanups.", simplifiedChinese: "仅在本机保存智能扫描和清理的汇总记录。"),
        .available: Entry(english: "Available", simplifiedChinese: "可用"),
        .back: Entry(english: "Back", simplifiedChinese: "返回"),
        .backgroundItems: Entry(english: "Background Items", simplifiedChinese: "后台项目"),
        .beforeContactingSupportNoteTheMacOsVersionLumacleanVersionSelectedFolderTypeAndTheExactMessageSh: Entry(english: "Before contacting support, note the macOS version, LumaClean version, system scan access status, and the exact message shown. Never send private files or full file paths unless you have removed personal information.", simplifiedChinese: "联系支持前，请记录 macOS 版本、LumaClean 版本、系统扫描授权状态及屏幕上的完整提示。请勿发送私人文件或未经脱敏的完整文件路径。"),
        .bestOpportunities: Entry(english: "Best opportunities", simplifiedChinese: "最佳清理机会"),
        .bestReferenceKeptAutomatically: Entry(english: "Best reference kept automatically.", simplifiedChinese: "已自动保护最佳参考图片。"),
        .bestValue: Entry(english: "BEST VALUE", simplifiedChinese: "最超值"),
        .billedMonthlyCancelAnytime: Entry(english: "Billed monthly · cancel anytime", simplifiedChinese: "按月计费 · 随时取消"),
        .browserCaches: Entry(english: "Browser Caches", simplifiedChinese: "浏览器缓存"),
        .browserCachesThatAreReCreatedDuringNormalUse: Entry(english: "Browser caches that are re-created during normal use.", simplifiedChinese: "浏览器正常使用时会重新创建的缓存。"),
        .browserExtensions: Entry(english: "Browser Extensions", simplifiedChinese: "浏览器扩展"),
        .buildAndDependencyFoldersThatProjectsCanRebuild: Entry(english: "Build and dependency folders that projects can rebuild.", simplifiedChinese: "项目可以重新生成的构建和依赖目录。"),
        .byteForByteDuplicateAnotherCopyIsProtected: Entry(english: "Byte-for-byte duplicate; another copy is protected.", simplifiedChinese: "内容逐字节相同；另一份已受保护。"),
        .byteForByteIdenticalFilesWithOneCopyProtected: Entry(english: "Byte-for-byte identical files with one copy protected.", simplifiedChinese: "逐字节相同的文件，并自动保护其中一份。"),
        .cacheFileThatItsAppCanRecreate: Entry(english: "Cache file that its app can recreate.", simplifiedChinese: "应用可重新生成的缓存文件。"),
        .cachesLogsAndDeveloperData: Entry(english: "Caches, logs, and developer data", simplifiedChinese: "缓存、日志和开发者数据"),
        .cachesLogsDownloadsAndBuildData: Entry(english: "Caches, logs, downloads, and build data", simplifiedChinese: "缓存、日志、下载项和构建数据"),
        .cachesLogsDownloadsMailAttachmentsAndDeveloperData: Entry(english: "Caches, logs, downloads, mail attachments, and developer data.", simplifiedChinese: "检查缓存、日志、下载项、邮件附件和开发者数据。"),
        .cancel: Entry(english: "Cancel", simplifiedChinese: "取消"),
        .changeFolder: Entry(english: "Change Folder…", simplifiedChinese: "更改文件夹…"),
        .changesAndContact: Entry(english: "Changes and contact", simplifiedChinese: "变更与联系"),
        .chatAppCaches: Entry(english: "Chat App Caches", simplifiedChinese: "聊天应用缓存"),
        .checkingForDuplicates: Entry(english: "Checking for duplicates", simplifiedChinese: "正在检查重复文件"),
        .checkingStartupAndBackgroundItems: Entry(english: "Checking startup and background items…", simplifiedChinese: "正在检查启动项和后台项目…"),
        .checkingStartupItems: Entry(english: "Checking startup items", simplifiedChinese: "正在检查启动项"),
        .checkYourInternetConnectionAndAppStoreAccountThenTryAgain: Entry(english: "Check your internet connection and App Store account, then try again.", simplifiedChinese: "请检查网络连接和 App Store 账户，然后重试。"),
        .children: Entry(english: "Children", simplifiedChinese: "儿童"),
        .choose: Entry(english: "Choose", simplifiedChinese: "选择"),
        .chooseAFolder: Entry(english: "Choose a folder", simplifiedChinese: "选择文件夹"),
        .chooseAFolderAndLumacleanWillExplainWhatIsUsingSpaceBeforeAnythingIsRemoved: Entry(english: "Grant system scan access and LumaClean will explain what is using space before anything is removed.", simplifiedChinese: "授予系统扫描权限后，LumaClean 会在删除任何内容前解释空间被什么占用。"),
        .chooseAFolderContainingApplicationsOrGrantAccessToYourApplicationsFolder: Entry(english: "Grant access to your Applications folder to check installed apps.", simplifiedChinese: "请授权应用程序文件夹，以检查已安装的应用。"),
        .chooseAFolderToScan: Entry(english: "Choose a folder to scan", simplifiedChinese: "选择要扫描的文件夹"),
        .chooseAScanFolderFirst: Entry(english: "Choose a scan folder first", simplifiedChinese: "请先选择扫描文件夹"),
        .chooseFolder: Entry(english: "Choose Folder…", simplifiedChinese: "选择文件夹…"),
        .chooseFolderScan: Entry(english: "Choose Folder & Scan", simplifiedChinese: "选择文件夹并扫描"),
        .chooseItemsToRemoveInCleanup: Entry(english: "Choose items to remove in Cleanup.", simplifiedChinese: "请先在“清理”中选择要移除的项目。"),
        .chooseTheDisplayLanguageSystemFollowsThePrimaryMacOsLanguage: Entry(english: "Choose the display language. System follows the primary macOS language.", simplifiedChinese: "选择显示语言；“跟随系统”会使用 macOS 的首选语言。"),
        .cleaningInProgress: Entry(english: "Cleaning in progress", simplifiedChinese: "正在清理"),
        .cleanup: Entry(english: "Cleanup", simplifiedChinese: "清理"),
        .cleanupCenter: Entry(english: "Cleanup Center", simplifiedChinese: "清理中心"),
        .cleanupCompleted: Entry(english: "Cleanup completed", simplifiedChinese: "清理已完成"),
        .cleanupFinished: Entry(english: "Cleanup finished", simplifiedChinese: "清理完成"),
        .cleanupHistory: Entry(english: "Cleanup History", simplifiedChinese: "清理历史"),
        .cleanupReview: Entry(english: "Cleanup & Review", simplifiedChinese: "清理与检查"),
        .cleanups: Entry(english: "Cleanups", simplifiedChinese: "清理次数"),
        .cleanupSecurityStartupApplicationsAndFileClutterRunTogetherWithoutRemovingAnythingAutomatically: Entry(english: "Cleanup, security, startup, applications, and file clutter run together without removing anything automatically.", simplifiedChinese: "统一运行清理、安全、启动项、应用和文件整理分析，不会自动移除任何内容。"),
        .reviewWithProTools: Entry(english: "Review with Pro tools", simplifiedChinese: "使用 Pro 高级检查工具"),
        .clearActivity: Entry(english: "Clear Activity", simplifiedChinese: "清空活动记录"),
        .clearHistory: Entry(english: "Clear History", simplifiedChinese: "清空历史"),
        .clearLocalActivityHistory: Entry(english: "Clear local activity history?", simplifiedChinese: "清空本机活动记录？"),
        .clearProtectedList: Entry(english: "Clear Protected List", simplifiedChinese: "清空保护列表"),
        .close: Entry(english: "Close", simplifiedChinese: "关闭"),
        .cloudStorage: Entry(english: "Cloud Storage", simplifiedChinese: "云存储"),
        .commonQuestions: Entry(english: "Common questions", simplifiedChinese: "常见问题"),
        .comparingLargeOldDuplicateAndSimilarFiles: Entry(english: "Comparing large, old, duplicate, and similar files…", simplifiedChinese: "正在比较大文件、旧文件、重复文件和相似图片…"),
        .comparingSimilarImages: Entry(english: "Comparing similar images", simplifiedChinese: "正在比较相似图片"),
        .completedCleanups: Entry(english: "Completed cleanups", simplifiedChinese: "已完成清理"),
        .completedCleanupsWillAppearHereWithoutStoringFilePaths: Entry(english: "Completed cleanups will appear here without storing file paths.", simplifiedChinese: "已完成的清理会显示在这里，但不会保存文件路径。"),
        .completedSmartScansAndCleanupsWillAppearHereWithoutStoringFilenamesOrPaths: Entry(english: "Completed Smart Scans and cleanups will appear here without storing filenames or paths.", simplifiedChinese: "已完成的智能扫描和清理会显示在这里，但不会保存文件名或路径。"),
        .contactLegalLumacleanAppForLegalQuestions: Entry(english: "Contact legal@lumaclean.app for legal questions.", simplifiedChinese: "法律问题请联系 legal@lumaclean.app。"),
        .couldNotComplete: Entry(english: "Could not complete", simplifiedChinese: "未能完成"),
        .couldNotMove: Entry(english: "Could not move", simplifiedChinese: "无法移动"),
        .currentFile: Entry(english: "CURRENT FILE", simplifiedChinese: "当前文件"),
        .dark: Entry(english: "Dark", simplifiedChinese: "深色"),
        .dataCollection: Entry(english: "Data collection", simplifiedChinese: "数据收集"),
        .deletionAndChoices: Entry(english: "Deletion and choices", simplifiedChinese: "删除与选择"),
        .derivedDataDocumentationCachesAndDeviceSupportFiles: Entry(english: "Derived data, documentation caches, and device support files.", simplifiedChinese: "派生数据、文档缓存和设备支持文件。"),
        .diagnosticLogThatIsNoLongerNeededForDailyUse: Entry(english: "Diagnostic log that is no longer needed for daily use.", simplifiedChinese: "日常使用不再需要的诊断日志。"),
        .discoveringFiles: Entry(english: "Discovering files", simplifiedChinese: "正在发现文件"),
        .dockerData: Entry(english: "Docker Data", simplifiedChinese: "Docker 数据"),
        .dockerVirtualMachineAndContainerDataManageItInDockerDesktop: Entry(english: "Docker virtual machine and container data; manage it in Docker Desktop.", simplifiedChinese: "Docker 虚拟机和容器数据；请优先在 Docker Desktop 中管理。"),
        .doesLumacleanPermanentlyDeleteFiles: Entry(english: "Does LumaClean permanently delete files?", simplifiedChinese: "LumaClean 会永久删除文件吗？"),
        .done: Entry(english: "Done", simplifiedChinese: "完成"),
        .doNotUseLumacleanToAccessFilesYouDoNotOwnOrHavePermissionToManageInterfereWithSystemSecurityOrVi: Entry(english: "Do not use LumaClean to access files you do not own or have permission to manage, interfere with system security, or violate applicable law.", simplifiedChinese: "不得使用 LumaClean 访问你不拥有或无权管理的文件、干扰系统安全，或违反适用法律。"),
        .downloadedInstallers: Entry(english: "Downloaded Installers", simplifiedChinese: "已下载的安装包"),
        .downloadedUpdateDataThatCanBeFetchedAgain: Entry(english: "Downloaded update data that can be fetched again.", simplifiedChinese: "可重新下载的应用更新数据。"),
        .downloadsExtensionsAndLocalPrivacyData: Entry(english: "Downloads, extensions, and local privacy data", simplifiedChinese: "下载项、扩展和本机隐私数据"),
        .drillIntoFolderStorageUsage: Entry(english: "Drill into folder storage usage", simplifiedChinese: "逐层查看文件夹空间占用"),
        .duplicateFiles: Entry(english: "Duplicate Files", simplifiedChinese: "重复文件"),
        .duplicateGroupsAlwaysKeepOneCopyAndYouCanAddAnyItemToTheProtectedList: Entry(english: "Duplicate groups always keep one copy, and you can add any item to the protected list.", simplifiedChinese: "每组重复文件始终保留一份，你也可以将任何项目加入保护列表。"),
        .duplicates: Entry(english: "Duplicates", simplifiedChinese: "重复文件"),
        .eachModuleReportsItsResultAsSoonAsItFinishesYouCanStopSafelyAtAnyTime: Entry(english: "Each module reports its result as soon as it finishes. You can stop safely at any time.", simplifiedChinese: "每个模块完成后会立即显示结果，扫描过程可随时安全停止。"),
        .effectiveDateJuly182026: Entry(english: "Effective date: July 18, 2026", simplifiedChinese: "生效日期：2026 年 7 月 18 日"),
        .emailSupportLumacleanAppOrVisitHttpsLumacleanAppSupportTypicalResponseTargetTwoBusinessDays: Entry(english: "Email support@lumaclean.app or visit https://lumaclean.app/support. Typical response target: two business days.", simplifiedChinese: "请发送邮件至 support@lumaclean.app，或访问 https://lumaclean.app/support。目标响应时间为两个工作日。"),
        .english: Entry(english: "English", simplifiedChinese: "English"),
        .fileClutter: Entry(english: "File Clutter", simplifiedChinese: "文件整理"),
        .fileNoLongerExists: Entry(english: "File no longer exists.", simplifiedChinese: "文件已不存在。"),
        .fileOrganizer: Entry(english: "File Organizer", simplifiedChinese: "文件整理"),
        .fullDiskRoot: Entry(english: "Full Disk (/)", simplifiedChinese: "全电脑磁盘 (/)"),
        .filesNotChangedForAtLeastSixMonths: Entry(english: "Files not changed for at least six months.", simplifiedChinese: "至少六个月未修改的文件。"),
        .filesNotOpenedForAtLeastSixMonths: Entry(english: "Files not opened for at least six months.", simplifiedChinese: "至少六个月未打开的文件。"),
        .filesStayRecoverableInTrash: Entry(english: "· Files stay recoverable in Trash", simplifiedChinese: "· 文件移入废纸篓后仍可恢复"),
        .filesStayRecoverableInTrash2: Entry(english: "Files stay recoverable in Trash", simplifiedChinese: "文件移入废纸篓后仍可恢复"),
        .findingCleanupOpportunities: Entry(english: "Finding cleanup opportunities", simplifiedChinese: "正在查找可清理内容"),
        .findingCleanupOpportunities2: Entry(english: "Finding cleanup opportunities…", simplifiedChinese: "正在查找可清理内容…"),
        .focusedMaintenanceShortcuts: Entry(english: "Focused maintenance shortcuts", simplifiedChinese: "专注的维护快捷入口"),
        .focusedShortcutsForCommonCleanupAndMaintenanceJobs: Entry(english: "Focused shortcuts for common cleanup and maintenance jobs.", simplifiedChinese: "常用清理和维护工作的快捷入口。"),
        .folder: Entry(english: "folder", simplifiedChinese: "文件夹"),
        .folderAccess: Entry(english: "System Scan Access", simplifiedChinese: "系统扫描权限"),
        .folderAccessExpiredPleaseChooseTheFolderAgain: Entry(english: "System scan access expired. Grant access again in Settings.", simplifiedChinese: "系统扫描访问权限已失效，请在设置中重新授权。"),
        .followSystem: Entry(english: "Follow System", simplifiedChinese: "跟随系统"),
        .followTheSystemOrKeepLumacleanInLightOrDarkMode: Entry(english: "Follow the system or keep LumaClean in light or dark mode.", simplifiedChinese: "跟随系统，或始终使用浅色或深色模式。"),
        .forgetAccess: Entry(english: "Forget Access", simplifiedChinese: "忘记访问权限"),
        .forgetSystemAccess: Entry(english: "Forget System Access", simplifiedChinese: "忘记系统扫描权限"),
        .foundForReview: Entry(english: "Found for review", simplifiedChinese: "待检查"),
        .free: Entry(english: "Free", simplifiedChinese: "免费版"),
        .freeAllowanceValue: Entry(english: "Free allowance: %@", simplifiedChinese: "免费额度：%@"),
        .grantAccess: Entry(english: "Grant Access", simplifiedChinese: "授予访问权限"),
        .grantApplicationsFolderAccess: Entry(english: "Grant Applications Folder Access", simplifiedChinese: "授予应用程序文件夹访问权限"),
        .grantApplicationsFolderAccessDescription: Entry(english: "Select the Applications folder already highlighted by macOS, then choose Grant Access. LumaClean remembers this permission for future system scans.", simplifiedChinese: "请选择 macOS 已定位的“应用程序”文件夹，然后点击“授予访问权限”。LumaClean 会记住此权限，用于后续系统扫描。"),
        .grantHomeFolderAccess: Entry(english: "Grant Home Folder Access", simplifiedChinese: "授予个人文件夹访问权限"),
        .grantHomeFolderAccessDescription: Entry(english: "Select your Home folder already highlighted by macOS, then choose Grant Access. This one-time permission lets LumaClean find caches and developer data across your account.", simplifiedChinese: "请选择 macOS 已定位的个人文件夹，然后点击“授予访问权限”。完成这一次授权后，LumaClean 才能检查账户中的缓存和开发数据。"),
        .grantStartupDiskAccess: Entry(english: "Grant Startup Disk Access", simplifiedChinese: "授予启动磁盘访问权限"),
        .grantStartupDiskAccessDescription: Entry(english: "Grant one-time access to Macintosh HD so Space Map can index the disk and the cleanup and security modules can inspect only their relevant locations.", simplifiedChinese: "请一次性授权 Macintosh HD，以便空间地图建立磁盘索引，并让清理与安全模块只检查各自相关的位置。"),
        .grantTheRequestedSystemFolderToContinue: Entry(english: "Grant the requested system folder to continue.", simplifiedChinese: "请授予当前请求的系统文件夹后继续。"),
        .good: Entry(english: "Good", simplifiedChinese: "良好"),
        .hiddenItem: Entry(english: "Hidden item", simplifiedChinese: "隐藏项目"),
        .history: Entry(english: "History", simplifiedChinese: "历史记录"),
        .homeFolder: Entry(english: "Home Folder", simplifiedChinese: "个人文件夹"),
        .howDoIRestorePro: Entry(english: "How do I restore Pro?", simplifiedChinese: "如何恢复 Pro？"),
        .inAppUpdates: Entry(english: "In-app updates", simplifiedChinese: "应用内更新"),
        .individualReviewRequired: Entry(english: "Individual review required", simplifiedChinese: "需要逐项检查"),
        .inspectLocalSyncedCopiesWithoutConnectingLumacleanToACloudAccountCloudOnlyFilesAndRemoteDeletion: Entry(english: "Inspect local synced copies without connecting LumaClean to a cloud account. Cloud-only files and remote deletion stay outside this app.", simplifiedChinese: "无需连接云账户即可检查本机同步副本；纯云端文件和远程删除不在本应用处理范围内。"),
        .installedAppBundlesAndTheirStorageFootprint: Entry(english: "Installed app bundles and their storage footprint.", simplifiedChinese: "已安装的应用包及其占用空间。"),
        .installedApplicationsVersionSourcesAndAssociatedLeftovers: Entry(english: "Installed applications, version sources, and associated leftovers.", simplifiedChinese: "检查已安装应用、版本来源和相关残留。"),
        .installedAppsAndAssociatedLeftovers: Entry(english: "Installed apps and associated leftovers", simplifiedChinese: "已安装应用和相关残留"),
        .installedBrowserExtensionFoldersForManualReview: Entry(english: "Installed browser extension folders for manual review.", simplifiedChinese: "供手动检查的浏览器扩展目录。"),
        .internetDownloadsMarkedByMacOsQuarantine: Entry(english: "Internet downloads marked by macOS quarantine.", simplifiedChinese: "被 macOS 标记为隔离的互联网下载项。"),
        .inventory: Entry(english: "Inventory", simplifiedChinese: "应用清单"),
        .iosBackups: Entry(english: "iOS Backups", simplifiedChinese: "iOS 备份"),
        .itemsAlreadyPlacedInTheCurrentUserSTrash: Entry(english: "Items already placed in the current user's Trash.", simplifiedChinese: "当前用户已放入废纸篓的项目。"),
        .itemsConfiguredToStartWhenYouSignIn: Entry(english: "Items configured to start when you sign in.", simplifiedChinese: "登录时配置为自动启动的项目。"),
        .language: Entry(english: "Language", simplifiedChinese: "语言"),
        .largeDuplicateFiles: Entry(english: "Large & Duplicate Files", simplifiedChinese: "大文件与重复文件"),
        .largeFiles: Entry(english: "Large Files", simplifiedChinese: "大文件"),
        .largeInstallersAndArchivesInDownloads: Entry(english: "Large installers and archives in Downloads.", simplifiedChinese: "“下载”中的大型安装包和压缩文件。"),
        .largeOldByteIdenticalAndVisuallySimilarPersonalFiles: Entry(english: "Large, old, byte-identical, and visually similar personal files.", simplifiedChinese: "检查大文件、旧文件、逐字节重复文件和视觉相似图片。"),
        .largeOldDuplicateAndSimilarFiles: Entry(english: "Large, old, duplicate, and similar files", simplifiedChinese: "大文件、旧文件、重复文件和相似文件"),
        .largePersonalFileOpenOrRevealItBeforeRemoving: Entry(english: "Large personal file. Open or reveal it before removing.", simplifiedChinese: "较大的个人文件；移除前请打开或在访达中查看。"),
        .lastOpenedValue: Entry(english: "Last opened: %@", simplifiedChinese: "最近打开：%@"),
        .lastSmartScanWasToday: Entry(english: "Your last Smart Scan was today. Scan again when your storage changes.", simplifiedChinese: "今天已进行过智能扫描；存储内容发生变化时可再次扫描。"),
        .lastSmartScanWasValueDaysAgo: Entry(english: "It has been %d days since your last Smart Scan.", simplifiedChinese: "距离上次智能扫描已经 %d 天，建议重新扫描。"),
        .lastSmartScanCheckedValueFilesInValue: Entry(english: "Last Smart Scan checked %d files in %@.", simplifiedChinese: "上次智能扫描在 %2$@ 中检查了 %1$d 个文件。"),
        .lastUsed: Entry(english: "Last used", simplifiedChinese: "上次使用"),
        .library: Entry(english: "Library", simplifiedChinese: "资料库"),
        .light: Entry(english: "Light", simplifiedChinese: "浅色"),
        .loadingAppStorePrices: Entry(english: "Loading App Store prices…", simplifiedChinese: "正在加载 App Store 价格…"),
        .localBrowserSiteDataAndServiceWorkerCaches: Entry(english: "Local browser site data and service-worker caches.", simplifiedChinese: "浏览器站点数据和 Service Worker 缓存。"),
        .localChatApplicationCachesPreferTheAppSOwnStorageManager: Entry(english: "Local chat application caches; prefer the app's own storage manager.", simplifiedChinese: "聊天应用的本机缓存；优先使用应用内的存储管理功能。"),
        .localData: Entry(english: "Local data", simplifiedChinese: "本机数据"),
        .localIphoneAndIpadBackupsThatRequireCarefulReview: Entry(english: "Local iPhone and iPad backups that require careful review.", simplifiedChinese: "需要谨慎检查的本机 iPhone 和 iPad 备份。"),
        .locallyCachedMailAttachmentsThatMayBeDownloadedAgain: Entry(english: "Locally cached mail attachments that may be downloaded again.", simplifiedChinese: "可再次下载的本机邮件附件缓存。"),
        .localPrivacyData: Entry(english: "Local Privacy Data", simplifiedChinese: "本机隐私数据"),
        .localSecurityReview: Entry(english: "Local Security Review", simplifiedChinese: "本机安全检查"),
        .localSnapshotsAreShownForAwarenessAndAreNotDeletedHere: Entry(english: "Local snapshots are shown for awareness and are not deleted here.", simplifiedChinese: "仅显示本地快照供参考，不会在这里删除。"),
        .loginItems: Entry(english: "Login Items", simplifiedChinese: "登录项"),
        .loginItemsAndBackgroundAgents: Entry(english: "Login items and background agents", simplifiedChinese: "登录项和后台代理"),
        .loginItemsAndBackgroundComponentsThatCanAffectStartup: Entry(english: "Login items and background components that can affect startup.", simplifiedChinese: "检查可能影响启动速度的登录项和后台组件。"),
        .loginItemsAndUserAgents: Entry(english: "Login items and user agents", simplifiedChinese: "登录项和用户代理"),
        .logs: Entry(english: "Logs", simplifiedChinese: "日志"),
        .lowRisk: Entry(english: "Low risk", simplifiedChinese: "低风险"),
        .lowRiskItemsCanBeSelectedTogether: Entry(english: "Low-risk items can be selected together", simplifiedChinese: "低风险项目可统一选择"),
        .lowStorage: Entry(english: "Low storage", simplifiedChinese: "存储空间不足"),
        .lumaclean: Entry(english: "LumaClean", simplifiedChinese: "LumaClean"),
        .lumacleanCouldNotAccessTheSelectedFolderChooseItAgainInSettings: Entry(english: "LumaClean could not access this scan location. Grant access again from the scan page.", simplifiedChinese: "LumaClean 无法访问此扫描位置，请从扫描页面重新授权。"),
        .lumacleanCouldNotRememberThisFolder: Entry(english: "LumaClean could not remember this folder.", simplifiedChinese: "LumaClean 无法记住此文件夹。"),
        .lumacleanDoesNotCollectPersonalDataUsageAnalyticsAdvertisingIdentifiersDiagnosticsOrTrackingData: Entry(english: "LumaClean does not collect personal data, usage analytics, advertising identifiers, diagnostics, or tracking data. The app has no account system and contains no advertising or analytics SDK.", simplifiedChinese: "LumaClean 不收集个人数据、使用分析、广告标识符、诊断数据或跟踪数据。应用没有账户系统，也不包含广告或分析 SDK。"),
        .lumacleanIsAGeneralAudienceUtilityAndDoesNotKnowinglyCollectInformationFromChildrenOrAnyoneElse: Entry(english: "LumaClean is a general-audience utility and does not knowingly collect information from children or anyone else.", simplifiedChinese: "LumaClean 是面向一般用户的工具，不会有意收集儿童或其他任何人的信息。"),
        .lumacleanIsPrivateByDesignTheAppScansOnlyFoldersYouExplicitlySelectThroughTheMacOsFolderPickerFi: Entry(english: "LumaClean is private by design. System Scan covers only the Home and Applications folders you explicitly grant through the macOS picker. Filenames, paths, file contents, hashes, scan results, and cleanup history never leave your Mac.", simplifiedChinese: "LumaClean 将隐私作为默认设计。系统扫描只覆盖你通过 macOS 选择器明确授权的个人文件夹和应用程序文件夹。文件名、路径、文件内容、哈希、扫描结果和清理历史都不会离开你的 Mac。"),
        .lumacleanNeedsPermissionThroughTheStandardMacOsFolderPicker: Entry(english: "LumaClean needs permission through the standard macOS folder picker.", simplifiedChinese: "LumaClean 需要通过 macOS 标准文件夹选择器获得权限。"),
        .lumacleanOnlyReceivesAccessToTheFolderYouSelect: Entry(english: "LumaClean receives access only to locations you explicitly grant.", simplifiedChinese: "LumaClean 只能访问你明确授权的位置。"),
        .lumacleanPro: Entry(english: "LumaClean Pro", simplifiedChinese: "LumaClean Pro"),
        .lumacleanProIsActive: Entry(english: "LumaClean Pro is active", simplifiedChinese: "LumaClean Pro 已激活"),
        .lumacleanProvidesStorageAnalysisAndFileManagementRecommendationsOnAnAsAvailableBasisClassificati: Entry(english: "LumaClean provides storage analysis and file-management recommendations on an “as available” basis. Classification is designed conservatively but cannot determine the personal value of a file. The app never permanently deletes files; macOS Trash behavior and recovery availability are controlled by the operating system and by you.", simplifiedChinese: "LumaClean 按“可用状态”提供存储分析和文件管理建议。分类逻辑采取保守设计，但无法判断文件的个人价值。应用不会永久删除文件；macOS 废纸篓的行为和恢复可用性由操作系统及你本人控制。"),
        .lumacleanStoresYourAppearancePreferenceASecurityScopedBookmarkForTheFolderYouSelectedProtectedFi: Entry(english: "LumaClean stores your appearance preference, security-scoped bookmarks for Home and Applications, protected file paths, purchase entitlement information provided by Apple, and cleanup totals. Cleanup history contains a date, item count, and reclaimed byte total — never filenames or paths.", simplifiedChinese: "LumaClean 会在本机保存外观偏好、个人文件夹和应用程序文件夹的安全范围书签、受保护文件路径、Apple 提供的购买权益状态，以及清理总量。清理历史只包含日期、项目数量和释放的字节数，不包含文件名或路径。"),
        .lumacleanSupport: Entry(english: "LumaClean Support", simplifiedChinese: "LumaClean 支持"),
        .macAppStore: Entry(english: "Mac App Store", simplifiedChinese: "Mac App Store"),
        .macAppStoreAppsMustBeRemovedInFinderOrLaunchpad: Entry(english: "Mac App Store apps must be removed in Finder or Launchpad.", simplifiedChinese: "Mac App Store 应用必须在访达或启动台中移除。"),
        .macintoshHd: Entry(english: "Macintosh HD", simplifiedChinese: "Macintosh HD"),
        .macOsGrantsAccessOnlyThroughItsStandardFolderPicker: Entry(english: "macOS grants access only through its standard folder picker.", simplifiedChinese: "macOS 仅通过系统文件夹选择器授予访问权限。"),
        .macStorageHealth: Entry(english: "Mac storage health", simplifiedChinese: "Mac 存储健康"),
        .mailAttachments: Entry(english: "Mail Attachments", simplifiedChinese: "邮件附件"),
        .makeSpaceKeepControl: Entry(english: "Make space. Keep control.", simplifiedChinese: "腾出空间，始终由你掌控。"),
        .manageSystemScanAccess: Entry(english: "Manage System Scan Access…", simplifiedChinese: "管理系统扫描权限…"),
        .manageSubscription: Entry(english: "Manage Subscription", simplifiedChinese: "管理订阅"),
        .manualUpdates: Entry(english: "Manual updates", simplifiedChinese: "手动更新"),
        .materialPolicyChangesWillBeReflectedInTheAppAndAtHttpsLumacleanAppPrivacyContactPrivacyLumaclean: Entry(english: "Material policy changes will be reflected in the app and at https://lumaclean.app/privacy. Contact privacy@lumaclean.app with privacy questions.", simplifiedChinese: "重大政策变更会在应用内及 https://lumaclean.app/privacy 更新。如有隐私问题，请联系 privacy@lumaclean.app。"),
        .measuringFolders: Entry(english: "Measuring folders…", simplifiedChinese: "正在测量文件夹…"),
        .moved: Entry(english: "Moved", simplifiedChinese: "已移动"),
        .movedValueItemsToTrashAndReclaimedValueValueItemsCouldNotBeMoved: Entry(english: "Moved %d items to Trash and reclaimed %@. %d items could not be moved.", simplifiedChinese: "已将 %d 个项目移到废纸篓，释放 %@；有 %d 个项目未能移动。"),
        .moveSelectedItemsToTrash: Entry(english: "Move selected items to Trash?", simplifiedChinese: "将所选项目移到废纸篓？"),
        .moveSelectedSmartScanItemsToTrash: Entry(english: "Move selected Smart Scan items to Trash?", simplifiedChinese: "将智能扫描中选择的项目移到废纸篓？"),
        .moveSelectedSpaceMapItemsToTrash: Entry(english: "Move selected Space Map items to Trash?", simplifiedChinese: "将空间地图中选择的项目移到废纸篓？"),
        .moveToTrash: Entry(english: "Move to Trash", simplifiedChinese: "移到废纸篓"),
        .moveValueItemsToTrash: Entry(english: "Move %d Items to Trash", simplifiedChinese: "将 %d 个项目移到废纸篓"),
        .moving: Entry(english: "Moving…", simplifiedChinese: "正在移动…"),
        .movingSelectedItemsToTrash: Entry(english: "Moving selected items to Trash…", simplifiedChinese: "正在将所选项目移到废纸篓…"),
        .movingValueToTrash: Entry(english: "Moving %@ to Trash", simplifiedChinese: "正在将 %@ 移到废纸篓"),
        .needsAttention: Entry(english: "Needs attention", simplifiedChinese: "需要关注"),
        .newestCopyKeptAutomatically: Entry(english: "Newest copy kept automatically.", simplifiedChinese: "已自动保留最新的一份。"),
        .noActionNeeded: Entry(english: "No action needed", simplifiedChinese: "无需操作"),
        .noActivityYet: Entry(english: "No activity yet", simplifiedChinese: "暂无活动记录"),
        .noApplicationsInThisScan: Entry(english: "No applications in this scan", simplifiedChinese: "本次扫描未发现应用"),
        .noCleanupHasBeenCompletedYetOverviewNeverStoresFilenames: Entry(english: "No cleanup has been completed yet. Overview never stores filenames.", simplifiedChinese: "尚未完成清理；概览不会保存文件名。"),
        .noCleanupsYet: Entry(english: "No cleanups yet", simplifiedChinese: "还没有清理记录"),
        .noCleanupUsesTheSystemTrashOpenTrashInFinderToRestoreAnItem: Entry(english: "No. Cleanup uses the system Trash. Open Trash in Finder to restore an item.", simplifiedChinese: "不会。清理使用系统废纸篓，你可以在访达的废纸篓中恢复项目。"),
        .noFilenamesLeaveYourMac: Entry(english: "No filenames leave your Mac", simplifiedChinese: "文件名不会离开你的 Mac"),
        .noFilenamesOrFileContentsLeaveThisMac: Entry(english: "No filenames or file contents leave this Mac.", simplifiedChinese: "文件名和文件内容不会离开这台 Mac。"),
        .noFolderSelected: Entry(english: "No folder selected", simplifiedChinese: "未选择文件夹"),
        .noLocalRisksFound: Entry(english: "No local risks found", simplifiedChinese: "未发现本机风险"),
        .noSoftwareUpdateCacheRunACheckWhenYouAreReady: Entry(english: "No cached update result yet. Run a check when you are ready.", simplifiedChinese: "暂无软件更新缓存结果；需要时可手动检查。"),
        .noLocalSyncedFolderWasDetected: Entry(english: "No local synced folder was detected.", simplifiedChinese: "未检测到本机同步文件夹。"),
        .none: Entry(english: "None", simplifiedChinese: "无"),
        .noneInValue: Entry(english: "None in %@", simplifiedChinese: "%@ 中全部不选"),
        .nothingIsPermanentlyDeletedProtectedPathsRemainBlocked: Entry(english: "Nothing is permanently deleted. Protected paths remain blocked.", simplifiedChinese: "不会永久删除任何内容，受保护路径仍会被阻止。"),
        .nothingIsPermanentlyDeletedYouCanRestoreItemsFromTrash: Entry(english: "Nothing is permanently deleted. You can restore items from Trash.", simplifiedChinese: "不会永久删除任何内容；你可以从废纸篓恢复。"),
        .nothingToReview: Entry(english: "Nothing to review", simplifiedChinese: "无需检查"),
        .nothingToReviewHere: Entry(english: "Nothing to review here", simplifiedChinese: "这里没有需要检查的项目"),
        .notModifiedForAtLeastSixMonths: Entry(english: "Not modified for at least six months.", simplifiedChinese: "至少六个月未修改。"),
        .notOpenedForAtLeastSixMonths: Entry(english: "Not opened for at least six months.", simplifiedChinese: "至少六个月未打开。"),
        .nowProcessing: Entry(english: "NOW PROCESSING", simplifiedChinese: "正在处理"),
        .oldFiles: Entry(english: "Old Files", simplifiedChinese: "旧文件"),
        .onDevice: Entry(english: "On-device", simplifiedChinese: "本机处理"),
        .onDeviceAnalysis: Entry(english: "On-device analysis", simplifiedChinese: "本机分析"),
        .onDeviceExplainedReversible: Entry(english: "On-device. Explained. Reversible.", simplifiedChinese: "本机处理 · 清楚解释 · 可恢复"),
        .oneGuidedScanAcrossKeyModules: Entry(english: "One guided scan across key modules", simplifiedChinese: "一次引导式扫描覆盖所有关键模块"),
        .oneScanFiveFocusedReviews: Entry(english: "One scan. Five focused reviews.", simplifiedChinese: "一次扫描，完成五项核心检查。"),
        .oneTimePurchaseNoRenewal: Entry(english: "One-time purchase · no renewal", simplifiedChinese: "一次购买 · 不自动续费"),
        .onlyItemsYouSelectedWillMoveTheyRemainRecoverableInTrash: Entry(english: "Only items you selected will move. They remain recoverable in Trash.", simplifiedChinese: "只会移动你选择的项目，并且仍可从废纸篓恢复。"),
        .openFullDiskAccessSettings: Entry(english: "Open Full Disk Access Settings", simplifiedChinese: "打开完全磁盘访问设置"),
        .openLoginItemSettings: Entry(english: "Open Login Item Settings", simplifiedChinese: "打开登录项设置"),
        .openSettingsAndChooseRestorePurchasesWhileSignedIntoTheAppStoreAccountUsedForPurchase: Entry(english: "Open Settings and choose Restore Purchases while signed into the App Store account used for purchase.", simplifiedChinese: "使用购买时的 App Store 账户登录，然后在设置中选择“恢复购买”。"),
        .openSmartScan: Entry(english: "Open Smart Scan", simplifiedChinese: "打开智能扫描"),
        .openValue: Entry(english: "Open %@", simplifiedChinese: "打开 %@"),
        .overview: Entry(english: "Overview", simplifiedChinese: "概览"),
        .packageCaches: Entry(english: "Package Caches", simplifiedChinese: "软件包缓存"),
        .packageManagerDownloadsAndDependencyCaches: Entry(english: "Package-manager downloads and dependency caches.", simplifiedChinese: "包管理器下载内容和依赖缓存。"),
        .performance: Entry(english: "Performance", simplifiedChinese: "性能优化"),
        .permissionsAppearanceAndProtection: Entry(english: "Permissions, appearance, and protection", simplifiedChinese: "权限、外观和保护设置"),
        .personalFilesAndAppsAreNeverSelectedAutomatically: Entry(english: "Personal files and apps are never selected automatically.", simplifiedChinese: "个人文件和应用绝不会被自动选中。"),
        .personalFilesAppsStartupItemsAndSimilarImagesAreNeverSelectedAutomatically: Entry(english: "Personal files, apps, startup items, and similar images are never selected automatically.", simplifiedChinese: "个人文件、应用、启动项和相似图片绝不会被自动选中。"),
        .personalFilesLargeEnoughToReviewIndividually: Entry(english: "Personal files large enough to review individually.", simplifiedChinese: "占用空间较大，建议逐项检查的个人文件。"),
        .personalFilesThatAlwaysRequireReview: Entry(english: "Personal files that always require review", simplifiedChinese: "始终需要手动检查的个人文件"),
        .possibleSupportDataLeftByAnApplicationThatIsNoLongerInstalledConfirmTheNameAndPathFirst: Entry(english: "Possible support data left by an application that is no longer installed. Confirm the name and path first.", simplifiedChinese: "可能是已卸载应用留下的支持数据；请先确认名称和路径。"),
        .preparingModule: Entry(english: "Preparing module…", simplifiedChinese: "正在准备模块…"),
        .preparingRecommendations: Entry(english: "Preparing recommendations", simplifiedChinese: "正在整理清理建议"),
        .privacyPolicy: Entry(english: "Privacy Policy", simplifiedChinese: "隐私政策"),
        .privacySupport: Entry(english: "Privacy & Support", simplifiedChinese: "隐私与支持"),
        .proActive: Entry(english: "Pro active", simplifiedChinese: "Pro 已激活"),
        .processing: Entry(english: "Processing…", simplifiedChinese: "处理中…"),
        .processSelected: Entry(english: "Process Selected", simplifiedChinese: "处理所选项目"),
        .projectBuildData: Entry(english: "Project Build Data", simplifiedChinese: "项目构建数据"),
        .proSubscriptionsRenewAutomaticallyUnlessCancelledAtLeast24HoursBeforeTheEndOfTheCurrentPeriodPay: Entry(english: "Pro subscriptions renew automatically unless cancelled at least 24 hours before the end of the current period. Payment and renewal are handled by Apple. You can manage or cancel a subscription in App Store account settings. A lifetime purchase unlocks Pro without a recurring fee for as long as LumaClean remains available and compatible. Refund requests are handled under Apple’s policies.", simplifiedChinese: "Pro 订阅会自动续订，除非你在当前周期结束前至少 24 小时取消。付款和续订由 Apple 处理。你可以在 App Store 账户设置中管理或取消订阅。买断版在 LumaClean 持续提供且与系统兼容期间，以非订阅方式解锁 Pro。退款申请按 Apple 政策处理。"),
        .protected: Entry(english: "Protected", simplifiedChinese: "已保护"),
        .protectedValue: Entry(english: "Protected %@", simplifiedChinese: "已保护 %@"),
        .purchases: Entry(english: "Purchases", simplifiedChinese: "购买"),
        .purchasesAreProcessedByAppleThroughTheAppStoreAppleMayProcessPurchaseAndAccountInformationUnderA: Entry(english: "Purchases are processed by Apple through the App Store. Apple may process purchase and account information under Apple’s privacy policy. LumaClean receives only the verified entitlement required to unlock Pro features.", simplifiedChinese: "购买由 Apple 通过 App Store 处理。Apple 可能依据其隐私政策处理购买与账户信息。LumaClean 只接收用于解锁 Pro 的已验证权益。"),
        .quarantinedDownloads: Entry(english: "Quarantined Downloads", simplifiedChinese: "隔离的下载项"),
        .quarantinedDownloadsBrowserExtensionsAndLocalPrivacyDataNotAFullAntivirusEngine: Entry(english: "Quarantined downloads, browser extensions, and local privacy data—not a full antivirus engine.", simplifiedChinese: "检查隔离下载项、浏览器扩展和本机隐私数据；这不是完整的杀毒引擎。"),
        .quarantinedDownloadsExtensionsAndLocalPrivacyData: Entry(english: "Quarantined downloads, extensions, and local privacy data", simplifiedChinese: "隔离下载项、扩展和本机隐私数据"),
        .readingApplicationDetails: Entry(english: "Reading application details…", simplifiedChinese: "正在读取应用详情…"),
        .readingApplications: Entry(english: "Reading applications", simplifiedChinese: "正在读取应用"),
        .readingApplicationsAndUpdateSources: Entry(english: "Reading applications and update sources…", simplifiedChinese: "正在读取应用和更新来源…"),
        .readyToScan: Entry(english: "Ready to scan", simplifiedChinese: "准备扫描"),
        .recentActivity: Entry(english: "Recent activity", simplifiedChinese: "最近活动"),
        .reclaimed: Entry(english: "Reclaimed", simplifiedChinese: "已释放"),
        .reCreatableCachesProducedByMacOsAndApplications: Entry(english: "Re-creatable caches produced by macOS and applications.", simplifiedChinese: "macOS 和应用生成、可重新创建的缓存。"),
        .relativeSize: Entry(english: "Relative size", simplifiedChinese: "相对大小"),
        .removalIsReversible: Entry(english: "Removal is reversible", simplifiedChinese: "清理可以恢复"),
        .removalReview: Entry(english: "Removal Review", simplifiedChinese: "移除检查"),
        .remove: Entry(english: "Remove", simplifiedChinese: "移除"),
        .removeFromProtectedList: Entry(english: "Remove from Protected List", simplifiedChinese: "从保护列表移除"),
        .resetToFullDisk: Entry(english: "Reset to Full Disk (/)", simplifiedChinese: "重置为全电脑磁盘 (/)"),
        .restorePurchases: Entry(english: "Restore Purchases", simplifiedChinese: "恢复购买"),
        .reveal: Entry(english: "Reveal", simplifiedChinese: "显示"),
        .revealInFinder: Entry(english: "Reveal in Finder", simplifiedChinese: "在访达中显示"),
        .review: Entry(english: "Review", simplifiedChinese: "需检查"),
        .reviewClean: Entry(english: "Review & Clean", simplifiedChinese: "检查并清理"),
        .reviewEachModuleAdjustTheSafeRecommendationsThenProcessOnlyWhatYouSelected: Entry(english: "Review each module, adjust the safe recommendations, then process only what you selected.", simplifiedChinese: "逐项检查模块并调整低风险建议，之后仅处理你选择的内容。"),
        .reviewingLocalSecuritySignals: Entry(english: "Reviewing local security signals", simplifiedChinese: "正在检查本机安全信号"),
        .reviewingLocalSecuritySignals2: Entry(english: "Reviewing local security signals…", simplifiedChinese: "正在检查本机安全信号…"),
        .reviewInstalledAppsUpdateSourcesAndAssociatedFilesBeforeRemovingAnything: Entry(english: "Review installed apps, update sources, and associated files before removing anything.", simplifiedChinese: "移除前检查已安装应用、更新来源和关联文件。"),
        .reviewLocallySyncedCloudFolders: Entry(english: "Review locally synced cloud folders", simplifiedChinese: "检查本机同步的云文件夹"),
        .reviewNeeded: Entry(english: "Review needed", simplifiedChinese: "需要检查"),
        .clickStartScanToAnalyzeThisModule: Entry(english: "Click 'Start Scan' to analyze this module and free up space.", simplifiedChinese: "点击“开始扫描”以全面分析此模块并优化空间"),
        .safe: Entry(english: "Safe", simplifiedChinese: "安全项"),
        .safeCleanup: Entry(english: "Safe Cleanup", simplifiedChinese: "安全清理"),
        .safelyReclaimable: Entry(english: "safely reclaimable", simplifiedChinese: "可安全释放"),
        .safeToRemove: Entry(english: "Safe to remove", simplifiedChinese: "可安全移除"),
        .scanAgain: Entry(english: "Scan Again", simplifiedChinese: "重新扫描"),
        .scanNotStartedYet: Entry(english: "Scan Not Started Yet", simplifiedChinese: "尚未开始扫描"),
        .scanning: Entry(english: "Scanning…", simplifiedChinese: "扫描中…"),
        .scanningLocallyOnThisMac: Entry(english: "Scanning locally on this Mac", simplifiedChinese: "正在这台 Mac 上本地扫描"),
        .scanningValue: Entry(english: "Scanning %@…", simplifiedChinese: "正在扫描 %@…"),
        .scanningValue2: Entry(english: "Scanning… %d%%", simplifiedChinese: "正在扫描… %d%%"),
        .scansAndReversibleCleanupHistory: Entry(english: "Scans and reversible cleanup history", simplifiedChinese: "扫描和可恢复清理记录"),
        .searchResults: Entry(english: "Search results", simplifiedChinese: "搜索结果"),
        .security: Entry(english: "Security", simplifiedChinese: "安全"),
        .securityReview: Entry(english: "Security Review", simplifiedChinese: "安全检查"),
        .seeHiddenFilesAndLargeFoldersThenDrillDownBeforeDecidingWhatBelongsInTrash: Entry(english: "See hidden files and large folders, then drill down before deciding what belongs in Trash.", simplifiedChinese: "查看隐藏文件和大型文件夹，逐层分析后再决定哪些内容应移入废纸篓。"),
        .select: Entry(english: "Select", simplifiedChinese: "选择"),
        .selectedFilesAreMovingToTrashAndRemainRecoverable: Entry(english: "Selected files are moving to Trash and remain recoverable.", simplifiedChinese: "所选文件正在移入废纸篓，之后仍可恢复。"),
        .selectedFolder: Entry(english: "Selected folder", simplifiedChinese: "已选文件夹"),
        .selectedInSpaceMap: Entry(english: "Selected in Space Map.", simplifiedChinese: "在空间地图中选择。"),
        .selectedItemsGoToTrashNotPermanentDeletion: Entry(english: "Selected items go to Trash, not permanent deletion.", simplifiedChinese: "所选项目会移入废纸篓，不会被永久删除。"),
        .selectFolder: Entry(english: "Select Folder…", simplifiedChinese: "选择文件夹…"),
        .separator: Entry(english: "·", simplifiedChinese: "·"),
        .settings: Entry(english: "Settings", simplifiedChinese: "设置"),
        .similarImages: Entry(english: "Similar Images", simplifiedChinese: "相似图片"),
        .simplifiedChinese: Entry(english: "Simplified Chinese", simplifiedChinese: "简体中文"),
        .smartScan: Entry(english: "Smart Scan", simplifiedChinese: "智能扫描"),
        .smartScanCompleted: Entry(english: "Smart Scan completed", simplifiedChinese: "智能扫描已完成"),
        .smartScanCompletedValue: Entry(english: "Smart Scan completed %@", simplifiedChinese: "智能扫描完成于 %@"),
        .smartScanFeatureModulesAndSystemMessagesUpdateTogether: Entry(english: "Smart Scan, feature modules, and system messages update together.", simplifiedChinese: "智能扫描、功能模块和系统提示会同步切换语言。"),
        .smartScanIsCheckingEveryCoreModule: Entry(english: "Smart Scan is checking every core module", simplifiedChinese: "智能扫描正在检查所有核心模块"),
        .smartScanIsTheSinglePlaceThatRunsCleanupSecurityStartupApplicationAndFileClutterAnalysisOverview: Entry(english: "Smart Scan is the single place that runs cleanup, security, startup, application, and file-clutter analysis. Overview will remain a read-only dashboard.", simplifiedChinese: "智能扫描是统一执行清理、安全、启动项、应用和文件整理分析的入口；概览仅用于查看结果。"),
        .smartScanNeedsAttention: Entry(english: "Smart Scan needs attention", simplifiedChinese: "智能扫描需要处理"),
        .smartScans: Entry(english: "Smart Scans", simplifiedChinese: "智能扫描"),
        .smartScanSnapshot: Entry(english: "Smart Scan snapshot", simplifiedChinese: "智能扫描概况"),
        .spaceMap: Entry(english: "Space Map", simplifiedChinese: "空间地图"),
        .spaceMapCouldNotReadThisFolder: Entry(english: "Space Map could not read this folder", simplifiedChinese: "空间地图无法读取此文件夹"),
        .softwareUpdate: Entry(english: "Software Update", simplifiedChinese: "软件更新"),
        .spaceMapUsesTheSameExplicitFolderPermissionAsSmartScan: Entry(english: "Space Map uses the same explicit folder permission as Smart Scan.", simplifiedChinese: "空间地图使用与智能扫描相同的明确文件夹权限。"),
        .startSmartScan: Entry(english: "Start Smart Scan", simplifiedChinese: "开始智能扫描"),
        .startupBackground: Entry(english: "Startup & Background", simplifiedChinese: "启动项与后台项目"),
        .startupManager: Entry(english: "Startup Manager", simplifiedChinese: "启动项管理"),
        .status: Entry(english: "Status", simplifiedChinese: "状态"),
        .stopScan: Entry(english: "Stop Scan", simplifiedChinese: "停止扫描"),
        .storage: Entry(english: "Storage", simplifiedChinese: "存储空间"),
        .storageHealthAndRecentResults: Entry(english: "Storage health and recent results", simplifiedChinese: "存储健康和最近结果"),
        .storageHealthAppearsAfterYourFirstSmartScan: Entry(english: "Storage health appears after your first Smart Scan.", simplifiedChinese: "首次智能扫描后会显示存储健康状况。"),
        .storageValueUsedValueAvailableValueReclaimable: Entry(english: "Storage: %@ used, %@ available, %@ reclaimable", simplifiedChinese: "储存空间：已使用 %@，可用 %@，可释放 %@"),
        .store: Entry(english: "Store", simplifiedChinese: "商店"),
        .subscriptionsRenewAutomaticallyUnlessCancelledTheAppStoreShowsTheLocalizedPriceAndExactBillingTe: Entry(english: "Subscriptions renew automatically unless cancelled. The App Store shows the localized price and exact billing terms before purchase.", simplifiedChinese: "订阅会自动续期，除非你主动取消。购买前，App Store 会显示本地化价格和准确计费条款。"),
        .support: Entry(english: "Support", simplifiedChinese: "支持"),
        .supportFilesAssociatedWithRemovedApplications: Entry(english: "Support files associated with removed applications.", simplifiedChinese: "与已移除应用相关的支持文件。"),
        .symbolicLinksAreNeverRemovedDirectly: Entry(english: "Symbolic links are never removed directly.", simplifiedChinese: "不会直接移除符号链接。"),
        .system: Entry(english: "System", simplifiedChinese: "跟随系统"),
        .systemAppCaches: Entry(english: "System & App Caches", simplifiedChinese: "系统与应用缓存"),
        .systemCleanup: Entry(english: "System Cleanup", simplifiedChinese: "系统清理"),
        .systemScanAccess: Entry(english: "System Scan Access", simplifiedChinese: "系统扫描权限"),
        .systemScanAccessDescription: Entry(english: "One-time access to Macintosh HD lets future scans start immediately. Cleanup and security inspect only their relevant locations.", simplifiedChinese: "一次授权 Macintosh HD 后，后续扫描可直接开始；清理与安全模块只检查各自相关的位置。"),
        .systemScanAccessReady: Entry(english: "System scan ready", simplifiedChinese: "系统扫描已就绪"),
        .systemScanAccessRequired: Entry(english: "Grant one-time access to Macintosh HD. Future scans start immediately without choosing folders in Settings.", simplifiedChinese: "请一次性授权 Macintosh HD；之后无需在设置中选择目录，扫描可直接开始。"),
        .temporaryCachesAndLogsThatAppsCanRecreate: Entry(english: "Temporary caches and logs that apps can recreate.", simplifiedChinese: "应用可以重新生成的临时缓存和日志。"),
        .temporaryFileCreatedDuringNormalAppActivity: Entry(english: "Temporary file created during normal app activity.", simplifiedChinese: "应用正常运行时产生的临时文件。"),
        .termsOfUse: Entry(english: "Terms of Use", simplifiedChinese: "使用条款"),
        .text7DaysFreeThenBilledYearly: Entry(english: "7 days free, then billed yearly", simplifiedChinese: "免费 7 天，之后按年计费"),
        .theAppStoreCouldNotVerifyThisPurchase: Entry(english: "The App Store could not verify this purchase.", simplifiedChinese: "App Store 无法验证此次购买。"),
        .theAppStoreTookTooLongToRespondTryAgain: Entry(english: "The App Store took too long to respond. Try again.", simplifiedChinese: "App Store 响应超时，请重试。"),
        .theDiskRootIsProtected: Entry(english: "The disk root is protected.", simplifiedChinese: "磁盘根目录受保护。"),
        .theItemIsOutsideAFolderYouExplicitlyAuthorized: Entry(english: "The item is outside a folder you explicitly authorized.", simplifiedChinese: "该项目位于你明确授权的文件夹之外。"),
        .theMacAppStoreSandboxAllowsLumacleanToAccessOnlyFoldersYouSelectThroughTheStandardMacOsPicker: Entry(english: "The Mac App Store sandbox lets LumaClean remember Home and Applications only after you grant each location through the standard macOS picker.", simplifiedChinese: "Mac App Store 沙盒要求你通过 macOS 标准选择器分别授权个人文件夹和应用程序文件夹，LumaClean 才能记住访问权限。"),
        .theme: Entry(english: "Theme", simplifiedChinese: "主题"),
        .thereAreNoVisibleOrHiddenItemsToMap: Entry(english: "There are no visible or hidden items to map.", simplifiedChinese: "没有可用于空间映射的可见或隐藏项目。"),
        .theSelectedFolderHasNoMatchingItemsInThisCategory: Entry(english: "System Scan found no matching items in this category.", simplifiedChinese: "系统扫描未在此分类中发现符合条件的项目。"),
        .theseTermsGovernUseOfLumacleanYouRemainInControlOfEverySelectedFileAndAreResponsibleForReviewing: Entry(english: "These Terms govern use of LumaClean. You remain in control of every selected file and are responsible for reviewing items before moving them to Trash.", simplifiedChinese: "本条款适用于 LumaClean。你始终控制所有已选文件，并有责任在移入废纸篓前检查相关项目。"),
        .thisCanTakeLongerForFoldersWithManyNestedFiles: Entry(english: "This can take longer for folders with many nested files.", simplifiedChinese: "包含大量嵌套文件的文件夹可能需要更长时间。"),
        .thisFolderIsEmpty: Entry(english: "This folder is empty", simplifiedChinese: "此文件夹为空"),
        .thisLocationIsCurrentlyUsedByLumaclean: Entry(english: "This location is currently used by LumaClean.", simplifiedChinese: "此位置当前正由 LumaClean 使用。"),
        .thisRemovesScanAndCleanupSummariesFromThisMac: Entry(english: "This removes scan and cleanup summaries from this Mac.", simplifiedChinese: "这会从本机移除扫描和清理汇总。"),
        .thisSystemLocationIsProtected: Entry(english: "This system location is protected.", simplifiedChinese: "此系统位置受保护。"),
        .timeMachineSnapshots: Entry(english: "Time Machine Snapshots", simplifiedChinese: "时间机器快照"),
        .toAnalyzeADetectedCloudFolderChooseAParentFolderThatIncludesItInSmartScanFirst: Entry(english: "To analyze a detected cloud folder, choose a parent folder that includes it in Smart Scan first.", simplifiedChinese: "如需分析检测到的云文件夹，请先在智能扫描中选择包含它的上级文件夹。"),
        .toggleCleanupRecommendations: Entry(english: "Toggle Cleanup recommendations", simplifiedChinese: "切换清理建议"),
        .toggleValue: Entry(english: "Toggle %@", simplifiedChinese: "切换 %@"),
        .toggleValueRecommendations: Entry(english: "Toggle %@ recommendations", simplifiedChinese: "切换 %@ 建议"),
        .tools: Entry(english: "Tools", simplifiedChinese: "工具"),
        .toTheMaximumExtentPermittedByLawLumacleanSLiabilityIsLimitedToTheAmountPaidForTheAppDuringThePre: Entry(english: "To the maximum extent permitted by law, LumaClean’s liability is limited to the amount paid for the app during the previous 12 months. Consumer rights that cannot legally be waived remain unaffected.", simplifiedChinese: "在法律允许的最大范围内，LumaClean 的责任以你过去 12 个月内为应用支付的金额为限。依法不可放弃的消费者权利不受影响。"),
        .trash: Entry(english: "Trash", simplifiedChinese: "废纸篓"),
        .tryAgain: Entry(english: "Try Again", simplifiedChinese: "重试"),
        .unknown: Entry(english: "Unknown", simplifiedChinese: "未知"),
        .smartDuplicateSelectionAppReviewProtectedItemsAndFutureCategoryUpdates: Entry(english: "Smart duplicate selection, app review, protected items, and future category updates.", simplifiedChinese: "解锁智能重复项选择、应用检查、受保护项目与未来分类更新。"),
        .upgradeToPro: Entry(english: "Upgrade to LumaClean Pro", simplifiedChinese: "升级至 LumaClean Pro"),
        .used: Entry(english: "Used", simplifiedChinese: "已使用"),
        .userAgentsAndBackgroundComponents: Entry(english: "User agents and background components.", simplifiedChinese: "用户代理和后台组件。"),
        .userLaunchagentsCanBeReviewedHereModernLoginItemsAndProtectedBackgroundServicesRemainManagedByMa: Entry(english: "User LaunchAgents can be reviewed here. Modern login items and protected background services remain managed by macOS.", simplifiedChinese: "可在这里检查用户 LaunchAgent；现代登录项和受保护的后台服务仍由 macOS 管理。"),
        .userLevelDiagnosticLogsReviewAnythingNeededForTroubleshooting: Entry(english: "User-level diagnostic logs; review anything needed for troubleshooting.", simplifiedChinese: "用户级诊断日志；请保留排查问题仍需使用的内容。"),
        .useThisFolder: Entry(english: "Use This Folder", simplifiedChinese: "使用此文件夹"),
        .valueAvailable: Entry(english: "%@ available", simplifiedChinese: "可用 %@"),
        .valueFailed: Entry(english: "%d failed", simplifiedChinese: "%d 个失败"),
        .valueFiles: Entry(english: "%d files", simplifiedChinese: "%d 个文件"),
        .valueFilesCheckedValueRecommendationsValueSec: Entry(english: "%d files checked · %d recommendations · %.1f sec", simplifiedChinese: "检查 %d 个文件 · %d 条建议 · %.1f 秒"),
        .valueFilesIndexed: Entry(english: "%d files indexed", simplifiedChinese: "已索引 %d 个文件"),
        .valueItemsMovedToTrash: Entry(english: "%d items moved to Trash", simplifiedChinese: "已将 %d 个项目移到废纸篓"),
        .valueItemsValue: Entry(english: "%d items · %@", simplifiedChinese: "%d 个项目 · %@"),
        .valueItems: Entry(english: "%d items", simplifiedChinese: "%d 个项目"),
        .valueManuallyProtectedItems: Entry(english: "%d manually protected items", simplifiedChinese: "%d 个手动保护项目"),
        .valueOfValue: Entry(english: "%d of %d", simplifiedChinese: "%d/%d"),
        .valueOfValueChecked: Entry(english: "%d of %d checked", simplifiedChinese: "已检查 %d/%d"),
        .valueOfValueUsed: Entry(english: "%@ of %@ used", simplifiedChinese: "已使用 %@，共 %@"),
        .valueReclaimedAcrossValueCleanupsHistoryContainsTotalsOnlyNeverFilenames: Entry(english: "%@ reclaimed across %d cleanups. History contains totals only — never filenames.", simplifiedChinese: "共进行 %2$d 次清理，释放 %1$@。历史记录仅保存汇总数据，不保存文件名。"),
        .valueReclaimed: Entry(english: "%@ reclaimed", simplifiedChinese: "已释放 %@"),
        .valueReclaimedSoFar: Entry(english: "%@ reclaimed so far", simplifiedChinese: "目前已释放 %@"),
        .valueSelectedValue: Entry(english: "%d selected · %@", simplifiedChinese: "已选择 %d 个 · %@"),
        .valueItemsSelected: Entry(english: "%d items selected", simplifiedChinese: "已选择 %d 个项目"),
        .valueSelectedYouWillReviewBeforeRemoval: Entry(english: "%@ selected — you will review before removal.", simplifiedChinese: "已选择 %@；移除前仍可再次检查。"),
        .valueUsedOfValue: Entry(english: "%@ used of %@", simplifiedChinese: "已使用 %@，共 %@"),
        .versionValue: Entry(english: "Version %@", simplifiedChinese: "版本 %@"),
        .versionValueNoAnalyticsNoTracking: Entry(english: "Version %@ · No analytics · No tracking", simplifiedChinese: "版本 %@ · 无分析 · 无跟踪"),
        .versionValueValue: Entry(english: "Version %@ (%@)", simplifiedChinese: "版本 %@（%@）"),
        .visuallySimilarImagesFoundUsingOnDeviceAnalysis: Entry(english: "Visually similar images found using on-device analysis.", simplifiedChinese: "通过本机分析发现的视觉相似图片。"),
        .visuallySimilarToAProtectedReferenceCompareBothBeforeRemoving: Entry(english: "Visually similar to a protected reference. Compare both before removing.", simplifiedChinese: "与受保护的参考图片视觉相似；移除前请进行比较。"),
        .waiting: Entry(english: "Waiting", simplifiedChinese: "等待中"),
        .weAnalyzedValueAndFoundSpaceYouCanReclaimWithoutAffectingWhatMatters: Entry(english: "We analyzed %@ and found space you can reclaim without affecting what matters.", simplifiedChinese: "我们已分析 %@，并找到了可释放且不会影响重要内容的空间。"),
        .whyAreSomeFilesProtected: Entry(english: "Why are some files protected?", simplifiedChinese: "为什么有些文件被保护？"),
        .whyDoesLumacleanAskMeToChooseAFolder: Entry(english: "Why does LumaClean ask for system scan access?", simplifiedChinese: "为什么 LumaClean 需要系统扫描访问权限？"),
        .whyThese: Entry(english: "Why these?", simplifiedChinese: "为什么推荐？"),
        .xcodeData: Entry(english: "Xcode Data", simplifiedChinese: "Xcode 数据"),
        .youCanRestoreTheseItemsFromTrashUntilItIsEmptied: Entry(english: "You can restore these items from Trash until it is emptied.", simplifiedChinese: "清空废纸篓前，你都可以恢复这些项目。"),
        .youCanRevokeFolderAccessWithForgetAccessClearCleanupHistoryRemoveProtectedPathsOrDeleteTheAppAnd: Entry(english: "You can revoke system scan access with “Forget System Access,” clear cleanup history, remove protected paths, or delete the app and its container. Items cleaned by LumaClean are moved to the system Trash and remain recoverable until Trash is emptied.", simplifiedChinese: "你可以使用“忘记系统访问权限”撤销系统扫描权限、清空清理历史、移除受保护路径，或删除应用及其容器。LumaClean 清理的项目会移到系统废纸篓，在废纸篓被清空前仍可恢复。"),
        .youChooseTheFolder: Entry(english: "You grant each location", simplifiedChinese: "由你逐项授权"),
        .youReviewEveryItem: Entry(english: "You review every item", simplifiedChinese: "每个项目都可检查"),
        .yourRecommendationsAreReady: Entry(english: "Your recommendations are ready", simplifiedChinese: "检查建议已准备好"),
        .movedValueItemsToTrashValueItemsCouldNotBeMoved: Entry(english: "Moved %d items to Trash. %d items could not be moved.", simplifiedChinese: "已将 %d 个项目移到废纸篓；有 %d 个项目未能移动。"),
        .percentComplete: Entry(english: "%d%% complete", simplifiedChinese: "已完成 %d%%"),
        .privacyPolicyContent: Entry(english: "Effective date: July 29, 2026\n\nLumaClean is private by design. System Scan covers only the startup disk you explicitly grant through the standard macOS picker. Cleanup and security checks inspect only locations relevant to removable files or security findings. Filenames, paths, file contents, hashes, scan results, and cleanup history never leave your Mac.\n\nData collection\nLumaClean does not collect personal data, usage analytics, advertising identifiers, diagnostics, or tracking data. The app has no account system and contains no advertising or analytics SDK.\n\nLocal data\nLumaClean stores your appearance preference, a security-scoped bookmark for the startup disk, protected file paths, purchase entitlement information provided by Apple, and cleanup totals. Cleanup history contains a date, item count, and reclaimed byte total — never filenames or paths. Detailed scan results remain only for the current app session and are discarded when the app closes.\n\nSoftware update checks\nWhen you manually check Software Updater, LumaClean sends only the bundle identifiers of Mac App Store apps found in the authorized Applications location to Apple’s iTunes Lookup API. Apple returns public version metadata, which is cached locally for display on the next visit. LumaClean does not send filenames, paths, file contents, hashes, scan results, or cleanup history.\n\nPurchases\nPurchases are processed by Apple through the App Store. Apple may process purchase and account information under Apple’s privacy policy. LumaClean receives only the verified entitlement required to unlock Pro features.\n\nDeletion and choices\nYou can revoke startup-disk access in macOS or replace the authorization from a scan page, clear cleanup history, remove protected paths, or delete the app and its container. Items cleaned by LumaClean are moved to the system Trash and remain recoverable until Trash is emptied.\n\nChildren\nLumaClean is a general-audience utility and does not knowingly collect information from children or anyone else.\n\nChanges and contact\nMaterial policy changes will be reflected in the app and at https://lumaclean.app/privacy. Contact privacy@lumaclean.app with privacy questions.", simplifiedChinese: "生效日期：2026 年 7 月 29 日\n\nLumaClean 将隐私作为默认设计。系统扫描只覆盖你通过 macOS 标准选择器明确授权的启动磁盘；清理与安全检查只检查与可清理文件或安全问题相关的位置。文件名、路径、文件内容、哈希、扫描结果和清理历史都不会离开你的 Mac。\n\n数据收集\nLumaClean 不收集个人数据、使用分析、广告标识符、诊断数据或跟踪数据。应用没有账户系统，也不包含广告或分析 SDK。\n\n本机数据\nLumaClean 会在本机保存外观偏好、启动磁盘的安全范围书签、受保护文件路径、Apple 提供的购买权益状态，以及清理总量。清理历史只包含日期、项目数量和释放的字节数，不包含文件名或路径。详细扫描结果只在本次应用运行期间保留，关闭应用后即丢弃。\n\n软件更新检查\n当你在“软件更新”中手动检查时，LumaClean 只会把已授权“应用程序”位置中的 Mac App Store 应用 bundle identifier 发送给 Apple iTunes Lookup API，以获取公开版本信息；结果会缓存在本机，供下次进入页面时显示。LumaClean 不会发送文件名、路径、文件内容、哈希、扫描结果或清理历史。\n\n购买\n购买由 Apple 通过 App Store 处理。Apple 可能依据其隐私政策处理购买与账户信息。LumaClean 只接收用于解锁 Pro 的已验证权益。\n\n删除与选择\n你可以在 macOS 中撤销启动磁盘访问权限，或从扫描页面重新选择授权，也可以清空清理历史、移除保护路径，或删除应用及其容器。LumaClean 清理的项目会移到系统废纸篓，在废纸篓被清空前仍可恢复。\n\n儿童\nLumaClean 是面向一般用户的工具，不会有意收集儿童或其他任何人的信息。\n\n变更与联系\n重大政策变更会在应用内及 https://lumaclean.app/privacy 更新。如有隐私问题，请联系 privacy@lumaclean.app。"),
        .termsOfUseContent: Entry(english: "Effective date: July 18, 2026\n\nThese Terms govern use of LumaClean. You remain in control of every selected file and are responsible for reviewing items before moving them to Trash.\n\nLumaClean provides storage analysis and file-management recommendations on an “as available” basis. Classification is designed conservatively but cannot determine the personal value of a file. The app never permanently deletes files; macOS Trash behavior and recovery availability are controlled by the operating system and by you.\n\nPro subscriptions renew automatically unless cancelled at least 24 hours before the end of the current period. Payment and renewal are handled by Apple. You can manage or cancel a subscription in App Store account settings. A lifetime purchase unlocks Pro without a recurring fee for as long as LumaClean remains available and compatible. Refund requests are handled under Apple’s policies.\n\nDo not use LumaClean to access files you do not own or have permission to manage, interfere with system security, or violate applicable law.\n\nTo the maximum extent permitted by law, LumaClean’s liability is limited to the amount paid for the app during the previous 12 months. Consumer rights that cannot legally be waived remain unaffected.\n\nContact legal@lumaclean.app for legal questions.", simplifiedChinese: "生效日期：2026 年 7 月 18 日\n\n本条款适用于 LumaClean。你始终控制所有已选文件，并有责任在移入废纸篓前检查相关项目。\n\nLumaClean 按“可用状态”提供存储分析和文件管理建议。分类逻辑采取保守设计，但无法判断某个文件对你的个人价值。应用不会永久删除文件；macOS 废纸篓的行为和恢复可用性由操作系统及你本人控制。\n\nPro 订阅会自动续订，除非你在当前周期结束前至少 24 小时取消。付款和续订由 Apple 处理。你可以在 App Store 账户设置中管理或取消订阅。买断版在 LumaClean 持续提供且与系统兼容期间，以非订阅方式解锁 Pro。退款申请按 Apple 政策处理。\n\n不得使用 LumaClean 访问你不拥有或无权管理的文件、干扰系统安全，或违反适用法律。\n\n在法律允许的最大范围内，LumaClean 的责任以你过去 12 个月内为应用支付的金额为限。依法不可放弃的消费者权利不受影响。\n\n法律问题请联系 legal@lumaclean.app。"),
        .supportContent: Entry(english: "LumaClean Support\n\nBefore contacting support, note the macOS version, LumaClean version, startup-disk access status, and the exact message shown. Never send private files or full file paths unless you have removed personal information.\n\nCommon questions\n\nWhy does LumaClean ask for system scan access?\nThe Mac App Store sandbox requires you to grant Macintosh HD once through the standard macOS picker. LumaClean stores the security-scoped bookmark locally so future scans can start without another folder choice.\n\nDoes LumaClean permanently delete files?\nNo. Cleanup uses the system Trash. Open Trash in Finder to restore an item.\n\nWhy are some files protected?\nDuplicate groups always keep one copy, and you can add any item to the protected list.\n\nHow do I restore Pro?\nOpen Settings and choose Restore Purchases while signed into the App Store account used for purchase.\n\nEmail support@lumaclean.app or visit https://lumaclean.app/support. Typical response target: two business days.", simplifiedChinese: "LumaClean 支持\n\n联系支持前，请记录 macOS 版本、LumaClean 版本、启动磁盘授权状态，以及屏幕上的完整提示。请勿发送私人文件或未经脱敏的完整文件路径。\n\n常见问题\n\n为什么需要系统扫描访问权限？\nMac App Store 沙盒要求你通过 macOS 标准选择器一次性授权 Macintosh HD。LumaClean 会在本机保存安全范围书签，之后扫描无需再次选择文件夹。\n\nLumaClean 会永久删除文件吗？\n不会。清理使用系统废纸篓，你可以在访达的废纸篓中恢复项目。\n\n为什么有些文件被保护？\n每组重复文件始终保留一份，你也可以手动将任何项目加入保护列表。\n\n如何恢复 Pro？\n使用购买时的 App Store 账户登录，然后在设置中选择“恢复购买”。\n\n请发送邮件至 support@lumaclean.app，或访问 https://lumaclean.app/support。目标响应时间为两个工作日。"),
        .currentUserFolder: Entry(english: "Current User Folder", simplifiedChinese: "当前用户文件夹"),
        .duplicateFilesCategory: Entry(english: "Duplicate Files", simplifiedChinese: "重复文件"),
        .largeFilesCategory: Entry(english: "Large Files", simplifiedChinese: "大文件"),
        .oldFilesCategory: Entry(english: "Old Files", simplifiedChinese: "旧文件"),
        .olderThanOneMonth: Entry(english: "Over 1 Month Ago", simplifiedChinese: "一月前"),
        .olderThanOneYear: Entry(english: "Over 1 Year Ago", simplifiedChinese: "一年前"),
        .fileOrganizerDescription: Entry(english: "Review duplicates, similar images, large files, and old files to reclaim space.", simplifiedChinese: "检查重复文件、相似图片、大文件与久未使用的旧文件，轻松回收硬盘空间。"),
        .reScan: Entry(english: "Re-scan", simplifiedChinese: "重新扫描"),
        .selectFolderToAnalyze: Entry(english: "Select Folder to Analyze", simplifiedChinese: "选择要分析的文件夹"),
        .allSizes: Entry(english: "All Sizes", simplifiedChinese: "全部大小"),
        .over50Mb: Entry(english: "> 50 MB", simplifiedChinese: "> 50 MB"),
        .over100Mb: Entry(english: "> 100 MB", simplifiedChinese: "> 100 MB"),
        .over500Mb: Entry(english: "> 500 MB", simplifiedChinese: "> 500 MB"),
        .allTimeRanges: Entry(english: "All Time Ranges", simplifiedChinese: "全部时间"),
        .keepOneCopyProtected: Entry(english: "One copy in each duplicate group is protected automatically.", simplifiedChinese: "每组重复文件已自动保护一份，防止误删。"),
        .unusedLanguageFiles: Entry(english: "Unused Language Files", simplifiedChinese: "未使用的多语言包"),
        .unusedApplications: Entry(english: "Unused Apps", simplifiedChinese: "不常用应用"),
        .malwareSignals: Entry(english: "Malware & Suspicious Signals", simplifiedChinese: "恶意软件与可疑可执行信号"),
        .appUpdater: Entry(english: "Software Updater", simplifiedChinese: "软件更新"),
        .outdatedApps: Entry(english: "Outdated Applications", simplifiedChinese: "待更新的应用"),
        .allAppsUpToDate: Entry(english: "All applications are up to date", simplifiedChinese: "所有应用均为最新版本"),
        .checkForUpdates: Entry(english: "Check for Updates", simplifiedChinese: "检查更新"),
        .scanCompletedInValueSeconds: Entry(english: "Scan completed in %.1f seconds", simplifiedChinese: "扫描用时 %.1f 秒"),
        .updateInformationUnavailable: Entry(english: "Update information unavailable", simplifiedChinese: "暂无可用更新信息"),
        .macAppStoreUpdateInformationIsUnavailableForThisApplication: Entry(english: "Mac App Store update information is unavailable for this application.", simplifiedChinese: "此应用暂无可用的 Mac App Store 更新信息。"),
        .quickLookPlugins: Entry(english: "QuickLook Plugins", simplifiedChinese: "QuickLook 预览插件"),
        .preferencePanes: Entry(english: "Preference Panes", simplifiedChinese: "系统偏好设置面板"),
        .internetPlugins: Entry(english: "Internet Plug-Ins", simplifiedChinese: "网络与浏览器插件"),
        .inputMethods: Entry(english: "Input Methods", simplifiedChinese: "输入法扩展"),
        .audioPlugins: Entry(english: "Audio Plug-Ins", simplifiedChinese: "音频插件"),
        .menuBarCompanion: Entry(english: "Menu Bar Companion", simplifiedChinese: "菜单栏常驻助手"),
        .showMenuBarCompanionInTopMenuBar: Entry(english: "Show Menu Bar Companion", simplifiedChinese: "显示顶部菜单栏助手"),
        .realTimeMonitoringOfCpuMemoryDiskBatteryAndNetworkSpeed: Entry(english: "Real-time monitoring of CPU, RAM, disk space, battery health, and network speed.", simplifiedChinese: "在 macOS 顶部菜单栏实时监控 CPU、内存、磁盘空间、电池健康与网络网速。"),
        .cpuUsage: Entry(english: "CPU Usage", simplifiedChinese: "CPU 占用"),
        .ramUsage: Entry(english: "RAM Usage", simplifiedChinese: "内存占用"),
        .networkSpeed: Entry(english: "Network Speed", simplifiedChinese: "网络网速"),
        .batteryHealth: Entry(english: "Battery Health", simplifiedChinese: "电池健康"),
        .batteryLevel: Entry(english: "Battery Level", simplifiedChinese: "电池电量"),
        .batteryPower: Entry(english: "Battery Power", simplifiedChinese: "使用电池"),
        .batteryStatus: Entry(english: "Battery", simplifiedChinese: "电池状态"),
        .freeRamNow: Entry(english: "Free RAM", simplifiedChinese: "释放内存"),
        .flushDnsCache: Entry(english: "Flush DNS Cache", simplifiedChinese: "刷新 DNS 缓存"),
        .purgeRamMemory: Entry(english: "Purge Inactive RAM", simplifiedChinese: "释放被占用的空闲内存"),
        .reindexSpotlight: Entry(english: "Reindex Spotlight Search", simplifiedChinese: "重新构建 Spotlight 索引"),
        .rebuildLaunchServices: Entry(english: "Rebuild LaunchServices", simplifiedChinese: "重建 LaunchServices 关联数据库"),
        .runSelectedMaintenance: Entry(english: "Run Selected Maintenance", simplifiedChinese: "运行所选维护任务"),
        .maintenanceTasksCompleted: Entry(english: "Maintenance tasks completed", simplifiedChinese: "系统维护任务完成"),
        .maintenanceRequiresAPrivilegedHelperAndIsUnavailableInThisAppStoreBuild: Entry(english: "These maintenance operations require a privileged helper and are unavailable in this Mac App Store build.", simplifiedChinese: "这些维护操作需要特权辅助程序，无法在当前 Mac App Store 沙盒版本中执行。"),
        .extensions: Entry(english: "Extensions & Plugins", simplifiedChinese: "扩展与插件管理"),
        .moveThisExtensionToTrash: Entry(english: "Move this extension to Trash?", simplifiedChinese: "将此扩展移到废纸篓？"),
        .manageSystemExtensionsAndPlugins: Entry(english: "Review and remove QuickLook plugins, Preference Panes, and input extensions.", simplifiedChinese: "审查并管理 QuickLook 预览插件、系统设置面板及输入法扩展。"),
        .softwareUpdater: Entry(english: "Software Updater", simplifiedChinese: "软件更新提醒"),
        .scanForOutdatedApplications: Entry(english: "Review installed applications and version updates.", simplifiedChinese: "扫描已安装应用程序版本并进行升级提醒。"),
        .unusedLanguagesInApplications: Entry(english: "Non-primary localization packages inside app resources", simplifiedChinese: "应用包内部非主语言的本地化包"),
        .suspiciousLaunchSignals: Entry(english: "Launch items pointing to temporary or non-standard paths", simplifiedChinese: "指向临时目录或未签名可疑路径的引导项"),
        .appUpdaterDescription: Entry(english: "Keep installed applications updated for performance and security.", simplifiedChinese: "及时更新已安装应用以提升性能与安全性。"),
        .extensionManagerDescription: Entry(english: "Manage QuickLook plugins, Preference Panes, and system integrations.", simplifiedChinese: "统一管理 QuickLook 插件、系统偏好设置面板及扩展。"),
        .noItemsFound: Entry(english: "No items found", simplifiedChinese: "未找到任何相关项目"),
        .upToDate: Entry(english: "Up to date", simplifiedChinese: "已是最新版本"),
        .cpuLoad: Entry(english: "CPU Load", simplifiedChinese: "CPU 负载"),
        .memoryDetails: Entry(english: "Memory Breakdown", simplifiedChinese: "内存使用明细"),
        .topProcesses: Entry(english: "Top Processes", simplifiedChinese: "高占用进程"),
        .systemUsage: Entry(english: "System", simplifiedChinese: "系统"),
        .userUsage: Entry(english: "User", simplifiedChinese: "用户"),
        .idleUsage: Entry(english: "Idle", simplifiedChinese: "空闲"),
        .appMemory: Entry(english: "App Memory", simplifiedChinese: "App 内存"),
        .wiredMemory: Entry(english: "Wired Memory", simplifiedChinese: "联动内存"),
        .compressedMemory: Entry(english: "Compressed", simplifiedChinese: "被压缩"),
        .compactKilobytesValue: Entry(english: "%.0fK", simplifiedChinese: "%.0fK"),
        .compactMegabytesValue: Entry(english: "%.1fM", simplifiedChinese: "%.1fM"),
        .decimalPercentValue: Entry(english: "%.1f%%", simplifiedChinese: "%.1f%%"),
        .swapUsed: Entry(english: "Swap Used", simplifiedChinese: "交换区"),
        .diskReadWrite: Entry(english: "Disk Speed", simplifiedChinese: "磁盘读写"),
        .diskReadWriteValue: Entry(english: "Read %@/s · Write %@/s", simplifiedChinese: "读取 %@/s · 写入 %@/s"),
        .downloadSpeed: Entry(english: "↓ Download", simplifiedChinese: "↓ 下载"),
        .kilobytesPerSecondValue: Entry(english: "%.0f KB/s", simplifiedChinese: "%.0f KB/s"),
        .localAddress: Entry(english: "Local Address", simplifiedChinese: "本机地址"),
        .megabytesPerSecondValue: Entry(english: "%.1f MB/s", simplifiedChinese: "%.1f MB/s"),
        .menuBarCpuLabel: Entry(english: "CPU", simplifiedChinese: "CPU"),
        .menuBarCpuValue: Entry(english: "CPU %.0f%%", simplifiedChinese: "CPU %.0f%%"),
        .menuBarDiskLabel: Entry(english: "SSD", simplifiedChinese: "SSD"),
        .menuBarDiskValue: Entry(english: "SSD %.0f%%", simplifiedChinese: "SSD %.0f%%"),
        .menuBarNetworkValue: Entry(english: "↓%@  ↑%@", simplifiedChinese: "↓%@  ↑%@"),
        .menuBarRamLabel: Entry(english: "RAM", simplifiedChinese: "RAM"),
        .menuBarRamValue: Entry(english: "RAM %.0f%%", simplifiedChinese: "RAM %.0f%%"),
        .networkTraffic: Entry(english: "Network Speed", simplifiedChinese: "网络速率"),
        .networkInterface: Entry(english: "Network Interface", simplifiedChinese: "网络接口"),
        .notAvailable: Entry(english: "N/A", simplifiedChinese: "不可用"),
        .powerSource: Entry(english: "Power Source", simplifiedChinese: "供电来源"),
        .processCpuValue: Entry(english: "%.1f%% CPU", simplifiedChinese: "%.1f%% CPU"),
        .speedPerSecondValue: Entry(english: "%@/s", simplifiedChinese: "%@/秒"),
        .charging: Entry(english: "Charging", simplifiedChinese: "正在充电"),
        .uploadSpeed: Entry(english: "↑ Upload", simplifiedChinese: "↑ 上传"),
        .wholePercentValue: Entry(english: "%.0f%%", simplifiedChinese: "%.0f%%"),
        .scanThisModule: Entry(english: "Scan This Category", simplifiedChinese: "扫描当前分类"),
        .startSpaceMapScan: Entry(english: "Start Space Map Scan", simplifiedChinese: "开始空间地图扫描"),
        .spaceMapNotScannedYet: Entry(english: "Click 'Start Space Map Scan' to analyze folder storage", simplifiedChinese: "点击“开始空间地图扫描”以分析文件夹磁盘空间"),
        .newVersionAvailable: Entry(english: "New Version Available", simplifiedChinese: "有新版本可用"),
        .update: Entry(english: "Update", simplifiedChinese: "更新"),
        .appExtensions: Entry(english: "App Extensions & PlugIns", simplifiedChinese: "应用扩展与插件"),
        .showCpuInMenuBar: Entry(english: "Show CPU Usage (CPU 32%)", simplifiedChinese: "在菜单栏显示 CPU 使用率 (CPU 32%)"),
        .showRamInMenuBar: Entry(english: "Show Memory Usage (RAM 81%)", simplifiedChinese: "在菜单栏显示 内存使用率 (RAM 81%)"),
        .showDiskInMenuBar: Entry(english: "Show SSD Storage (SSD 69%)", simplifiedChinese: "在菜单栏显示 磁盘占用率 (SSD 69%)"),
        .showNetInMenuBar: Entry(english: "Show Realtime Speed (↓1K ↑0K)", simplifiedChinese: "在菜单栏显示 实时网速 (↓1K ↑0K)"),
        .systemJunk: Entry(english: "System Junk", simplifiedChinese: "系统垃圾"),
        .userCacheFiles: Entry(english: "User Cache Files", simplifiedChinese: "用户缓存文件"),
        .userLogFiles: Entry(english: "User Log Files", simplifiedChinese: "用户日志文件"),
        .selectSmart: Entry(english: "Select: Smart", simplifiedChinese: "选择: 智能"),
        .startScan: Entry(english: "Start Scan", simplifiedChinese: "开始扫描"),
        .selectAll: Entry(english: "Select All", simplifiedChinese: "全选"),
        .deselectAll: Entry(english: "Deselect All", simplifiedChinese: "取消全选"),
        .loginItemsDescription: Entry(english: "Manage applications that start automatically when you log in. Don't let your Mac waste performance on unneeded processes.", simplifiedChinese: "管理在开机时可以自动启动的应用程序。不要让您的 Mac 将太多性能浪费在不需要的进程上。"),
        .backgroundItemsDescription: Entry(english: "Manage processes and applications running in the background. You may not need or want certain processes running in the background.", simplifiedChinese: "管理在后台运行的进程和应用程序。您可能不需要或不希望某些进程或应用程序在后台运行。"),
        .weChat: Entry(english: "WeChat", simplifiedChinese: "微信"),
        .google: Entry(english: "Google", simplifiedChinese: "Google"),
        .dingTalk: Entry(english: "DingTalk", simplifiedChinese: "钉钉"),
        .weChatDeveloperTools: Entry(english: "WeChat Developer Tools", simplifiedChinese: "微信开发者工具"),
        .chrome360: Entry(english: "360Chrome", simplifiedChinese: "360 极速浏览器"),
        .microsoftEdge: Entry(english: "Microsoft Edge", simplifiedChinese: "Microsoft Edge"),
        .safari: Entry(english: "Safari", simplifiedChinese: "Safari"),
        .doubao: Entry(english: "Doubao", simplifiedChinese: "豆包"),
        .figma: Entry(english: "Figma", simplifiedChinese: "Figma"),
    ]

    static func setLanguage(_ newLanguage: AppLanguage) {
        lock.lock()
        language = newLanguage
        lock.unlock()
    }

    static var resolvedLanguage: AppLanguage {
        lock.lock()
        let selected = language
        lock.unlock()
        guard selected == .system else { return selected }
        return Locale.preferredLanguages.first?.lowercased().hasPrefix("zh") == true
            ? .simplifiedChinese
            : .english
    }

    static func text(_ key: AppTextKey) -> String {
        guard let entry = entries[key] else {
            assertionFailure("Missing AppText entry for \(key.rawValue)")
            return key.rawValue
        }
        return resolvedLanguage == .simplifiedChinese
            ? entry.simplifiedChinese
            : entry.english
    }

    static func format(_ key: AppTextKey, _ arguments: CVarArg...) -> String {
        let sanitized: [CVarArg] = arguments.map { arg in
            if let str = arg as? String {
                return str as NSString
            }
            return arg
        }
        return String(format: text(key), locale: resolvedLanguage.locale, arguments: sanitized)
    }

    static func hasCompleteTranslations(for key: AppTextKey) -> Bool {
        guard let entry = entries[key] else { return false }
        return !entry.english.isEmpty && !entry.simplifiedChinese.isEmpty
    }
}
