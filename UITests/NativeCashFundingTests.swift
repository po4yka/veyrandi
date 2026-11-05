import XCTest

@MainActor
final class NativeCashFundingTests: XCTestCase {
    func testRefillRuleProposalAndMoveStayAcceptedAfterRelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        guard await createAccount(in: app), await createRuledEnvelope(in: app) else { return }

        let fund = app.buttons["native.budget.cash.fund"]
        guard await tapWhenReady(fund, in: app) else { return }
        let line = app.switches.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.proposal.line.")
        ).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: shellTimeout)); guard line.exists else { return }
        line.coordinate(withNormalizedOffset: .init(dx: 0.92, dy: 0.5)).tap()
        keepRender("Proposal preview", app: app)
        guard await tapWhenReady(app.buttons["native.budget.cash.proposal.confirm"], in: app) else { return }
        XCTAssertTrue(app.shellElement("native.budget.cash.proposal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.proposal.done"].tap()

        // The same slot asks for nothing more, so a second review has nothing to pay.
        XCTAssertTrue(app.shellElement("native.budget.cash.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(fund.waitForExistence(timeout: 2))

        let move = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.move.")
        ).firstMatch
        if !move.exists || !move.isHittable { app.swipeUp() }
        guard await tapWhenReady(move, in: app) else { return }
        let amount = app.textFields["native.budget.cash.move.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap(); amount.typeText("40")
        app.buttons["native.budget.cash.move.inputDone"].tap()
        let confirm = app.buttons["native.budget.cash.move.confirm"]
        let destination = app.shellElement("native.budget.cash.move.destination")
        reveal(destination, above: confirm, in: app)
        destination.tap()
        app.buttons["Food envelope"].firstMatch.tap()
        let period = app.shellElement("native.budget.cash.move.period")
        reveal(period, above: confirm, in: app)
        period.tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", " – ")).firstMatch.tap()
        keepRender("Move before and after", app: app)
        guard await tapWhenReady(confirm, in: app) else { return }
        XCTAssertTrue(app.shellElement("native.budget.cash.move.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.move.done"].tap()

        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let first = app.shellElement("native.budget.cash.period.assigned.0")
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(first.label.contains("60.00"), first.label)
        let pool = app.shellElement("native.budget.cash.pool")
        XCTAssertTrue(pool.label.contains("400.00"), pool.label)
    }

    private func tapWhenReady(_ element: XCUIElement, in app: XCUIApplication) async -> Bool {
        let ready = await waitForNativeAction(element, in: app)
        XCTAssertTrue(ready); guard ready else { return false }
        element.tap()
        return true
    }

    /// The fixed bottom action covers the end of a form, and a tap on a covered row reaches the action.
    private func reveal(_ element: XCUIElement, above bar: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !element.exists || element.frame.maxY > bar.frame.minY { app.swipeUp() }
    }

    private func keepRender(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func createAccount(in app: XCUIApplication) async -> Bool {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Cash backing")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return false }
        app.textFields["native.setup.opening"].typeText("500")
        let ready = await waitForNativeAction(
            app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return false }
        app.buttons["native.setup.save"].tap()
        return app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout)
    }

    private func createRuledEnvelope(in app: XCUIApplication) async -> Bool {
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.budget.cash.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return false }
        create.tap()
        let name = app.textFields["native.budget.cash.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Food envelope")
        app.shellElement("native.budget.cash.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.budget.cash.category").tap(); app.buttons["native.budget.cash.category.new"].tap()
        let category = app.textFields["native.budget.cash.categoryName"]
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout)); category.tap(); category.typeText("Groceries")
        let done = app.buttons["native.budget.cash.inputDone"]
        if done.exists { done.tap() }
        let save = app.buttons["native.budget.cash.save"]
        let rule = app.shellElement("native.budget.cash.rule")
        reveal(rule, above: save, in: app)
        XCTAssertTrue(rule.waitForExistence(timeout: shellTimeout)); rule.tap()
        app.buttons["Refill target"].firstMatch.tap()
        let target = app.textFields["native.budget.cash.rule.target"]
        XCTAssertTrue(target.waitForExistence(timeout: shellTimeout))
        reveal(target, above: save, in: app)
        target.tap(); target.typeText("100")
        if done.exists { done.tap() }
        keepRender("Refill rule", app: app)
        guard await tapWhenReady(save, in: app) else { return false }
        XCTAssertTrue(app.shellElement("native.budget.cash.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        return app.shellElement("native.budget.cash.detail").waitForExistence(timeout: shellTimeout)
    }
}
