import XCTest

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

    func testTimeZoneChangeKeepsSetupAvailableWhileNotificationAuthorizationIsPending() {
        let storeID = UUID().uuidString
        let previousZone = TimeZone.current.identifier == "Pacific/Honolulu" ? "Europe/Paris" : "Pacific/Honolulu"
        let pending = XCTDarwinNotificationExpectation(
            notificationName: "dev.po4yka.veyrandi.tests.held-authorization." + storeID)
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", storeID, "-native.notifications.device-zone." + storeID, previousZone,
                "-native-test-hold-notification-authorization",
            ])
        XCTAssertEqual(XCTWaiter.wait(for: [pending], timeout: shellTimeout), .completed)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        XCTAssertTrue(app.shellElement("native.setup.account").waitForExistence(timeout: shellTimeout))
    }

    func testAcceptedOpeningSurvivesRelaunchAndOpensScopedDetail() async {
        let storeID = UUID().uuidString
        let app = launchShell(ShellLaunch.english + ["-native-test-store", storeID])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        let currency = app.buttons["EUR"].firstMatch
        guard await prepareNativeSetupControl(currency, before: "native.setup.continue", in: app) else { return }
        currency.tap()
        let next = app.buttons["native.setup.continue"]
        let nextReady = await waitForNativeAction(next, in: app)
        XCTAssertTrue(nextReady)
        guard nextReady else { return }
        next.tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        account.typeText("Synthetic reserve")
        let opening = app.textFields["native.setup.opening"]
        guard await prepareNativeSetupControl(opening, before: "native.setup.save", in: app) else { return }
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("1000.00")
        XCTAssertEqual(opening.value as? String, "1000.00")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account.")).firstMatch
        revealNativeOverview(row, in: app)
        XCTAssertTrue(row.exists)
        XCTAssertTrue(row.label.contains("Synthetic reserve"))
        XCTAssertTrue(row.label.contains("€1,000.00"))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.setup.currency").exists)
        revealNativeOverview(row, in: app)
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

@MainActor
final class NativeAdditionalAccountTests: XCTestCase {
    func testSecondAccountIsCreatedAndRetainedWithoutReplacingTheFirst() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(app, name: "Transfer source", opening: "100")
        let add = app.buttons["native.accounts.add"]
        revealNativeOverview(add, in: app)
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        guard add.exists else { return }
        add.tap()
        await createAccount(app, name: "Transfer destination", opening: "0")
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        revealNativeOverview(rows.firstMatch, in: app)
        XCTAssertEqual(rows.count, 2)
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        revealNativeOverview(rows.firstMatch, in: app)
        XCTAssertEqual(rows.count, 2)
        let labels = rows.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(labels.contains { $0.contains("Transfer source") && $0.contains("€100.00") })
        XCTAssertTrue(labels.contains { $0.contains("Transfer destination") && $0.contains("€0.00") })
    }

    private func createAccount(_ app: XCUIApplication, name: String, opening: String) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        let currency = app.buttons["EUR"].firstMatch
        guard await prepareNativeSetupControl(currency, before: "native.setup.continue", in: app) else { return }
        currency.tap()
        let next = app.buttons["native.setup.continue"]
        let nextReady = await waitForNativeAction(next, in: app)
        XCTAssertTrue(nextReady)
        guard nextReady else { return }
        next.tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText(name)
        let field = app.textFields["native.setup.opening"]
        guard await prepareNativeSetupControl(field, before: "native.setup.save", in: app) else { return }
        field.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        field.typeText(opening)
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
    }
}
