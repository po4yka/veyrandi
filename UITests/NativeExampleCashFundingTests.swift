import XCTest

/// Cash proposal, move and release on the example book, which has a fixed day. Each reviewed command must save on
/// that day, not on the day of the device clock.
@MainActor
final class NativeExampleCashFundingTests: XCTestCase {
    func testProposalSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        guard await createEnvelope(refillTarget: "100", in: app) else { return }
        let fund = app.buttons["native.budget.cash.fund"]
        lifeReveal(fund, in: app)
        lifeTap(fund, in: app)
        let line = app.switches.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.proposal.line.")
        ).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: shellTimeout))
        guard line.exists else { return }
        line.coordinate(withNormalizedOffset: .init(dx: 0.92, dy: 0.5)).tap()
        await confirm("native.budget.cash.proposal.confirm", saved: "native.budget.cash.proposal.saved", in: app)
    }

    func testMoveSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        guard await createEnvelope(refillTarget: nil, in: app), await assignCash(in: app) else { return }
        let move = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.move.")
        ).firstMatch
        lifeReveal(move, in: app)
        lifeTap(move, in: app)
        lifeType("5", into: app.textFields["native.budget.cash.move.amount"], in: app)
        app.buttons["native.budget.cash.move.inputDone"].tap()
        let destination = app.shellElement("native.budget.cash.move.destination")
        lifeReveal(destination, in: app, inSheet: true)
        destination.tap()
        app.buttons["Food envelope"].firstMatch.tap()
        let period = app.shellElement("native.budget.cash.move.period")
        lifeReveal(period, in: app, inSheet: true)
        period.tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", " – ")).firstMatch.tap()
        await confirm("native.budget.cash.move.confirm", saved: "native.budget.cash.move.saved", in: app)
    }

    func testReleaseSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        guard await createEnvelope(refillTarget: nil, in: app), await assignCash(in: app) else { return }
        let release = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.release.")
        ).firstMatch
        lifeReveal(release, in: app)
        lifeTap(release, in: app)
        lifeType("5", into: app.textFields["native.budget.cash.use.amount"], in: app)
        app.buttons["native.budget.cash.use.inputDone"].tap()
        await confirm("native.budget.cash.use.confirm", saved: "native.budget.cash.use.saved", in: app)
    }

    private func createEnvelope(refillTarget: String?, in app: XCUIApplication) async -> Bool {
        selectShellRoot(.planning, in: app)
        let new = app.buttons["native.budget.cash.new"]
        lifeReveal(new, in: app)
        lifeTap(new, in: app)
        lifeType("Food envelope", into: app.textFields["native.budget.cash.name"], in: app)
        app.shellElement("native.budget.cash.currency").tap()
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.budget.cash.category").tap()
        app.buttons["native.budget.cash.category.new"].tap()
        lifeType("Groceries", into: app.textFields["native.budget.cash.categoryName"], in: app)
        let done = app.buttons["native.budget.cash.inputDone"]
        if done.exists { done.tap() }
        if let refillTarget {
            let rule = app.shellElement("native.budget.cash.rule")
            let bar = app.buttons["native.budget.cash.save"]
            lifeReveal(rule, in: app, inSheet: true)
            for _ in 0..<4 where rule.frame.maxY > bar.frame.minY { app.swipeUp() }
            lifeChoose(rule, option: NSPredicate(format: "label == %@", "Refill target"), in: app)
            lifeType(refillTarget, into: app.textFields["native.budget.cash.rule.target"], in: app)
            if done.exists { done.tap() }
        }
        let save = app.buttons["native.budget.cash.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return false }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
        return app.shellElement("native.budget.cash.detail").waitForExistence(timeout: shellTimeout)
    }

    private func assignCash(in app: XCUIApplication) async -> Bool {
        let assign = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.assign."))
            .firstMatch
        lifeReveal(assign, in: app)
        lifeTap(assign, in: app)
        app.shellElement("native.budget.cash.assignment.source").tap()
        app.buttons["Unassigned pool"].firstMatch.tap()
        lifeType("20", into: app.textFields["native.budget.cash.assignment.amount"], in: app)
        let confirm = app.buttons["native.budget.cash.assignment.confirm"]
        let ready = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(ready)
        guard ready else { return false }
        confirm.tap()
        let saved = app.shellElement("native.budget.cash.assignment.saved").waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(saved, "The assignment must save on the fixed day.")
        guard saved else { return false }
        app.buttons["native.budget.cash.assignment.done"].tap()
        return true
    }

    private func confirm(_ button: String, saved: String, in app: XCUIApplication) async {
        let confirm = app.buttons[button]
        let ready = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        confirm.tap()
        XCTAssertTrue(
            app.shellElement(saved).waitForExistence(timeout: shellTimeout), "The review must save on the fixed day.")
    }
}
