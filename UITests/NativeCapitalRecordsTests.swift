import XCTest

/// Capital states net worth in its lead. A noncash asset and a stock split reach the ledger through review and survive
/// a relaunch, and a holding shows the split in its history.
@MainActor
final class NativeCapitalRecordsTests: XCTestCase {
    func testLeadNoncashValuationSplitAndPortfolioSurviveRelaunch() async {
        let store = ["-native-test-store", UUID().uuidString]
        let app = launchShell(ShellLaunch.english + store)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        let worth = app.shellElement("native.capital.netWorth")
        XCTAssertTrue(worth.waitForExistence(timeout: shellTimeout), "Capital leads with net worth.")
        XCTAssertTrue(worth.label.contains("500"), worth.label)
        lifeRetain("Capital lead with cash", in: app)

        await addCar(in: app)
        lifeReveal(worth, in: app)
        lifeWaitLabel(worth, contains: "1,500", "A noncash asset adds to net worth.")
        lifeRetain("Capital lead with a noncash asset", in: app)

        guard await createHolding(in: app) else { return }
        await splitHolding(in: app)
        let history = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.action.")
        ).matching(NSPredicate(format: "label CONTAINS %@", "Broker notice")).firstMatch
        lifeReveal(history, in: app)
        XCTAssertTrue(history.waitForExistence(timeout: shellTimeout), "The holding lists the split.")
        XCTAssertTrue(history.label.contains("Broker notice"), history.label)
        lifeRetain("Holding after the split", in: app)

        app.terminate()
        let again = launchShell(ShellLaunch.english + store)
        shellTabButton(.capital, in: again).tap()
        let row = again.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.noncash.row."))
            .firstMatch
        lifeReveal(row, in: again)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "The asset stays after a relaunch.")
        let holding = again.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(holding, in: again)
        holding.tap()
        let quantity = again.shellElement("native.investment.currentQuantity")
        XCTAssertTrue(quantity.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(quantity.label.contains("20"), "The split stays after a relaunch: \(quantity.label)")
        again.navigationBars.buttons.firstMatch.tap()
        let portfolio = again.buttons["native.portfolio.open"]
        lifeReveal(portfolio, in: again)
        portfolio.tap()
        XCTAssertTrue(
            again.shellElement("native.portfolio.state.prices").waitForExistence(timeout: shellTimeout),
            "Without a price the review names the next step and states no estimate.")
        lifeRetain("Portfolio review without a price", in: again)
    }

    /// A holding names its linked account and can leave net worth; both choices survive a relaunch.
    func testHoldingLinkedAccountAndNetWorthChoiceSurviveRelaunch() async {
        let store = ["-native-test-store", UUID().uuidString]
        let app = launchShell(ShellLaunch.english + store)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        guard await createHolding(in: app, linked: true) else { return }
        let linked = app.shellElement("native.investment.linkedAccount")
        lifeReveal(linked, in: app)
        lifeWaitLabel(linked, contains: "Investment cash", "The holding names its linked account.")
        let included = app.switches["native.investment.included"]
        lifeReveal(included, in: app)
        XCTAssertEqual(included.value as? String, "1", "A new holding counts in net worth.")
        setShellSwitch(included, to: "0")
        lifeWaitValue(included, equals: "0")
        XCTAssertFalse(app.shellElement("native.investment.included.failure").exists)
        lifeRetain("Holding left out of net worth", in: app)

        app.terminate()
        let again = launchShell(ShellLaunch.english + store)
        shellTabButton(.capital, in: again).tap()
        let row = again.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(row, in: again); row.tap()
        let kept = again.switches["native.investment.included"]
        lifeReveal(kept, in: again)
        XCTAssertEqual(kept.value as? String, "0", "The choice survives a relaunch.")
        let account = again.shellElement("native.investment.linkedAccount")
        lifeReveal(account, in: again)
        XCTAssertTrue(account.label.contains("Investment cash"), account.label)
    }

    /// The valuation basis names its day and currency, the position without a value and each rate in use.
    func testValuationBasisNamesTheMissingRateAndThenTheRateInUse() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        await addCar(currency: "USD", in: app)
        openBasis(in: app)
        let scope = app.shellElement("native.capital.basis.scope")
        XCTAssertTrue(scope.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(scope.label.contains("EUR"))
        let car = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.capital.basis.position.noncash")
        ).firstMatch
        XCTAssertTrue(car.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(car.label.contains("Car"), car.label)
        XCTAssertTrue(app.staticTexts["Without a value"].exists)
        XCTAssertTrue(app.shellElement("native.capital.basis.noRates").exists)
        lifeRetain("Valuation basis without a rate", in: app)

        app.buttons["Done"].firstMatch.tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("currency", in: app)
        let addRate = app.buttons["native.settings.addManualRate"]
        for _ in 0..<4 where !(addRate.exists && addRate.isHittable) { app.swipeUp() }
        addRate.tap()
        XCTAssertTrue(app.shellElement("native.settings.manualRate.source").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.settings.manualRate.source").tap()
        app.buttons["native.settings.manualRate.source.USD"].tap()
        app.shellElement("native.settings.manualRate.destination").tap()
        app.buttons["native.settings.manualRate.destination.EUR"].tap()
        let rate = app.textFields["native.settings.manualRate.value"]
        rate.tap(); rate.typeText("0.9")
        let save = app.buttons["native.settings.manualRate.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(rate.waitForNonExistence(timeout: shellTimeout))
        app.shellElement("shell.sheet.close").tap()
        openBasis(in: app)
        let rates = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.capital.basis.rate."))
        XCTAssertTrue(rates.firstMatch.waitForExistence(timeout: shellTimeout), "The rate in use is listed.")
        XCTAssertTrue(rates.firstMatch.label.contains("1 USD = 0.9 EUR"), rates.firstMatch.label)
        XCTAssertTrue(app.staticTexts["Converted values"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.staticTexts["Without a value"].exists)
        lifeRetain("Valuation basis with the rate in use", in: app)
    }

    private func openBasis(in app: XCUIApplication) {
        let basis = app.buttons["native.capital.basis"]
        lifeReveal(basis, in: app)
        XCTAssertTrue(
            basis.waitForExistence(timeout: shellTimeout), "An estimated or incomplete net worth names its basis.")
        // The lead scrolls under the toolbar glass; a tap there reaches the toolbar.
        for _ in 0..<4 where basis.frame.minY < 200 { app.swipeDown() }
        let scope = app.shellElement("native.capital.basis.scope")
        // The 44 pt plain button reports its 13 pt image; a second tap covers a tap lost to a scroll.
        for _ in 0..<2 where !scope.exists {
            basis.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            _ = scope.waitForExistence(timeout: shellTimeout)
        }
        XCTAssertTrue(scope.exists, "The basis page opens.")
    }

    private func lifeWaitValue(_ element: XCUIElement, equals value: String) {
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [match], timeout: shellTimeout), .completed, "\(element) must be \(value).")
    }

    /// A correction keeps the original valuation in history, marks it replaced, and net worth reads the new value.
    func testValuationCorrectionKeepsTheOriginalAndSurvivesRelaunch() async {
        let store = ["-native-test-store", UUID().uuidString]
        let app = launchShell(ShellLaunch.english + store)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        await addCar(in: app)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.noncash.row."))
            .firstMatch
        lifeReveal(row, in: app); row.tap()
        let correct = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.noncash.correct."))
            .firstMatch
        lifeReveal(correct, in: app)
        XCTAssertTrue(correct.waitForExistence(timeout: shellTimeout), "The current valuation offers a correction.")
        let originalID = String(correct.identifier.dropFirst("native.noncash.correct.".count))
        lifeTap(correct, in: app)
        XCTAssertTrue(app.navigationBars["Correct valuation"].waitForExistence(timeout: shellTimeout))
        lifeType("900", into: app.textFields["native.noncash.value.input"], in: app, inSheet: true)
        lifeTap(app.buttons["native.noncash.review"], in: app, inSheet: true)
        let original = app.shellElement("native.noncash.review.original")
        XCTAssertTrue(original.waitForExistence(timeout: shellTimeout), "The review states the original value.")
        lifeWaitLabel(original, contains: "1,000.00", "The original value stays visible.")
        lifeWaitLabel(app.shellElement("native.noncash.review.value"), contains: "900.00", "The corrected value.")
        lifeRetain("Reviewed valuation correction", in: app)
        lifeTap(app.buttons["native.noncash.save"], in: app, inSheet: true)
        XCTAssertTrue(app.shellElement("native.noncash.saved").waitForExistence(timeout: shellTimeout))
        lifeTap(app.buttons["native.noncash.done"], in: app, inSheet: true)
        assertCorrected(originalID, in: app)

        app.terminate()
        let again = launchShell(ShellLaunch.english + store)
        shellTabButton(.capital, in: again).tap()
        let worth = again.shellElement("native.capital.netWorth")
        lifeReveal(worth, in: again)
        lifeWaitLabel(worth, contains: "1,400", "Net worth reads 500 of cash and the corrected 900.")
        lifeReveal(row, in: again); row.tap()
        assertCorrected(originalID, in: again)
        lifeRetain("Valuation history after a correction", in: again)
    }

    /// An archived position stops counting in net worth from its archive date and keeps its valuation history.
    func testArchivedPositionLeavesNetWorthAndKeepsItsHistoryAfterRelaunch() async {
        let store = ["-native-test-store", UUID().uuidString]
        let app = launchShell(ShellLaunch.english + store)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        await addCar(in: app)
        let worth = app.shellElement("native.capital.netWorth")
        lifeReveal(worth, in: app)
        lifeWaitLabel(worth, contains: "1,500", "Net worth counts 500 of cash and the car at 1,000.")
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.noncash.row."))
            .firstMatch
        lifeReveal(row, in: app); row.tap()
        let archive = app.buttons["native.noncash.archive"]
        lifeReveal(archive, in: app); lifeTap(archive, in: app)
        let confirm = app.buttons["native.noncash.archive.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout), "The archive asks for confirmation.")
        lifeRetain("Archive confirmation", in: app)
        confirm.tap()
        assertArchived(in: app)
        app.navigationBars.buttons.firstMatch.tap()
        lifeReveal(worth, in: app)
        lifeWaitLabelDrops(worth, "1,500", "Net worth reads only the cash after the archive.")
        lifeWaitLabel(worth, contains: "500", "Net worth reads the 500 of cash.")

        app.terminate()
        let again = launchShell(ShellLaunch.english + store)
        shellTabButton(.capital, in: again).tap()
        lifeReveal(worth, in: again)
        lifeWaitLabel(worth, contains: "500", "The archive survives relaunch.")
        lifeWaitLabelDrops(worth, "1,500", "Net worth no longer counts the archived car.")
        lifeReveal(row, in: again)
        lifeWaitLabel(row, contains: "Archived", "The Capital row marks the position archived.")
        row.tap()
        assertArchived(in: again)
        lifeRetain("Archived position history", in: again)
    }

    private func lifeWaitLabelDrops(_ element: XCUIElement, _ text: String, _ message: String) {
        let gone = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "NOT (label CONTAINS %@)", text), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: shellTimeout), .completed, message)
    }

    private func assertArchived(in app: XCUIApplication) {
        XCTAssertTrue(app.shellElement("native.noncash.archived").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.noncash.addValuation"].exists, "An archived position takes no new value.")
        let history = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.noncash.valuation.")).firstMatch
        lifeReveal(history, in: app)
        XCTAssertTrue(history.exists, "The valuation history stays.")
    }

    private func assertCorrected(_ originalID: String, in app: XCUIApplication) {
        let value = app.shellElement("native.noncash.value")
        lifeReveal(value, in: app)
        lifeWaitLabel(value, contains: "900.00", "The owned value is the corrected one.")
        let replaced = app.shellElement("native.noncash.valuation." + originalID)
        lifeReveal(replaced, in: app)
        lifeWaitLabel(replaced, contains: "Replaced by a correction", "The original stays in history.")
        XCTAssertTrue(replaced.label.contains("1,000.00"), replaced.label)
        XCTAssertFalse(app.buttons["native.noncash.correct." + originalID].exists, "A replaced value is final.")
    }

    private func addCar(currency code: String = "EUR", in app: XCUIApplication) async {
        let create = app.buttons["native.noncash.new.asset"]
        lifeReveal(create, in: app)
        create.tap()
        lifeType("Car", into: app.textFields["native.noncash.name"], in: app, inSheet: true)
        lifeType("1000", into: app.textFields["native.noncash.value.input"], in: app, inSheet: true)
        let currency = app.shellElement("native.noncash.currency")
        lifeReveal(currency, in: app, inSheet: true)
        currency.tap(); app.buttons[code].firstMatch.tap()
        lifeType("Dealer quote", into: app.textFields["native.noncash.source"], in: app, inSheet: true)
        lifeTap(app.buttons["native.noncash.review"], in: app, inSheet: true)
        let save = app.buttons["native.noncash.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout), "Review retains the valuation.")
        lifeRetain("Reviewed noncash asset", in: app)
        lifeTap(save, in: app, inSheet: true)
        XCTAssertTrue(app.shellElement("native.noncash.saved").waitForExistence(timeout: shellTimeout))
        lifeTap(app.buttons["native.noncash.done"], in: app, inSheet: true)
    }

    private func splitHolding(in app: XCUIApplication) async {
        let open = app.buttons["native.investment.action.split"]
        lifeReveal(open, in: app)
        open.tap()
        lifeType("2", into: app.textFields["native.investment.action.numerator"], in: app, inSheet: true)
        let reason = app.shellElement("native.investment.action.reason")
        lifeReveal(reason, in: app, inSheet: true)
        lifeType("Broker notice", into: reason, in: app, inSheet: true)
        lifeTap(app.buttons["native.investment.action.review"], in: app, inSheet: true)
        let after = app.shellElement("native.investment.action.review.quantityAfter")
        XCTAssertTrue(after.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(after.label.contains("20"), after.label)
        lifeRetain("Reviewed stock split", in: app)
        lifeTap(app.buttons["native.investment.action.save"], in: app, inSheet: true)
        XCTAssertTrue(app.shellElement("native.investment.action.saved").waitForExistence(timeout: shellTimeout))
        lifeTap(app.buttons["native.investment.action.done"], in: app, inSheet: true)
    }

    /// Creates a holding of 10 shares dated yesterday, so a split today is after its opening, and opens it.
    private func createHolding(in app: XCUIApplication, linked: Bool = false) async -> Bool {
        let create = app.buttons["native.investment.new"]
        lifeReveal(create, in: app)
        create.tap()
        let done = "native.investment.inputDone"
        await enter("Split holding", field: "native.investment.name", done: done, in: app)
        await enter("shares", field: "native.investment.unitName", done: done, in: app)
        let currency = app.shellElement("native.investment.currency")
        lifeReveal(currency, in: app, inSheet: true)
        currency.tap(); app.buttons["EUR"].firstMatch.tap()
        await enter("10", field: "native.investment.quantity", done: done, in: app)
        await enter("100", field: "native.investment.ownership", done: done, in: app)
        let known = app.switches["native.investment.knownCost"]
        lifeReveal(known, in: app, inSheet: true); setShellSwitch(known, to: "1")
        await enter("100", field: "native.investment.cost", done: done, in: app)
        guard choosePriorDay(in: app) else { return false }
        if linked {
            let account = app.shellElement("native.investment.account")
            lifeReveal(account, in: app, inSheet: true)
            account.tap(); app.buttons["Investment cash"].firstMatch.tap()
        }
        app.buttons["native.investment.save"].tap()
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(row, in: app); row.tap()
        return app.buttons["native.investment.trade.buy"].waitForExistence(timeout: shellTimeout)
    }

    private func choosePriorDay(in app: XCUIApplication) -> Bool {
        let date = app.shellElement("native.investment.date")
        lifeReveal(date, in: app, inSheet: true); date.tap()
        guard let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()) else { return false }
        if Calendar.current.component(.day, from: Date()) == 1 {
            let previous = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "previous month"))
                .firstMatch
            XCTAssertTrue(previous.waitForExistence(timeout: shellTimeout)); previous.tap()
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMMM d"
        let choice = app.buttons.matching(
            NSPredicate(
                format: "label == %@ OR label CONTAINS %@", String(Calendar.current.component(.day, from: yesterday)),
                formatter.string(from: yesterday))
        ).firstMatch
        guard choice.waitForExistence(timeout: shellTimeout) else { return false }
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
        lifeReveal(target, in: app, inSheet: true); target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); target.typeText(text)
        let button = app.buttons[done]
        let ready = await waitForNativeAction(button, in: app)
        XCTAssertTrue(ready); if ready { button.tap() }
    }
}
