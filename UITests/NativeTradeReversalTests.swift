import XCTest

@MainActor
final class NativeTradeReversalTests: XCTestCase {
    func testRecordedBuyReversesWithReasonAndStaysInTradeHistory() async {
        let book = NativeTestBook.investmentCash.holding(
            .init(
                name: "Reversal holding", unit: "shares", currency: "EUR", quantity: "10", ownership: "50",
                cost: "100", account: nil, daysAgo: 1))
        let app = launchPreparedShell(book, ShellLaunch.english)
        guard openHolding(in: app) else { return }
        XCTAssertFalse(
            app.shellElement("native.investment.trade.history").waitForExistence(timeout: 2),
            "A new holding has no trade history.")

        await recordBuy(in: app)
        let row = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.trade.row.")
        ).firstMatch
        lifeReveal(app.buttons["Reverse trade"], in: app)
        lifeRetain("Holding after the buy", in: app)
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
        for _ in 0..<8 { guard !done.exists || !done.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout)); done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
        assertValue("native.investment.currentQuantity", includes: "15", in: app)
    }

    private func openHolding(in app: XCUIApplication) -> Bool {
        shellTabButton(.capital, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        return app.buttons["native.investment.trade.buy"].waitForExistence(timeout: shellTimeout)
    }

    private func enter(_ text: String, field: String, done: String, in app: XCUIApplication) async {
        let target = app.textFields[field]
        reach(target, in: app); target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); target.typeText(text)
        let button = app.buttons[done]
        let ready = await waitForNativeAction(button, in: app)
        XCTAssertTrue(ready); if ready { button.tap() }
    }

    private func reach(_ target: XCUIElement, in app: XCUIApplication) {
        if !target.exists { for _ in 0..<6 { guard !target.exists else { break }; app.swipeDown() } }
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
