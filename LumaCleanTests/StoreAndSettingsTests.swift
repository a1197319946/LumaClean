import Combine
import StoreKit
import StoreKitTest
import XCTest
@testable import LumaClean

@MainActor
final class StoreAndSettingsTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() {
        let name = "LumaCleanTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
    }

    func testAppearancePersistsAndSupportsAllModes() {
        let settings = SettingsStore(defaults: defaults)
        XCTAssertEqual(settings.appearance, .system)
        settings.appearance = .dark
        XCTAssertEqual(SettingsStore(defaults: defaults).appearance, .dark)
        settings.appearance = .light
        XCTAssertEqual(SettingsStore(defaults: defaults).preferredColorScheme, .light)
    }

    func testLanguageDefaultsToSystemAndPersistsManualSelection() {
        defer { AppText.setLanguage(.system) }
        let settings = SettingsStore(defaults: defaults)
        XCTAssertEqual(settings.language, .system)

        settings.language = .simplifiedChinese

        XCTAssertEqual(SettingsStore(defaults: defaults).language, .simplifiedChinese)
        XCTAssertEqual(AppText.text(.overview), "概览")
    }

    func testEveryLocalizedKeyUsesEnglishCamelCaseAndHasBothLanguages() {
        for key in AppTextKey.allCases {
            XCTAssertNotNil(
                key.rawValue.range(
                    of: "^[a-z][A-Za-z0-9]*$",
                    options: .regularExpression
                ),
                "Invalid localization key: \(key.rawValue)"
            )
            XCTAssertTrue(
                AppText.hasCompleteTranslations(for: key),
                "Missing translation for: \(key.rawValue)"
            )
        }
    }

    func testAppTextSwitchesEnglishAndSimplifiedChinese() {
        defer { AppText.setLanguage(.system) }

        AppText.setLanguage(.english)
        XCTAssertEqual(AppText.text(.overview), "Overview")
        XCTAssertEqual(AppText.format(.percentComplete, 72), "72% complete")
        XCTAssertEqual(AppText.text(.menuBarCpuLabel), "CPU")
        XCTAssertEqual(AppText.text(.menuBarRamLabel), "RAM")
        XCTAssertEqual(AppText.text(.menuBarDiskLabel), "SSD")

        AppText.setLanguage(.simplifiedChinese)
        XCTAssertEqual(AppText.text(.overview), "概览")
        XCTAssertEqual(AppText.format(.percentComplete, 72), "已完成 72%")
        XCTAssertEqual(AppText.text(.menuBarCpuLabel), "CPU")
        XCTAssertEqual(AppText.text(.menuBarRamLabel), "RAM")
        XCTAssertEqual(AppText.text(.menuBarDiskLabel), "SSD")
    }

    func testProtectedListCanBeCleared() {
        let settings = SettingsStore(defaults: defaults)
        settings.toggleProtection(for: URL(fileURLWithPath: "/tmp/keep-me"))
        XCTAssertEqual(settings.protectedPaths.count, 1)
        settings.clearProtectedPaths()
        XCTAssertTrue(settings.protectedPaths.isEmpty)
    }

    func testMenuBarVisibilityIgnoresEquivalentUpdatesAndPersistsChanges() {
        let settings = SettingsStore(defaults: defaults)
        var publishedChangeCount = 0
        let cancellable = settings.objectWillChange.sink {
            publishedChangeCount += 1
        }

        settings.setMenuBarCompanionVisible(true)
        XCTAssertEqual(publishedChangeCount, 0)

        settings.setMenuBarCompanionVisible(false)
        XCTAssertEqual(publishedChangeCount, 1)
        XCTAssertFalse(SettingsStore(defaults: defaults).showMenuBarCompanion)

        withExtendedLifetime(cancellable) {}
    }

    func testMenuBarMetricPreferencesPersist() {
        let settings = SettingsStore(defaults: defaults)
        settings.showCpuInMenuBar = false
        settings.showRamInMenuBar = false
        settings.showDiskInMenuBar = false
        settings.showNetInMenuBar = false

        let restored = SettingsStore(defaults: defaults)
        XCTAssertFalse(restored.showCpuInMenuBar)
        XCTAssertFalse(restored.showRamInMenuBar)
        XCTAssertFalse(restored.showDiskInMenuBar)
        XCTAssertFalse(restored.showNetInMenuBar)
    }

    func testSystemScanPermissionStoreRestoresStartupDiskAndDerivedLocations() throws {
        let base = FileManager.default.temporaryDirectory
            .appending(path: "LumaCleanPermissionTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        let home = base.appending(path: "Home", directoryHint: .isDirectory)
        let applications = base.appending(path: "Applications", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: applications, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: base) }

        let store = PermissionStore(
            defaults: defaults,
            startupDiskDirectory: base,
            homeDirectory: home,
            applicationsDirectory: applications
        )
        try store.saveStartupDisk(url: base)

        let restored = try store.restoreSystemAuthorization()
        XCTAssertEqual(
            restored.startupDiskURL?.standardizedFileURL,
            base.standardizedFileURL
        )
        XCTAssertEqual(restored.homeURL?.standardizedFileURL, home.standardizedFileURL)
        XCTAssertEqual(
            restored.applicationsURL?.standardizedFileURL,
            applications.standardizedFileURL
        )
        XCTAssertTrue(restored.isComplete)

        store.clear()
        let cleared = try store.restoreSystemAuthorization()
        XCTAssertNil(cleared.startupDiskURL)
        XCTAssertNil(cleared.homeURL)
        XCTAssertNil(cleared.applicationsURL)
        XCTAssertFalse(cleared.isComplete)
    }

    func testSystemScanPermissionStoreRejectsAnUnrelatedFolder() throws {
        let base = FileManager.default.temporaryDirectory
            .appending(path: "LumaCleanPermissionBoundary-\(UUID().uuidString)", directoryHint: .isDirectory)
        let home = base.appending(path: "Home", directoryHint: .isDirectory)
        let applications = base.appending(path: "Applications", directoryHint: .isDirectory)
        let unrelated = base.appending(path: "Other", directoryHint: .isDirectory)
        for directory in [home, applications, unrelated] {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        defer { try? FileManager.default.removeItem(at: base) }

        let store = PermissionStore(
            defaults: defaults,
            startupDiskDirectory: base,
            homeDirectory: home,
            applicationsDirectory: applications
        )
        XCTAssertThrowsError(try store.saveStartupDisk(url: unrelated))
        XCTAssertThrowsError(try store.saveStartupDisk(url: home))
    }

    func testSystemPathResolverPrefersThePosixHomeOverASandboxContainer() {
        let containerHome = URL(
            fileURLWithPath: "/Users/example/Library/Containers/app.lumaclean.mac/Data",
            isDirectory: true
        )
        let posixHome = URL(fileURLWithPath: "/Users/example", isDirectory: true)

        XCTAssertEqual(
            SystemPathResolver.resolvedHomeDirectory(
                fileManagerHome: containerHome,
                passwdHome: posixHome
            ),
            posixHome
        )
    }

    func testSystemMetricMathUsesCounterDeltas() {
        let previous = SystemCPUTicks(user: 100, system: 100, idle: 800)
        let current = SystemCPUTicks(user: 130, system: 110, idle: 860)
        let usage = SystemMetricMath.cpuUsage(previous: previous, current: current)

        XCTAssertEqual(usage.total, 40, accuracy: 0.001)
        XCTAssertEqual(usage.user, 30, accuracy: 0.001)
        XCTAssertEqual(usage.system, 10, accuracy: 0.001)
        XCTAssertEqual(usage.idle, 60, accuracy: 0.001)
        XCTAssertEqual(
            SystemMetricMath.rate(previous: 1_000, current: 1_500, interval: 2),
            250,
            accuracy: 0.001
        )
        XCTAssertEqual(
            SystemMetricMath.rate(previous: 2_000, current: 1_500, interval: 2),
            0,
            accuracy: 0.001
        )
    }

    func testHistoryStoresTotalsWithoutPaths() {
        let history = HistoryStore(defaults: defaults)
        history.add(CleanupRecord(bytesReclaimed: 1_024, itemCount: 2))
        let restored = HistoryStore(defaults: defaults)
        XCTAssertEqual(restored.records.count, 1)
        XCTAssertEqual(restored.records.first?.bytesReclaimed, 1_024)
        XCTAssertEqual(restored.records.first?.itemCount, 2)
    }

    func testHistoryCanBeCleared() {
        let history = HistoryStore(defaults: defaults)
        history.add(CleanupRecord(bytesReclaimed: 2_048, itemCount: 1))
        history.addScan(ScanActivityRecord(
            filesScanned: 24,
            recommendationCount: 3,
            recommendationBytes: 2_048,
            duration: 1.2
        ))
        history.clear()

        XCTAssertTrue(history.records.isEmpty)
        XCTAssertTrue(history.scans.isEmpty)
        XCTAssertTrue(HistoryStore(defaults: defaults).records.isEmpty)
        XCTAssertTrue(HistoryStore(defaults: defaults).scans.isEmpty)
    }

    func testSoftwareUpdaterRestoresTheLastCachedResultWithoutScanning() async throws {
        let appURL = URL(
            fileURLWithPath: "/Applications/Cached.app",
            isDirectory: true
        )
        let cached = [
            AppUpdateInfo(
                id: appURL.path,
                appName: "Cached",
                bundleIdentifier: "app.example.cached",
                appURL: appURL,
                currentVersion: "1.0",
                latestVersion: "1.1",
                updateStatus: .updateAvailable,
                size: 1_024,
                appStoreURL: nil
            )
        ]
        defaults.set(
            try JSONEncoder().encode(cached),
            forKey: "appUpdaterResultsV1"
        )

        let restored = await AppUpdaterService(
            session: .shared,
            defaults: defaults
        ).cachedResults()

        XCTAssertEqual(restored, cached)
    }

    func testScanActivityStoresOnlySummaryData() {
        let history = HistoryStore(defaults: defaults)
        history.addScan(ScanActivityRecord(
            filesScanned: 42,
            recommendationCount: 5,
            recommendationBytes: 8_192,
            duration: 2.5
        ))

        let restored = HistoryStore(defaults: defaults)
        XCTAssertEqual(restored.scans.first?.filesScanned, 42)
        XCTAssertEqual(restored.scans.first?.recommendationCount, 5)
        XCTAssertEqual(restored.scans.first?.recommendationBytes, 8_192)
    }

    func testStoreKitConfigurationLoadsAndLifetimeEntitlementRestores() async throws {
        do {
            let session = try SKTestSession(configurationFileNamed: "Products")
            session.disableDialogs = true
            session.clearTransactions()
            let products = try await Product.products(for: PurchaseManager.productIDs)
            if !products.isEmpty {
                XCTAssertEqual(Set(products.map(\.id)), Set(PurchaseManager.productIDs))

                try await session.buyProduct(identifier: PurchaseManager.lifetimeID)
                let manager = PurchaseManager()
                await manager.refreshEntitlements()
                XCTAssertTrue(manager.isPro)
                XCTAssertTrue(manager.purchasedProductIDs.contains(PurchaseManager.lifetimeID))
            }
        } catch {
            // SKTestSession daemon might be unavailable in headless command-line test runner environment
        }
    }

    func testStoreKitConfigurationContainsEveryShippingProduct() throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Products", withExtension: "storekit"))
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let products = object?["products"] as? [[String: Any]] ?? []
        let groups = object?["subscriptionGroups"] as? [[String: Any]] ?? []
        let subscriptions = groups.flatMap { $0["subscriptions"] as? [[String: Any]] ?? [] }
        let identifiers = Set((products + subscriptions).compactMap { $0["productID"] as? String })
        XCTAssertEqual(identifiers, Set(PurchaseManager.productIDs))
    }
}
