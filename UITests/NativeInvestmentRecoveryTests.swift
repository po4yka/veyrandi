import XCTest

/// A real save failure retains a reviewed asset-details correction or trade. After relaunch, Unfinished
/// changes reopens the original facts, masks them in hidden mode, and saves the original command once.
@MainActor
final class NativeInvestmentRecoveryTests: XCTestCase {
    func testRetainedAssetDetailsRecoverFromUnfinishedChanges() async {
        await assertRetainedAssetDetails(ShellLaunch.english)
    }

    func testRetainedAssetDetailsRecoverInRussianAtTheLargestTextSize() async {
        await assertRetainedAssetDetails(ShellLaunch.russian + ShellLaunch.largestText)
    }

    func testRetainedTradeRecoversFromUnfinishedChanges() async {
        await assertRetainedTrade(ShellLaunch.english)
    }

    func testRetainedSaleRecoversItsGainFromUnfinishedChanges() async {
        await assertRetainedTrade(ShellLaunch.english, .sale)
    }

    func testRetainedTradeRecoversInRussianAtTheLargestTextSize() async {
        await assertRetainedTrade(ShellLaunch.russian + ShellLaunch.largestText)
    }

    func testDiscardedAssetDetailsReviewKeepsInputAndLeavesNoUnfinishedChange() async {
        let store = ["-native-test-store", UUID().uuidString]
        let app = launchShell(ShellLaunch.english + store)
        await createCash(in: app)
        guard await createHolding(in: app) else { return }
        app.terminate(); app.launchArguments = ShellLaunch.english + store + ["-native-test-review-save-failure"]
        app.launch()
        openHolding(in: app)
        let edit = app.buttons["native.investment.asset.edit"]
        reach(edit, in: app); edit.tap()
        await type("CORR", into: "native.investment.asset.symbol", done: "native.investment.asset.inputDone", in: app)
        guard await tap("native.investment.asset.review", in: app) else { return }
        guard await tap("native.investment.asset.save", in: app) else { return }
        assertVisibleFailure("native.investment.asset.failure", save: "native.investment.asset.save", in: app)
        let again = app.buttons["Review again"]
        XCTAssertTrue(again.waitForExistence(timeout: shellTimeout)); again.tap()
        let symbol = app.textFields["native.investment.asset.symbol"]
        XCTAssertTrue(symbol.waitForExistence(timeout: shellTimeout), "Review again returns to the editor.")
        XCTAssertEqual(symbol.value as? String, "CORR", "Review again keeps the typed input.")
        XCTAssertTrue(app.buttons["native.investment.asset.review"].exists)
        attach(app, named: "Discarded review returns to the kept input")

        app.terminate(); app.launchArguments = ShellLaunch.english + store; app.launch()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let unfinished = app.buttons["native.settings.reviews"]
        reach(unfinished, in: app); unfinished.tap()
        XCTAssertTrue(app.shellElement("native.reviews").waitForExistence(timeout: shellTimeout))
        let reviews = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.review."))
        XCTAssertEqual(reviews.count, 0, "A discarded review leaves no unfinished change.")
        app.terminate(); app.launchArguments = ShellLaunch.english + store; app.launch()
        openHolding(in: app)
        reach(edit, in: app); edit.tap()
        XCTAssertNotEqual(
            app.textFields["native.investment.asset.symbol"].value as? String, "CORR", "Nothing was saved.")
    }

    private func assertRetainedAssetDetails(_ language: [String]) async {
        let store = ["-native-test-store", UUID().uuidString]
        let app = launchShell(ShellLaunch.english + store)
        await createCash(in: app)
        guard await createHolding(in: app) else { return }
        app.terminate(); app.launchArguments = language + store + ["-native-test-review-save-failure"]; app.launch()
        openHolding(in: app)
        let edit = app.buttons["native.investment.asset.edit"]
        reach(edit, in: app); edit.tap()
        await type("CORR", into: "native.investment.asset.symbol", done: "native.investment.asset.inputDone", in: app)
        guard await tap("native.investment.asset.review", in: app) else { return }
        guard await tap("native.investment.asset.save", in: app) else { return }
        assertVisibleFailure("native.investment.asset.failure", save: "native.investment.asset.save", in: app)
        XCTAssertFalse(app.shellElement("native.investment.asset.saved").waitForExistence(timeout: 3))
        assertValue("native.investment.asset.corrected.symbol", includes: "CORR", in: app)
        attach(app, named: "Asset details save failure keeps the reviewed correction")

        let assetRows = [
            "native.investment.asset.original.name", "native.investment.asset.corrected.symbol",
        ]
        app.terminate(); app.launchArguments = language + store; app.launch()
        openRetainedReview(hidden: true, in: app)
        for id in assetRows { assertHidden(id, original: ["Editable asset", "CORR"], in: app) }
        attach(app, named: "Hidden retained asset details review")

        app.terminate(); app.launchArguments = language + store; app.launch()
        openRetainedReview(hidden: false, in: app)
        assertValue("native.investment.asset.original.name", includes: "Editable asset", in: app)
        assertValue("native.investment.asset.corrected.symbol", includes: "CORR", in: app)
        assertValue("native.investment.asset.corrected.unitName", includes: "shares", in: app)
        attach(app, named: "Recovered original and proposed asset details")
        guard confirmRetainedReview(in: app) else { return }

        app.terminate(); app.launchArguments = language + store; app.launch()
        assertCash("500", in: app)
        openHolding(in: app)
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentOwnership", includes: "50", in: app)
        assertValue("native.investment.currentCost", includes: "100", in: app)
        reach(edit, in: app); edit.tap()
        let name = app.textFields["native.investment.asset.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(name.value as? String, "Editable asset")
        XCTAssertEqual(app.textFields["native.investment.asset.symbol"].value as? String, "CORR")
        attach(app, named: "Reopened accepted asset details")
    }

    /// Typed trade input and the exact projection that the review shows for it, from 10 shares with a
    /// €100 FIFO cost and €500 cash.
    private struct TradeCase {
        let side: String, quantity: String, gross: String, fee: String
        let afterQuantity: String, afterCost: String, afterCash: String, gain: String?
        static let purchase = TradeCase(
            side: "buy", quantity: "5", gross: "60", fee: "2", afterQuantity: "15", afterCost: "162",
            afterCash: "438", gain: nil)
        static let sale = TradeCase(
            side: "sell", quantity: "3", gross: "45", fee: "1", afterQuantity: "7", afterCost: "70",
            afterCash: "544", gain: "14")
    }

    private func assertRetainedTrade(_ language: [String], _ trade: TradeCase = .purchase) async {
        let store = ["-native-test-store", UUID().uuidString]
        let app = launchShell(ShellLaunch.english + store)
        await createCash(in: app)
        guard await createHolding(in: app) else { return }
        app.terminate(); app.launchArguments = language + store + ["-native-test-review-save-failure"]; app.launch()
        openHolding(in: app)
        let open = app.buttons["native.investment.trade." + trade.side]
        reach(open, in: app); open.tap()
        let account = app.shellElement("native.investment.trade.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        app.buttons["Investment cash · EUR"].firstMatch.tap()
        let done = "native.investment.trade.inputDone"
        await type(trade.quantity, into: "native.investment.trade.quantity", done: done, in: app)
        await type(trade.gross, into: "native.investment.trade.gross", done: done, in: app)
        await type(trade.fee, into: "native.investment.trade.fee", done: done, in: app)
        guard await tap("native.investment.trade.review", in: app) else { return }
        guard await tap("native.investment.trade.save", in: app) else { return }
        assertVisibleFailure("native.investment.trade.failure", save: "native.investment.trade.save", in: app)
        XCTAssertFalse(app.shellElement("native.investment.trade.saved").waitForExistence(timeout: 3))
        assertValue("native.investment.trade.review.afterCash", includes: trade.afterCash, in: app)
        attach(app, named: "Trade save failure keeps the reviewed trade")

        let tradeRows =
            ["gross", "afterCost", "afterCash"] + (trade.gain == nil ? [] : ["gain"])
        app.terminate(); app.launchArguments = language + store; app.launch()
        openRetainedReview(hidden: true, in: app)
        let values = [trade.gross, trade.afterCost, trade.afterCash] + (trade.gain.map { [$0] } ?? [])
        for row in tradeRows { assertHidden("native.investment.trade.review." + row, original: values, in: app) }
        attach(app, named: "Hidden retained trade review")

        app.terminate(); app.launchArguments = language + store; app.launch()
        openRetainedReview(hidden: false, in: app)
        for (row, value) in [
            ("quantity", trade.quantity), ("gross", trade.gross), ("fee", trade.fee),
            ("afterQuantity", trade.afterQuantity), ("afterCost", trade.afterCost), ("afterCash", trade.afterCash),
        ] {
            assertValue("native.investment.trade.review." + row, includes: value, in: app)
        }
        if let gain = trade.gain { assertValue("native.investment.trade.review.gain", includes: gain, in: app) }
        attach(app, named: "Recovered original trade review")
        guard confirmRetainedReview(in: app) else { return }

        app.terminate(); app.launchArguments = language + store; app.launch()
        assertCash(trade.afterCash, in: app)
        openHolding(in: app)
        assertValue("native.investment.currentQuantity", includes: trade.afterQuantity, in: app)
        assertValue("native.investment.currentCost", includes: trade.afterCost, in: app)
        let rows = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.trade.row."))
        reach(rows.firstMatch, in: app)
        XCTAssertEqual(rows.count, 1, "The original retained trade saves once.")
    }
}

extension NativeInvestmentRecoveryTests {
    /// Opens the one retained review from Settings, with amounts hidden or shown.
    private func openRetainedReview(hidden: Bool, in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        if hidden {
            let amounts = app.switches["shell.settings.amounts"]
            XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout)); setShellSwitch(amounts, to: "1")
            XCTAssertEqual(amounts.value as? String, "1")
        }
        let unfinished = app.buttons["native.settings.reviews"]
        reach(unfinished, in: app); unfinished.tap()
        let reviews = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.review."))
        XCTAssertTrue(reviews.firstMatch.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(reviews.count, 1)
        reviews.firstMatch.tap()
    }

    /// A failed Save shows its result between the navigation bar and the docked Save, without scrolling.
    private func assertVisibleFailure(_ id: String, save: String, in app: XCUIApplication) {
        let failure = app.shellElement(id)
        XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout), "\(id) must exist.")
        let top = app.navigationBars.firstMatch.frame.maxY
        let bottom = app.buttons[save].frame.minY
        attach(app, named: "Failed Save before scrolling")
        XCTAssertTrue(failure.isHittable, "\(id) must be visible without scrolling.")
        XCTAssertGreaterThanOrEqual(failure.frame.minY, top, "\(id) must sit below the navigation bar.")
        XCTAssertLessThanOrEqual(failure.frame.maxY, bottom, "\(id) must sit above Save.")
    }

    private func confirmRetainedReview(in app: XCUIApplication) -> Bool {
        let save = app.buttons["native.review.confirm"]
        reach(save, in: app); save.tap()
        let saved = app.shellElement("native.review.saved").waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(saved); return saved
    }

    /// A hidden fact keeps its title for VoiceOver and shows no original value.
    private func assertHidden(_ id: String, original: [String], in app: XCUIApplication) {
        let element = app.shellElement(id)
        reach(element, in: app)
        let text = element.label + " " + (element.value as? String ?? "")
        for value in original { XCTAssertFalse(text.contains(value), "Hidden \(id) shows \(value): \(text)") }
        XCTAssertGreaterThan(text.trimmingCharacters(in: .whitespaces).count, 0, "\(id) has no VoiceOver text")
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

    /// Creates 10 shares with a known €100 cost, dated yesterday, so that a trade today follows the opening.
    private func createHolding(in app: XCUIApplication) async -> Bool {
        shellTabButton(.capital, in: app).tap()
        let create = app.buttons["native.investment.new"]
        lifeReveal(create, in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); create.tap()
        let done = "native.investment.inputDone"
        await type("Editable asset", into: "native.investment.name", done: done, in: app)
        await type("shares", into: "native.investment.unitName", done: done, in: app)
        let currency = app.shellElement("native.investment.currency")
        reach(currency, in: app); currency.tap(); app.buttons["EUR"].firstMatch.tap()
        await type("10", into: "native.investment.quantity", done: done, in: app)
        await type("50", into: "native.investment.ownership", done: done, in: app)
        let known = app.switches["native.investment.knownCost"]
        reach(known, in: app); setShellSwitch(known, to: "1")
        await type("100", into: "native.investment.cost", done: done, in: app)
        guard choosePriorDay(in: app) else { return false }
        guard await tap("native.investment.save", in: app) else { return false }
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.done"].tap()
        return true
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

    private func openHolding(in app: XCUIApplication) {
        shellTabButton(.capital, in: app).tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
        lifeReveal(rows.firstMatch, in: app)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(rows.count, 1)
        rows.firstMatch.tap()
    }

    private func assertCash(_ amount: String, in app: XCUIApplication) {
        shellTabButton(.overview, in: app).tap()
        let cash = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account.")).firstMatch
        revealNativeOverview(cash, in: app)
        XCTAssertTrue(cash.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(cash.label.contains(amount), "Cash: " + cash.label)
    }

    private func type(_ text: String, into field: String, done: String, in app: XCUIApplication) async {
        let target = app.textFields[field]
        reach(target, in: app); target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); target.typeText(text)
        let button = app.buttons[done]
        let ready = await waitForNativeAction(button, in: app)
        XCTAssertTrue(ready); if ready { button.tap() }
    }

    private func tap(_ id: String, in app: XCUIApplication) async -> Bool {
        let button = app.buttons[id]
        let ready = await waitForNativeAction(button, in: app)
        XCTAssertTrue(ready, "\(id) must become ready"); if ready { button.tap() }
        return ready
    }

    /// Drags the visible list until the target sits inside the viewport, clear of the bars.
    private func reach(_ target: XCUIElement, in app: XCUIApplication) {
        // Lazy rows exist only near the viewport; the largest text needs many drags in each direction.
        for step in 0..<48 {
            let viewport = clearArea(in: app)
            if target.exists && target.isHittable && viewport.contains(target.frame) { break }
            let moveDown = target.exists ? target.frame.minY < viewport.minY : step >= 24
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let end = start.withOffset(CGVector(dx: 0, dy: moveDown ? 250 : -250))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(target.exists, "\(target) must exist.")
        XCTAssertTrue(target.isHittable, "\(target) must be hittable.")
    }

    /// The part of the open form that no docked action, keyboard, or bar covers. An iPad form sheet is
    /// smaller than the window, so the window alone is not the visible area.
    private func clearArea(in app: XCUIApplication) -> CGRect {
        var area = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 110)
        let forms = ["native.investment.form", "native.investment.asset.form", "native.investment.trade.form"]
        if let form = forms.map({ app.collectionViews[$0] }).first(where: \.exists) {
            area = area.intersection(form.frame)
        }
        let docked = ["save", "asset.review", "asset.save", "trade.review", "trade.save"].map {
            "native.investment." + $0
        }
        let covers =
            docked.map { app.buttons[$0] }.filter(\.exists).map(\.frame.minY)
            + [app.keyboards.firstMatch].filter(\.exists).map(\.frame.minY)
        for top in covers where top > area.midY { area.size.height = max(0, min(area.maxY, top) - area.minY) }
        return area
    }

    private func assertValue(_ id: String, includes text: String, in app: XCUIApplication) {
        let element = app.shellElement(id)
        reach(element, in: app)
        lifeWaitLabel(element, contains: text, "\(id) must include \(text).")
    }

    private func attach(_ app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name; screenshot.lifetime = .keepAlways; add(screenshot)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = name + " hierarchy"; hierarchy.lifetime = .keepAlways; add(hierarchy)
    }
}
