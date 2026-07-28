import XCTest

final class LumaCleanUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testSmartScanRunsFiveModulesAndCleansSelectedRecommendations() throws {
        let app = launchApp()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 30))

        app.descendants(matching: .any)["sidebar.smartScan"].firstMatch.click()
        XCTAssertTrue(app.descendants(matching: .any)["smartScan"].waitForExistence(timeout: 5))
        let headerAction = app.buttons["smartScan.headerAction"].firstMatch
        XCTAssertTrue(headerAction.waitForExistence(timeout: 5))
        headerAction.click()
        let scanStartedAt = Date()
        waitWithoutPollingApp(for: 2)
        XCTAssertTrue(
            app.descendants(matching: .any)["smartScan.resultsReady"].waitForExistence(timeout: 6),
            "Smart Scan did not finish"
        )
        XCTAssertLessThan(
            Date().timeIntervalSince(scanStartedAt),
            8,
            "Smart Scan result UI exceeded the 8-second end-to-end budget"
        )
        let scanDuration = app.staticTexts["smartScan.scanDuration"]
        XCTAssertTrue(scanDuration.waitForExistence(timeout: 2))
        let measuredSeconds = Double(scanDuration.value as? String ?? "") ?? .infinity
        XCTAssertLessThan(measuredSeconds, 8, "Smart Scan engine exceeded the 8-second fixture budget")
        for module in ["cleanup", "security", "startup", "applications", "organizer"] {
            XCTAssertTrue(
                app.descendants(matching: .any)["smartScan.module.\(module)"].waitForExistence(timeout: 5),
                "Expected Smart Scan module \(module)"
            )
        }

        let processButton = app.buttons["Process Selected"]
        XCTAssertTrue(processButton.waitForExistence(timeout: 5))
        processButton.click()
        let confirm = app.buttons["smartScanConfirmCleanup"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.click()
        XCTAssertTrue(app.staticTexts["Cleanup finished"].waitForExistence(timeout: 30))
        app.sheets.buttons["Done"].click()

        app.descendants(matching: .any)["sidebar.activity"].firstMatch.click()
        XCTAssertTrue(app.staticTexts["Cleanup completed"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Smart Scan completed"].exists)
    }

    func testAllPrimaryDestinationsOpen() throws {
        let app = launchApp()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 30))
        let destinations = [
            ("smartScan", "smartScan"),
            ("cleanupCenter", "cleanupCenter"),
            ("security", "itemList.privacyData"),
            ("startup", "startupManager"),
            ("applications", "applications"),
            ("updater", "appUpdater"),
            ("extensions", "extensions"),
            ("organizer", "fileOrganizer"),
            ("spaceMap", "spaceMap"),
            ("activity", "activity"),
            ("settings", "languagePicker")
        ]
        for (sidebarKey, identifier) in destinations {
            app.descendants(matching: .any)["sidebar.\(sidebarKey)"].firstMatch.click()
            if sidebarKey == "settings" || sidebarKey == "activity" {
                let title = sidebarKey == "settings" ? "Language" : "Activity"
                XCTAssertTrue(
                    app.staticTexts[title].waitForExistence(timeout: 5),
                    "Expected destination \(sidebarKey)"
                )
            } else {
                XCTAssertTrue(
                    app.descendants(matching: .any)[identifier].waitForExistence(timeout: 5),
                    "Expected destination \(sidebarKey)"
                )
            }
        }
    }

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "--ui-test-fixture",
            "--ui-test-language", "english",
            "-AppleLanguages", "(en)",
            "-AppleLocale", "en_US"
        ]
        app.launch()
        return app
    }

    private func waitWithoutPollingApp(for seconds: TimeInterval) {
        let elapsed = expectation(description: "Allow the app to scan without accessibility polling")
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + seconds) {
            elapsed.fulfill()
        }
        wait(for: [elapsed], timeout: seconds + 1)
    }
}
