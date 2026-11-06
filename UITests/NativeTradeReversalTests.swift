import XCTest

/// A buy is reversed with a reason through the reviewed command, and Trade history keeps the trade, marked
/// Reversed, with the reason. The example store cannot record trades, because a reviewed trade must be dated on
/// the current day and the example day is in the past. So the test creates a cash account, a holding, and a buy
/// in a new local store.
@MainActor
final class NativeTradeReversalTests: XCTestCase {
    func testRecordedBuyReversesWithReasonAndStaysInTradeHistory() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createCash(in: app)
        guard await createHolding(in: app) else { return }
        XCTAssertFalse(
            app.shellElement("native.investment.trade.history").waitForExistence(timeout: 2),
            "A new holding has no trade history.")

        await recordBuy(in: app)
        let row = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.trade.row.")
        ).firstMatch
        lifeReveal(app.buttons["Reverse trade"], in: app)
        lifeRetain("Holding after the buy", in: app)
        // The combined row is not a hit target; the Reverse trade button under it is.
        reach(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.trade.reverse."))
                .firstMatch, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "Trade history must list the buy.")
        XCTAssertTrue(app.shellElement("native.investment.trade.history").exists)
        XCTAssertTrue(row.label.contains("Purchase"), row.label)
        XCTAssertFalse(row.label.contains("Reversed"), row.label)
        let tradeID = String(row.identifier.dropFirst("native.investment.trade.row.".count))
        lifeRetain("Trade history with one buy", in: app)

        let reverse = app.buttons["native.investment.trade.reverse." + tradeID]
        reach(reverse, in: app)
        XCTAssertGreaterThanOrEqual(reverse.frame.height, 44)
        reverse.tap()
        let review = app.buttons["native.investment.reversal.review"]
        XCTAssertTrue(review.waitForExistence(timeout: shellTimeout))
        review.tap()
        XCTAssertTrue(
            app.shellElement("native.investment.reversal.reasonMissing").waitForExistence(timeout: shellTimeout),
            "Review without a reason asks for one.")
        lifeType("Entered twice", into: app.shellElement("native.investment.reversal.reason"), in: app)
        lifeTap(review, in: app, inSheet: true)
        let confirm = app.buttons["native.investment.reversal.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout), "Review retains the reversal for confirmation.")
        lifeRetain("Reviewed trade reversal", in: app)
        lifeTap(confirm, in: app, inSheet: true)
        XCTAssertTrue(
            app.shellElement("native.investment.reversal.saved").waitForExistence(timeout: shellTimeout),
            "The reversal must save.")
        lifeTap(app.buttons["native.investment.reversal.done"], in: app, inSheet: true)

        let reversed = app.shellElement("native.investment.trade.row." + tradeID)
        XCTAssertTrue(reversed.waitForExistence(timeout: shellTimeout), "Trade history keeps the reversed trade.")
        lifeWaitLabel(reversed, contains: "Reversed", "Trade history marks the trade as reversed.")
        XCTAssertTrue(reversed.label.contains("Entered twice"), "The history keeps the reason: \(reversed.label)")
        XCTAssertFalse(
            app.buttons["native.investment.trade.reverse." + tradeID].exists, "A reversed trade stays final.")
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        lifeRetain("Trade history with a reversed buy", in: app)
    }

    /// Records a buy of 5 shares for €60 with a €2 fee from Investment cash.
    private func recordBuy(in app: XCUIApplication) async {
        let open = app.buttons["native.investment.trade.buy"]
        reach(open, in: app); open.tap()
        let account = app.shellElement("native.investment.trade.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        app.buttons["Investment cash · EUR"].firstMatch.tap()
        for (text, id) in [
            ("5", "native.investment.trade.quantity"), ("60", "native.investment.trade.gross"),
            ("2", "native.investment.trade.fee"),
        ] {
            await enter(text, field: id, done: "native.investment.trade.inputDone", in: app)
        }
        let review = app.buttons["native.investment.trade.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        review.tap()
        let save = app.buttons["native.investment.trade.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout)); save.tap()
        XCTAssertTrue(app.shellElement("native.investment.trade.saved").waitForExistence(timeout: shellTimeout))
        let done = app.buttons["native.investment.trade.done"]
        for _ in 0..<8 where !done.exists || !done.isHittable { app.swipeUp() }
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout)); done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
        assertValue("native.investment.currentQuantity", includes: "15", in: app)
    }

    /// Creates a holding of 10 shares with a known €100 cost, dated yesterday, and opens it.
    private func createHolding(in app: XCUIApplication) async -> Bool {
        shellTabButton(.capital, in: app).tap()
        let create = app.buttons["native.investment.new"]
        lifeReveal(create, in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); create.tap()
        let done = "native.investment.inputDone"
        await enter("Reversal holding", field: "native.investment.name", done: done, in: app)
        await enter("shares", field: "native.investment.unitName", done: done, in: app)
        let currency = app.shellElement("native.investment.currency")
        reach(currency, in: app); currency.tap(); app.buttons["EUR"].firstMatch.tap()
        await enter("10", field: "native.investment.quantity", done: done, in: app)
        await enter("50", field: "native.investment.ownership", done: done, in: app)
        let known = app.switches["native.investment.knownCost"]
        reach(known, in: app); setShellSwitch(known, to: "1")
        await enter("100", field: "native.investment.cost", done: done, in: app)
        guard choosePriorDay(in: app) else { return false }
        app.buttons["native.investment.save"].tap()
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        return app.buttons["native.investment.trade.buy"].waitForExistence(timeout: shellTimeout)
    }

    private func choosePriorDay(in app: XCUIApplication) -> Bool {
        let date = app.shellElement("native.investment.date")
        reach(date, in: app); date.tap()
        guard let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()) else {
            XCTFail("The prior financial day could not be computed"); return false
        }
        if Calendar.current.component(.day, from: Date()) == 1 {
            let previous = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "previous month"))
                .firstMatch
            XCTAssertTrue(previous.waitForExistence(timeout: shellTimeout)); previous.tap()
        }
        let day = String(Calendar.current.component(.day, from: yesterday))
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMMM d"
        let choice = app.buttons.matching(
            NSPredicate(format: "label == %@ OR label CONTAINS %@", day, formatter.string(from: yesterday))
        ).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: shellTimeout)); guard choice.exists else { return false }
        choice.tap(); app.staticTexts["New investment holding"].firstMatch.tap()
        return true
    }

    private func createCash(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        let opening = app.textFields["native.setup.opening"]; account.typeText("Investment cash"); opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }; opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    private func enter(_ text: String, field: String, done: String, in app: XCUIApplication) async {
        let target = app.textFields[field]
        reach(target, in: app); target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); target.typeText(text)
        let button = app.buttons[done]
        let ready = await waitForNativeAction(button, in: app)
        XCTAssertTrue(ready); if ready { button.tap() }
    }

    /// Drags the visible list until the target sits inside the viewport, clear of the bars.
    private func reach(_ target: XCUIElement, in app: XCUIApplication) {
        if !target.exists { for _ in 0..<6 where !target.exists { app.swipeDown() } }
        let viewport = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 110)
        for _ in 0..<12 {
            if target.exists && target.isHittable && viewport.contains(target.frame) { break }
            let moveDown = target.exists && target.frame.minY < viewport.minY
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let end = start.withOffset(CGVector(dx: 0, dy: moveDown ? 150 : -150))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(target.exists, "\(target) must exist.")
        XCTAssertTrue(target.isHittable, "\(target) must be hittable.")
    }

    private func assertValue(_ identifier: String, includes text: String, in app: XCUIApplication) {
        let element = app.shellElement(identifier)
        reach(element, in: app)
        lifeWaitLabel(element, contains: text, "\(identifier) must include \(text).")
    }
}
