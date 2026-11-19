import XCTest

@MainActor
final class NativeInvestmentTests: XCTestCase {
    func testInvestmentHoldingOwnerCanBeOpenedFromCapitalAfterRealAccountSetup() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Investment cash")
        let opening = app.textFields["native.setup.opening"]
        opening.tap(); guard waitForNativeKeyboard(in: app) else { return }; opening.typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.capital, in: app).tap()
        let create = revealRootMoreItem("native.investment.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        guard create.exists else {
            let hierarchy = XCTAttachment(string: app.debugDescription)
            hierarchy.name = "Investment owner route missing after accepted cash500"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            return
        }
        create.tap()
        XCTAssertTrue(app.textFields["native.investment.name"].waitForExistence(timeout: shellTimeout))
    }
    func testOpeningAndManualPriceKeepOriginalHoldingAndCashAfterRelaunchAndCorrection() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        let create = revealRootMoreItem("native.investment.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return }
        create.tap()
        await enter("Synthetic shares", field: "native.investment.name", in: app)
        await enter("shares", field: "native.investment.unitName", in: app)
        let currency = app.shellElement("native.investment.currency")
        reach(currency, in: app); currency.tap(); app.buttons["EUR"].firstMatch.tap()
        await enter("10", field: "native.investment.quantity", in: app)
        await enter("50", field: "native.investment.ownership", in: app)
        let known = app.switches["native.investment.knownCost"]
        reach(known, in: app); setShellSwitch(known, to: "1")
        await enter("100", field: "native.investment.cost", in: app)
        let ownerReady = await waitForNativeAction(app.buttons["native.investment.save"], in: app)
        XCTAssertTrue(ownerReady); guard ownerReady else { return }
        attach(app, named: "Investment opening10 full cost100 ownership50 percent EN")
        app.buttons["native.investment.save"].tap()
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.done"].tap()
        assertCash(in: app, root: .capital)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.capital, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        assertValue("native.investment.currentOwnership", includes: "50%", in: app)
        reach(app.staticTexts["No selected price"], in: app)
        XCTAssertTrue(app.staticTexts["No selected price"].exists)
        let newPrice = app.buttons["native.investment.price.new"]
        reach(newPrice, in: app); newPrice.tap()
        app.shellElement("native.investment.price.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let price = app.textFields["native.investment.price.amount"]
        XCTAssertTrue(price.waitForExistence(timeout: shellTimeout)); price.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); price.typeText("20")
        let originalDate = try await reviewAndSavePrice(in: app, expected: "€20.00")
        assertValue("native.investment.currentValue", includes: "€100.00", in: app)
        try await assertInvestmentDetailContrast(in: app, marketValue: "€100.00")
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.capital, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentValue", includes: "€100.00", in: app)
        let edit = app.buttons["native.investment.price.edit"]
        reach(edit, in: app); edit.tap()
        XCTAssertTrue(price.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(price.value as? String, "20")
        price.tap(); price.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); price.typeText("25")
        _ = try await reviewAndSavePrice(in: app, expected: "€25.00", originalDate: originalDate)
        assertValue("native.investment.currentValue", includes: "€125.00", in: app)
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        attach(app, named: "Investment owned value125 full cost100 quantity10 EN")
        // Capital stays open under the holding page. Its row must value the holding at the price saved just now.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        lifeReveal(row, in: app)
        let valued = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.investment.row.", "125.00")
        ).firstMatch
        XCTAssertTrue(valued.waitForExistence(timeout: shellTimeout), "The Capital row shows the new value.")
        shellTabButton(.overview, in: app).tap(); assertCash(in: app, root: .overview)
        app.terminate(); app.launchArguments = args; app.launch()
        assertCash(in: app, root: .overview)
        shellTabButton(.capital, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentValue", includes: "€125.00", in: app)
    }
    func testHoldingProvidesReviewedTradeRouteAfterRealNoncashOwnerCreation() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        let create = revealRootMoreItem("native.investment.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return }
        create.tap()
        await enter("Trade holding", field: "native.investment.name", in: app)
        await enter("shares", field: "native.investment.unitName", in: app)
        let currency = app.shellElement("native.investment.currency")
        reach(currency, in: app); currency.tap(); app.buttons["EUR"].firstMatch.tap()
        await enter("10", field: "native.investment.quantity", in: app)
        await enter("50", field: "native.investment.ownership", in: app)
        let known = app.switches["native.investment.knownCost"]
        reach(known, in: app); setShellSwitch(known, to: "1")
        await enter("100", field: "native.investment.cost", in: app)
        let ready = await waitForNativeAction(app.buttons["native.investment.save"], in: app)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.investment.save"].tap()
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        let buy = app.buttons["native.investment.trade.buy"]
        for _ in 0..<4 where !buy.exists || !buy.isHittable { app.swipeUp() }
        XCTAssertTrue(buy.waitForExistence(timeout: shellTimeout))
        guard buy.exists else {
            let hierarchy = XCTAttachment(string: app.debugDescription)
            hierarchy.name = "Reviewed trade route absent after accepted holding10"; hierarchy.lifetime = .keepAlways
            add(hierarchy)
            return
        }
        buy.tap()
        XCTAssertTrue(app.textFields["native.investment.trade.quantity"].waitForExistence(timeout: shellTimeout))
    }
    func testReviewedBuyAndSellKeepExactCashQuantityBasisAndRelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        let create = revealRootMoreItem("native.investment.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); create.tap()
        await enter("Trade holding", field: "native.investment.name", in: app)
        await enter("shares", field: "native.investment.unitName", in: app)
        let currency = app.shellElement("native.investment.currency")
        reach(currency, in: app); currency.tap(); app.buttons["EUR"].firstMatch.tap()
        await enter("10", field: "native.investment.quantity", in: app)
        await enter("50", field: "native.investment.ownership", in: app)
        let known = app.switches["native.investment.knownCost"]
        reach(known, in: app); setShellSwitch(known, to: "1")
        await enter("100", field: "native.investment.cost", in: app)
        guard choosePriorDay(in: app) else { return }
        app.buttons["native.investment.save"].tap()
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        await recordTrade(in: app, side: "buy", quantity: "5", gross: "60", fee: "2", afterCash: "€438.00")
        assertValue("native.investment.currentQuantity", includes: "15", in: app)
        assertValue("native.investment.currentCost", includes: "€162.00", in: app)
        await recordTrade(in: app, side: "sell", quantity: "3", gross: "45", fee: "1", afterCash: "€482.00")
        assertValue("native.investment.currentQuantity", includes: "12", in: app)
        assertValue("native.investment.currentCost", includes: "€132.00", in: app)
        attach(app, named: "Accepted local buy and sale quantity12 fullbasis132")
        app.terminate(); app.launchArguments = args; app.launch()
        let cash = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account.")).firstMatch
        revealNativeOverview(cash, in: app)
        XCTAssertTrue(cash.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(cash.label.contains("€482.00"))
        shellTabButton(.capital, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentQuantity", includes: "12", in: app)
        assertValue("native.investment.currentCost", includes: "€132.00", in: app)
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
        let formatter = DateFormatter(); formatter.locale = Locale(identifier: "en_US"); formatter.dateFormat = "MMMM d"
        let choice = app.buttons.matching(
            NSPredicate(format: "label == %@ OR label CONTAINS %@", day, formatter.string(from: yesterday))
        ).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: shellTimeout)); guard choice.exists else { return false }
        choice.tap(); app.staticTexts["New investment holding"].firstMatch.tap()
        return true
    }

    private func recordTrade(
        in app: XCUIApplication, side: String, quantity: String, gross: String, fee: String, afterCash: String
    ) async {
        let open = app.buttons["native.investment.trade." + side]
        reach(open, in: app); open.tap()
        let account = app.shellElement("native.investment.trade.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        app.buttons["Investment cash · EUR"].firstMatch.tap()
        await tradeInput(quantity, id: "native.investment.trade.quantity", in: app)
        await tradeInput(gross, id: "native.investment.trade.gross", in: app)
        await tradeInput(fee, id: "native.investment.trade.fee", in: app)
        let review = app.buttons["native.investment.trade.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        review.tap()
        assertValue("native.investment.trade.review.afterCash", includes: afterCash, in: app)
        if side == "sell" { assertValue("native.investment.trade.review.gain", includes: "€14.00", in: app) }
        attach(app, named: "Reviewed local " + side + " original cash projection")
        let save = app.buttons["native.investment.trade.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout)); save.tap()
        XCTAssertTrue(app.shellElement("native.investment.trade.saved").waitForExistence(timeout: shellTimeout))
        let done = app.buttons["native.investment.trade.done"]
        for _ in 0..<8 where !done.exists || !done.isHittable { app.swipeUp() }
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout)); done.tap()
    }
    private func tradeInput(_ text: String, id: String, in app: XCUIApplication) async {
        let field = app.textFields[id]; reach(field, in: app); field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); field.typeText(text)
        let done = app.buttons["native.investment.trade.inputDone"]
        let ready = await waitForNativeAction(done, in: app)
        XCTAssertTrue(ready); if ready { done.tap() }
    }

    private func createCash(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        let opening = app.textFields["native.setup.opening"]; account.typeText("Investment cash"); opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }; opening.typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }
    private func enter(_ text: String, field: String, in app: XCUIApplication) async {
        let target = app.textFields[field]
        reach(target, in: app); target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); target.typeText(text)
        let done = app.buttons["native.investment.inputDone"]
        let ready = await waitForNativeAction(done, in: app)
        XCTAssertTrue(ready); if ready { done.tap() }
    }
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
        XCTAssertTrue(target.exists); XCTAssertTrue(target.isHittable)
    }
    private func reviewAndSavePrice(
        in app: XCUIApplication, expected: String, originalDate: String? = nil
    ) async throws -> String? {
        let review = app.buttons["native.investment.price.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return nil }
        review.tap()
        if expected == "€25.00" {
            XCTAssertNotNil(originalDate)
            reach(app.shellElement("native.investment.price.review.original.amount"), in: app)
            assertValue("native.investment.price.review.original.amount", includes: "€20.00", in: app)
            assertValue("native.investment.price.review.original.currency", includes: "EUR", in: app)
            assertValue("native.investment.price.review.original.origin", includes: "Manual price", in: app)
            assertValue(
                "native.investment.price.review.original.selection", includes: "Selected for valuation", in: app)
            let date = app.shellElement("native.investment.price.review.original.date")
            reach(date, in: app); XCTAssertTrue(date.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(date.label, originalDate)
            attach(app, named: "Exact original selected quote20 date currency source before correction")
        }
        reach(app.shellElement("native.investment.price.review.amount"), in: app)
        assertValue("native.investment.price.review.amount", includes: expected, in: app)
        assertValue("native.investment.price.review.currency", includes: "EUR", in: app)
        let proposedDate = app.shellElement("native.investment.price.review.date")
        reach(proposedDate, in: app); XCTAssertTrue(proposedDate.waitForExistence(timeout: shellTimeout))
        let dateLabel = proposedDate.label
        if let originalDate { XCTAssertEqual(dateLabel, originalDate) }
        assertValue("native.investment.price.review.origin", includes: "Manual price", in: app)
        assertValue("native.investment.price.review.selection", includes: "Selected for valuation", in: app)
        attach(app, named: "Explicit proposed manual unit price " + expected)
        if expected == "€25.00" { try await assertInvestmentPriceReviewContrast(in: app, originalDate: originalDate) }
        let save = app.buttons["native.investment.price.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return nil }
        save.tap()
        XCTAssertTrue(app.shellElement("native.investment.price.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.price.done"].tap()
        return dateLabel
    }
    private func assertCash(in app: XCUIApplication, root: ShellRoot) {
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        if root == .overview { revealNativeOverview(account, in: app) }
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("€500.00"))
    }
    private func assertValue(_ id: String, includes expected: String, in app: XCUIApplication) {
        let element = app.shellElement(id)
        reach(element, in: app)
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
        let description = element.label + " " + (element.value as? String ?? "")
        XCTAssertTrue(description.contains(expected), "Actual investment readout: " + description)
    }
    private func attach(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }

}

@MainActor
extension NativeInvestmentTests {
    func testFailedQuoteCorrectionReopensOriginalAndProposedFactsInUnfinishedChanges() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        let create = revealRootMoreItem("native.investment.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return }
        create.tap()
        await enter("Synthetic shares", field: "native.investment.name", in: app)
        await enter("shares", field: "native.investment.unitName", in: app)
        let currency = app.shellElement("native.investment.currency")
        reach(currency, in: app); currency.tap(); app.buttons["EUR"].firstMatch.tap()
        await enter("10", field: "native.investment.quantity", in: app)
        await enter("50", field: "native.investment.ownership", in: app)
        let known = app.switches["native.investment.knownCost"]
        reach(known, in: app); setShellSwitch(known, to: "1")
        await enter("100", field: "native.investment.cost", in: app)
        let ownerReady = await waitForNativeAction(app.buttons["native.investment.save"], in: app)
        XCTAssertTrue(ownerReady); guard ownerReady else { return }
        attach(app, named: "Investment opening10 full cost100 ownership50 percent EN")
        app.buttons["native.investment.save"].tap()
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.done"].tap()
        assertCash(in: app, root: .capital)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.capital, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        assertValue("native.investment.currentOwnership", includes: "50%", in: app)
        reach(app.staticTexts["No selected price"], in: app)
        XCTAssertTrue(app.staticTexts["No selected price"].exists)
        let newPrice = app.buttons["native.investment.price.new"]
        reach(newPrice, in: app); newPrice.tap()
        app.shellElement("native.investment.price.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let price = app.textFields["native.investment.price.amount"]
        XCTAssertTrue(price.waitForExistence(timeout: shellTimeout)); price.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); price.typeText("20")
        let originalDate = try await reviewAndSavePrice(in: app, expected: "€20.00")
        XCTAssertNotNil(originalDate)
        app.terminate(); app.launchArguments = args + ["-native-test-review-save-failure"]; app.launch()
        shellTabButton(.capital, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let edit = app.buttons["native.investment.price.edit"]
        reach(edit, in: app); edit.tap()
        XCTAssertTrue(price.waitForExistence(timeout: shellTimeout)); price.tap(); price.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); price.typeText("25")
        let ready = await waitForNativeAction(app.buttons["native.investment.price.review"], in: app)
        XCTAssertTrue(ready); guard ready else { return }; app.buttons["native.investment.price.review"].tap()
        reach(app.shellElement("native.investment.price.review.amount"), in: app)
        assertValue("native.investment.price.review.amount", includes: "€25.00", in: app)
        let save = app.buttons["native.investment.price.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }; save.tap()
        let failure = app.staticTexts["Changes were not saved"]
        reach(failure, in: app); XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = args; app.launch()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let reviews = app.buttons["native.settings.reviews"]
        reach(reviews, in: app); XCTAssertTrue(reviews.waitForExistence(timeout: shellTimeout)); reviews.tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.review."))
            .firstMatch
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout)); retained.tap()
        reach(app.shellElement("native.investment.price.review.original.amount"), in: app)
        assertValue("native.investment.price.review.original.amount", includes: "€20.00", in: app)
        assertValue("native.investment.price.review.original.currency", includes: "EUR", in: app)
        let originalDated = app.shellElement("native.investment.price.review.original.date")
        reach(originalDated, in: app); XCTAssertEqual(originalDated.label, originalDate)
        assertValue("native.investment.price.review.original.origin", includes: "Manual price", in: app)
        assertValue("native.investment.price.review.original.selection", includes: "Selected for valuation", in: app)
        attach(app, named: "Exact original selected20 in retained price correction")
        reach(app.shellElement("native.investment.price.review.amount"), in: app)
        assertValue("native.investment.price.review.amount", includes: "€25.00", in: app)
        assertValue("native.investment.price.review.currency", includes: "EUR", in: app)
        assertValue("native.investment.price.review.origin", includes: "Manual price", in: app)
        assertValue("native.investment.price.review.selection", includes: "Selected for valuation", in: app)
        attach(app, named: "Exact proposed25 in retained price correction")
        try await assertInvestmentPriceReviewContrast(in: app, originalDate: originalDate)
        let confirm = app.buttons["native.review.confirm"]
        reach(confirm, in: app)
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady); guard confirmReady else { return }; confirm.tap()
        XCTAssertTrue(app.shellElement("native.review.saved").waitForExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = args; app.launch()
        assertCash(in: app, root: .overview)
        shellTabButton(.capital, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        assertValue("native.investment.currentValue", includes: "€125.00", in: app)
    }
}
