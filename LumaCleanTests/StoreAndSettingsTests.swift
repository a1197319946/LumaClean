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

        AppText.setLanguage(.simplifiedChinese)
        XCTAssertEqual(AppText.text(.overview), "概览")
        XCTAssertEqual(AppText.format(.percentComplete, 72), "已完成 72%")
    }

    func testProtectedListCanBeCleared() {
        let settings = SettingsStore(defaults: defaults)
        settings.toggleProtection(for: URL(fileURLWithPath: "/tmp/keep-me"))
        XCTAssertEqual(settings.protectedPaths.count, 1)
        settings.clearProtectedPaths()
        XCTAssertTrue(settings.protectedPaths.isEmpty)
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

    func testFreeQuotaStartsAtTwoGigabytesAndThenUsesMonthlyAllowance() {
        let quota = FreeQuotaStore(defaults: defaults)
        XCTAssertEqual(quota.remainingBytes, 2 * 1_024 * 1_024 * 1_024)
        quota.record(bytes: 100)
        XCTAssertEqual(quota.remainingBytes, 500 * 1_024 * 1_024 - 100)
    }

    func testStoreKitConfigurationLoadsAndLifetimeEntitlementRestores() async throws {
        let session = try SKTestSession(configurationFileNamed: "Products")
        session.disableDialogs = true
        session.clearTransactions()
        let products = try await Product.products(for: PurchaseManager.productIDs)
        XCTAssertEqual(Set(products.map(\.id)), Set(PurchaseManager.productIDs))

        try await session.buyProduct(identifier: PurchaseManager.lifetimeID)
        let manager = PurchaseManager()
        await manager.refreshEntitlements()
        XCTAssertTrue(manager.isPro)
        XCTAssertTrue(manager.purchasedProductIDs.contains(PurchaseManager.lifetimeID))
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
