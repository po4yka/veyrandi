import XCTest

/// Debt and investment reviews on the example book, which has a fixed day. Each reviewed command must save on that
/// day, not on the day of the device clock.
@MainActor
final class NativeExampleCapitalTests: XCTestCase {
    func testDebtRepaymentSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        openRow("native.debt.row.", in: app)
        await repay(in: app)
    }

    func testDebtWaiverSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        openRow("native.debt.row.", in: app)
        openDebtMenu("Waive amount", in: app)
        lifeType("10", into: app.textFields["native.debt.waiver.principal"], in: app)
        lifeType("Agreed", into: app.textFields["native.debt.waiver.reason"], in: app)
        await review("native.debt.waiver", save: "save", saved: "saved", in: app)
    }

    func testDebtSettlementReversalSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        openRow("native.debt.row.", in: app)
        guard await repay(in: app) else { return }
        let reverse = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.reverse."))
            .firstMatch
        lifeReveal(reverse, in: app)
        lifeTap(reverse, in: app)
        lifeType("Wrong account", into: app.textFields["native.debt.reversal.reason"], in: app)
        await review("native.debt.reversal", save: "save", saved: "saved", in: app)
    }

    func testDebtFeeSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        openRow("native.debt.row.", in: app)
        openDebtMenu("Add fee", in: app)
        lifeType("5", into: app.textFields["native.debt.fee.amount"], in: app)
        await review("native.debt.fee", save: "save", saved: "saved", in: app)
    }

    func testInvestmentBuySavesOnTheFixedDay() async {
        let app = launchLifeExample()
        openRow("native.investment.row.", in: app)
        await buy(in: app)
    }

    func testInvestmentTradeReversalSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        openRow("native.investment.row.", in: app)
        guard await buy(in: app) else { return }
        let reverse = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.trade.reverse.")
        ).firstMatch
        lifeReveal(reverse, in: app)
        lifeTap(reverse, in: app)
        lifeType("Entered twice", into: app.shellElement("native.investment.reversal.reason"), in: app)
        await review("native.investment.reversal", save: "confirm", saved: "saved", in: app)
    }

    func testInvestmentSplitSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        openRow("native.investment.row.", in: app)
        let open = app.buttons["native.investment.action.split"]
        lifeReveal(open, in: app)
        lifeTap(open, in: app)
        lifeType("2", into: app.textFields["native.investment.action.numerator"], in: app)
        lifeType("Broker notice", into: app.shellElement("native.investment.action.reason"), in: app)
        await review("native.investment.action", save: "save", saved: "saved", in: app)
    }

    /// A split is reversed with a reason; the action stays in history, marked Reversed, and the quantity returns.
    func testInvestmentSplitReversalKeepsTheActionInHistory() async {
        let app = launchLifeExample()
        openRow("native.investment.row.", in: app)
        let quantity = app.shellElement("native.investment.currentQuantity")
        lifeReveal(quantity, in: app)
        let before = quantity.label
        let open = app.buttons["native.investment.action.split"]
        lifeReveal(open, in: app)
        lifeTap(open, in: app)
        lifeType("2", into: app.textFields["native.investment.action.numerator"], in: app)
        lifeType("Broker notice", into: app.shellElement("native.investment.action.reason"), in: app)
        guard await review("native.investment.action", save: "save", saved: "saved", in: app) else { return }
        lifeTap(app.buttons["native.investment.action.done"], in: app, inSheet: true)
        let reverse = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.action.reverse.")
        ).firstMatch
        lifeReveal(reverse, in: app)
        XCTAssertTrue(reverse.waitForExistence(timeout: shellTimeout), "An effective action offers Reverse action.")
        let actionID = String(reverse.identifier.dropFirst("native.investment.action.reverse.".count))
        lifeTap(reverse, in: app)
        lifeType("Entered twice", into: app.shellElement("native.investment.reversal.reason"), in: app)
        lifeTap(app.buttons["native.investment.reversal.review"], in: app, inSheet: true)
        let after = app.shellElement("native.investment.reversal.review.quantityAfter")
        XCTAssertTrue(after.waitForExistence(timeout: shellTimeout), "The review states the quantity after.")
        lifeRetain("Reviewed split reversal", in: app)
        lifeTap(app.buttons["native.investment.reversal.confirm"], in: app, inSheet: true)
        XCTAssertTrue(app.shellElement("native.investment.reversal.saved").waitForExistence(timeout: shellTimeout))
        lifeTap(app.buttons["native.investment.reversal.done"], in: app, inSheet: true)
        let row = app.shellElement("native.investment.action." + actionID)
        lifeReveal(row, in: app)
        lifeWaitLabel(row, contains: "Reversed", "The history keeps the reversed action.")
        XCTAssertTrue(row.label.contains("Entered twice"), "The history keeps the reason: \(row.label)")
        XCTAssertFalse(
            app.buttons["native.investment.action.reverse." + actionID].exists, "A reversed action is final.")
        lifeReveal(quantity, in: app)
        lifeWaitLabel(quantity, contains: before, "The quantity returns to its value before the split.")
        lifeRetain("Corporate actions with a reversed split", in: app)
    }

    func testInvestmentOpeningCorrectionSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        openRow("native.investment.row.", in: app)
        let edit = app.buttons["native.investment.opening.edit"]
        lifeReveal(edit, in: app)
        lifeTap(edit, in: app)
        lifeType("0", into: app.textFields["native.investment.opening.quantity"], in: app)
        let done = app.buttons["native.investment.opening.inputDone"]
        if done.exists { done.tap() }
        await review("native.investment.opening", save: "save", saved: "saved", in: app)
    }

    private func openRow(_ prefix: String, in app: XCUIApplication) {
        selectShellRoot(.capital, in: app)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
    }

    private func openDebtMenu(_ title: String, in app: XCUIApplication) {
        lifeTap(app.buttons["native.debt.more"], in: app)
        lifeTap(app.buttons[title].firstMatch, in: app)
    }

    /// Pays 10 of the personal loan from Everyday and closes the sheet.
    @discardableResult private func repay(in app: XCUIApplication) async -> Bool {
        let open = app.buttons["native.debt.repay"]
        lifeReveal(open, in: app)
        lifeTap(open, in: app)
        lifeChoose(
            app.shellElement("native.debt.payment.account"),
            option: NSPredicate(format: "label BEGINSWITH %@", "Everyday"), in: app)
        lifeType("10", into: app.textFields["native.debt.payment.principal"], in: app)
        guard await review("native.debt.payment", save: "save", saved: "saved", in: app) else { return false }
        lifeTap(app.buttons["native.debt.payment.done"], in: app, inSheet: true)
        return true
    }

    /// Buys 1 unit for €1,000 with a €2 fee from Savings and closes the sheet.
    @discardableResult private func buy(in app: XCUIApplication) async -> Bool {
        let open = app.buttons["native.investment.trade.buy"]
        lifeReveal(open, in: app)
        lifeTap(open, in: app)
        lifeChoose(
            app.shellElement("native.investment.trade.account"),
            option: NSPredicate(format: "label BEGINSWITH %@", "Savings"), in: app)
        for (text, field) in [("1", "quantity"), ("1000", "gross"), ("2", "fee")] {
            lifeType(text, into: app.textFields["native.investment.trade." + field], in: app)
            let done = app.buttons["native.investment.trade.inputDone"]
            let ready = await waitForNativeAction(done, in: app)
            XCTAssertTrue(ready)
            if ready { done.tap() }
        }
        guard await review("native.investment.trade", save: "save", saved: "saved", in: app) else { return false }
        let done = app.buttons["native.investment.trade.done"]
        for _ in 0..<8 where !done.exists || !done.isHittable { app.swipeUp() }
        lifeTap(done, in: app, inSheet: true)
        return true
    }

    /// Taps Review, then the save action of the review. The two steps fail apart: the first one prepares the command
    /// with its clock, and the second one commits it.
    @discardableResult private func review(
        _ form: String, save: String, saved: String, in app: XCUIApplication
    ) async -> Bool {
        let review = app.buttons[form + ".review"]
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady, "\(form): Review must be ready.")
        guard reviewReady else { return false }
        review.tap()
        let confirm = app.buttons[form + "." + save]
        XCTAssertTrue(
            confirm.waitForExistence(timeout: shellTimeout), "\(form): The review must prepare on the fixed day.")
        guard confirm.exists else { return false }
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady, "\(form): Save must be ready.")
        guard confirmReady else { return false }
        confirm.tap()
        let accepted = app.shellElement(form + "." + saved).waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(accepted, "\(form): The review must save on the fixed day.")
        return accepted
    }
}
