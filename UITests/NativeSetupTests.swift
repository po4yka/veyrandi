import XCTest

/// The first persistent account journey, on an isolated fresh test store.
@MainActor
final class NativeSetupTests: XCTestCase {
    func testFirstLaunchRequiresCurrencyAndAccountBeforeDashboard() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.setup.continue").isEnabled)
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        XCTAssertTrue(app.shellElement("native.setup.account").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.setup.save").isEnabled)
    }

    func testAcceptedOpeningSurvivesRelaunchAndOpensScopedDetail() async {
        let storeID = UUID().uuidString
        let app = launchShell(ShellLaunch.english + ["-native-test-store", storeID])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        account.typeText("Synthetic reserve")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        opening.typeText("1000.00")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account.")).firstMatch
        XCTAssertTrue(row.exists)
        XCTAssertTrue(row.label.contains("Synthetic reserve"))
        XCTAssertTrue(row.label.contains("€1,000.00"))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.setup.currency").exists)
        XCTAssertTrue(row.label.contains("Synthetic reserve"))
        XCTAssertTrue(row.label.contains("€1,000.00"))
        row.tap()
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Account detail after accepted row tap"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Account detail after accepted row tap"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTAssertTrue(app.shellElement("native.account.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Opening balance"].exists)
    }
}
