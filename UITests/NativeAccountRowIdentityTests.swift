import XCTest

@MainActor
final class NativeAccountRowIdentityTests: XCTestCase {
    func testHiddenSecondEURAccountOpensDistinctContextAndRevealsItsOriginalBalance() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await setup(app, name: "Salary500more", amount: "500")
        let addAccount = app.buttons["native.accounts.add"]
        revealNativeOverview(addAccount, in: app)
        XCTAssertTrue(addAccount.waitForExistence(timeout: shellTimeout)); guard addAccount.exists else { return }
        addAccount.tap()
        await setup(app, name: "Refund100less", amount: "100")
        let rows = accountRows(in: app)
        let originalSecond = rows.matching(NSPredicate(format: "label CONTAINS %@", "Refund100less")).firstMatch
        revealNativeOverview(originalSecond, in: app)
        XCTAssertTrue(originalSecond.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 2)
        let secondIdentity = originalSecond.identifier
        await setHidden(true, in: app)
        let first = rows.matching(NSPredicate(format: "label CONTAINS %@", "Account 1 · EUR")).firstMatch
        let second = rows.matching(NSPredicate(format: "label CONTAINS %@", "Account 2 · EUR")).firstMatch
        revealNativeOverview(first, in: app)
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        revealNativeOverview(second, in: app)
        XCTAssertTrue(second.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(second.identifier, secondIdentity)
        XCTAssertFalse(first.label.contains("Salary500more")); XCTAssertFalse(second.label.contains("Refund100less"))
        revealNativeOverview(second, in: app)
        XCTAssertTrue(second.isHittable); guard second.isHittable else { return }; second.tap()
        let title = app.navigationBars["Account 2 · EUR"]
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
        XCTAssertTrue(app.staticTexts["Refund100less"].exists)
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
    private func setup(_ app: XCUIApplication, name: String, amount: String) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let field = app.textFields["native.setup.account"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout)); field.tap(); field.typeText(name)
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText(amount)
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: shellTimeout)); revealRootTop(in: app)
        let dismissed = await waitForNativeAction(app.buttons["shell.toolbar.avatar"], in: app)
        XCTAssertTrue(dismissed)
    }
}
