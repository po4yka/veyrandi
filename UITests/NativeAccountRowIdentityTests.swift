import XCTest

@MainActor
final class NativeAccountRowIdentityTests: XCTestCase {
    func testHiddenSecondEURAccountOpensDistinctContextAndRevealsItsOriginalBalance() async {
        let store = UUID().uuidString, args = ShellLaunch.english + ["-native-test-store", store]
        let book = NativeTestBook(currency: "EUR").account("Salary500more", opening: "500")
            .account("Refund100less", opening: "100")
        let app = launchPreparedShell(book, store: store, ShellLaunch.english)
        let rows = accountRows(in: app)
        let originalSecond = rows.matching(NSPredicate(format: "label CONTAINS %@", "Refund100less")).firstMatch
        revealNativeOverview(originalSecond, in: app)
        XCTAssertTrue(originalSecond.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 2)
        let secondIdentity = originalSecond.identifier
        await setHidden(true, in: app)
        let first = rows.matching(NSPredicate(format: "label CONTAINS %@", "Salary•••more · EUR")).firstMatch
        let second = rows.matching(NSPredicate(format: "label CONTAINS %@", "Refund•••less · EUR")).firstMatch
        revealNativeOverview(first, in: app)
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        revealNativeOverview(second, in: app)
        XCTAssertTrue(second.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(second.identifier, secondIdentity)
        XCTAssertFalse(first.label.contains("Salary500more")); XCTAssertFalse(second.label.contains("Refund100less"))
        revealNativeOverview(second, in: app)
        XCTAssertTrue(second.isHittable); guard second.isHittable else { return }; second.tap()
        let title = app.navigationBars["Refund•••less · EUR"]
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.account.detail").exists)
        XCTAssertFalse(app.staticTexts["Refund100less"].exists)
        let hiddenDetail = XCTAttachment(screenshot: app.screenshot())
        hiddenDetail.name = "Exact hidden Account2EUR context"; hiddenDetail.lifetime = .keepAlways; add(hiddenDetail)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        await setHidden(false, in: app)
        let shown = app.buttons[secondIdentity]
        revealNativeOverview(shown, in: app)
        XCTAssertTrue(shown.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(shown.label.contains("Refund100less")); XCTAssertTrue(shown.label.contains("100.00"))
        shown.tap()
        XCTAssertTrue(app.navigationBars["Account"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Refund100less")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["€100.00"].firstMatch.exists)
        app.terminate(); app.launchArguments = args; app.launch()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        let restored = accountRows(in: app)
        revealNativeOverview(restored.firstMatch, in: app)
        XCTAssertTrue(restored.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons[secondIdentity].waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(restored.count, 2)
        let salary = restored.matching(NSPredicate(format: "label CONTAINS %@", "Salary500more")).firstMatch
        XCTAssertTrue(salary.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(salary.label.contains("500.00"))
        XCTAssertTrue(app.buttons[secondIdentity].label.contains("100.00"))
    }

    private func setHidden(_ value: Bool, in app: XCUIApplication) async {
        let avatar = revealRootTop(in: app)
        let ready = await waitForNativeAction(avatar, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout)); setShellSwitch(control, to: value ? "1" : "0")
        XCTAssertEqual(control.value as? String, value ? "1" : "0")
        app.buttons["shell.sheet.close"].tap()
        let returned = await waitForNativeAction(avatar, in: app)
        XCTAssertTrue(returned)
    }
    private func accountRows(in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
    }
}
