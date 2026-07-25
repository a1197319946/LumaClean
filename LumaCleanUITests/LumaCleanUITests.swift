import XCTest

final class LumaCleanUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testSmartScanRunsFiveModulesAndCleansSelectedRecommendations() throws {
        let app = launchApp()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 30))

        app.staticTexts["Smart Scan"].firstMatch.click()
        XCTAssertTrue(app.descendants(matching: .any)["smartScan"].waitForExistence(timeout: 5))
        if app.buttons["Re-scan"].waitForExistence(timeout: 3) {
            app.buttons["Re-scan"].click()
        } else if app.buttons["Start Smart Scan"].waitForExistence(timeout: 3) {
            app.buttons["Start Smart Scan"].click()
        }
        XCTAssertTrue(app.staticTexts["Your recommendations are ready"].waitForExistence(timeout: 30))
        for module in ["cleanup", "security", "startup", "applications", "organizer"] {
            XCTAssertTrue(
                app.descendants(matching: .any)["smartScan.module.\(module)"].exists,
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

        app.staticTexts["Activity"].firstMatch.click()
        XCTAssertTrue(app.staticTexts["Cleanup completed"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Smart Scan completed"].exists)
    }

    func testAllPrimaryDestinationsOpen() throws {
        let app = launchApp()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 30))
        let destinations = [
            ("Smart Scan", "smartScan"),
            ("Cleanup Center", "itemList.systemCache"),
            ("Security Review", "itemList.privacyData"),
            ("Startup Manager", "startupManager"),
            ("Applications", "applications"),
            ("File Organizer", "fileOrganizer"),
            ("Space Map", "spaceMap"),
            ("Activity", "activity"),
            ("Settings", "languagePicker")
        ]
        for (title, identifier) in destinations {
            if title == "Settings" {
                app.buttons["sidebar.settings"].click()
            } else {
                app.staticTexts[title].firstMatch.click()
            }
            if title == "Settings" {
                XCTAssertTrue(
                    app.staticTexts["Language"].waitForExistence(timeout: 5),
                    "Expected destination \(title)"
                )
            } else {
                XCTAssertTrue(
                    app.descendants(matching: .any)[identifier].waitForExistence(timeout: 5),
                    "Expected destination \(title)"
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
}
