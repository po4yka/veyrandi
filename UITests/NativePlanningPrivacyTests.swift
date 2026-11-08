import XCTest

@MainActor
final class NativePlanningPrivacyTests: XCTestCase {
    func testHiddenGoalNameIsNeutralInRowDetailAndFundingReviewAndReturnsWhenShown() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await setup(app)
        shellTabButton(.planning, in: app).tap()
        lifeReveal(app.buttons["native.goal.new"], in: app)
        app.buttons["native.goal.new"].tap()
        let original = "Goal EUR 900 spent"
        let name = app.textFields["native.goal.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText(original)
        app.shellElement("native.goal.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let amount = app.textFields["native.goal.amount"]
        amount.tap(); amount.typeText("300")
        let ready = await waitForNativeAction(app.buttons["native.goal.save"], in: app)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.goal.save"].tap()
        XCTAssertTrue(app.shellElement("native.goal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.done"].tap()
        await hide(true, in: app)
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(row.label, "Goal"); assertHidden(original, in: app); row.tap()
        XCTAssertTrue(app.shellElement("native.goal.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["Goal"].exists); assertHidden(original, in: app)
        app.buttons["native.goal.assign"].tap()
        XCTAssertTrue(app.staticTexts["Goal"].firstMatch.waitForExistence(timeout: shellTimeout))
        assertHidden(original, in: app); capture(app, name: "Hidden goal funding header")
        await discardReview(app, detail: "native.goal.detail")
        await hide(false, in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(row.label, original)
        shellTabButton(.overview, in: app).tap()
        assertCash500(in: app)
    }

    func testHiddenCashBudgetNameIsNeutralAcrossRetainedDetailAndAssignment() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await setup(app)
        shellTabButton(.planning, in: app).tap()
        app.buttons["native.budget.cash.new"].tap()
        let original = "Budget EUR 1200 left"
        let name = app.textFields["native.budget.cash.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText(original)
        app.shellElement("native.budget.cash.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.budget.cash.category").tap(); app.buttons["native.budget.cash.category.new"].tap()
        let category = app.textFields["native.budget.cash.categoryName"]
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout)); category.tap(); category.typeText("Groceries")
        let ready = await waitForNativeAction(app.buttons["native.budget.cash.save"], in: app)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.budget.cash.save"].tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.done"].tap()
        await hide(true, in: app)
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(row.label, "Budget"); assertHidden(original, in: app); row.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["Budget"].exists); assertHidden(original, in: app)
        let pool = app.shellElement("native.budget.cash.pool")
        lifeWaitLabel(pool, contains: "Amounts are hidden", "The unassigned pool must hide its amount.")
        XCTAssertFalse(pool.label.contains("€"), "The unassigned pool must not show money: \(pool.label).")
        let assign = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.assign."))
            .firstMatch
        for _ in 0..<5 where !assign.exists || !assign.isHittable { app.swipeUp() }
        XCTAssertTrue(assign.waitForExistence(timeout: shellTimeout)); assign.tap()
        XCTAssertTrue(app.staticTexts["Budget"].firstMatch.waitForExistence(timeout: shellTimeout))
        assertHidden(original, in: app); capture(app, name: "Hidden cash budget assignment header")
        await discardReview(app, detail: "native.budget.cash.detail")
        await hide(false, in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(row.label, original)
        shellTabButton(.overview, in: app).tap()
        assertCash500(in: app)
    }

    private func setup(_ app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        account.typeText("Private planning")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }; app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }
    private func hide(_ value: Bool, in app: XCUIApplication) async {
        shellTabButton(.overview, in: app).tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: value ? "1" : "0")
        XCTAssertEqual(control.value as? String, value ? "1" : "0")
        app.buttons["shell.sheet.close"].tap()
    }
    private func discardReview(_ app: XCUIApplication, detail: String) async {
        app.buttons["Cancel"].tap(); app.buttons["Discard changes"].tap()
        XCTAssertTrue(app.shellElement(detail).waitForExistence(timeout: shellTimeout))
    }
    private func assertHidden(_ original: String, in app: XCUIApplication) {
        XCTAssertFalse(
            app.debugDescription.contains(original),
            "Hidden visible and accessible labels must exclude the original owner name.")
    }
    private func assertCash500(in app: XCUIApplication) {
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("500.00"))
    }
    private func capture(_ app: XCUIApplication, name: String) {
        let image = XCTAttachment(screenshot: app.screenshot()); image.name = name; image.lifetime = .keepAlways
        add(image)
        let accessibility = XCTAttachment(string: app.debugDescription); accessibility.name = name + " accessibility"
        accessibility.lifetime = .keepAlways; add(accessibility)
    }
}
