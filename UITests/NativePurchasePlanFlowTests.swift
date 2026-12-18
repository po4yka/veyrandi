import XCTest

@MainActor
final class NativePurchasePlanFlowTests: XCTestCase {
    func testBuyNowFromAddOpensTheFilledFormAndTheSavedRecordBuysThePlan() async {
        let book = NativeTestBook(currency: "EUR").account("Checking", opening: "2000")
        let app = launchPreparedShell(book, ShellLaunch.english)

        openShellSheet(from: "shell.toolbar.add", in: app)
        let chooser = app.collectionViews["native.entry.chooser"]
        let check = app.buttons["native.entry.checkPurchase"]
        for _ in 0..<6 { guard !check.isHittable else { break }; chooser.swipeUp() }
        lifeTap(check, in: app, inSheet: true)
        await fillCheck(name: "Desk", price: "30", in: app)
        lifeRetain("Check a purchase from Add", in: app)
        let buy = app.buttons["Buy now"]
        nudge(to: buy, in: app)
        lifeTap(buy, in: app, inSheet: true)

        XCTAssertTrue(app.navigationBars["Decide"].waitForExistence(timeout: shellTimeout))
        lifeTap(app.buttons["native.purchases.decide.addNew"], in: app, inSheet: true)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout), "Add new opens the Expense form.")
        XCTAssertTrue((amount.value as? String)?.contains("30") == true, "The form takes the last price.")
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        lifeTap(app.buttons["native.entry.done"], in: app, inSheet: true)

        XCTAssertTrue(
            app.navigationBars["Decide"].waitForNonExistence(timeout: shellTimeout),
            "Saving the new record decides the wait as bought.")
        let close = app.buttons["shell.sheet.close"]
        if close.waitForExistence(timeout: 2) { close.tap() }

        selectShellRoot(.transactions, in: app)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.transaction.", "Desk")
        ).firstMatch
        lifeTap(row, in: app)
        XCTAssertTrue(
            app.buttons["native.transaction.worthIt"].waitForExistence(timeout: shellTimeout),
            "The saved record is already linked to the purchase.")
        XCTAssertFalse(app.buttons["native.transaction.match.confirm"].exists, "A linked record asks nothing more.")

        selectShellRoot(.planning, in: app)
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        let plan = lifeRow("native.plans.row.", containing: "Desk", in: app)
        lifeTap(plan, in: app)
        let status = app.shellElement("native.plan.decision.status")
        lifeReveal(status, in: app)
        lifeWaitLabel(status, contains: "Bought", "The plan shows the decision.")
        XCTAssertFalse(app.buttons["native.plan.wishlist.bought"].exists, "The decision owns the bought state.")
        lifeRetain("Plan with a purchase decision", in: app)
    }

    func testBoughtWithoutARecordShowsOnTheRowAndARecordAddedLaterLinksIt() async {
        let book = NativeTestBook(currency: "EUR").account("Checking", opening: "2000")
        let app = launchPreparedShell(book, ShellLaunch.english)

        openShellSheet(from: "shell.toolbar.add", in: app)
        let chooser = app.collectionViews["native.entry.chooser"]
        let check = app.buttons["native.entry.checkPurchase"]
        for _ in 0..<6 { guard !check.isHittable else { break }; chooser.swipeUp() }
        lifeTap(check, in: app, inSheet: true)
        await fillCheck(name: "Desk", price: "30", in: app)
        let buy = app.buttons["Buy now"]
        nudge(to: buy, in: app)
        lifeTap(buy, in: app, inSheet: true)
        let decide = app.navigationBars["Decide"]
        XCTAssertTrue(decide.waitForExistence(timeout: shellTimeout))
        lifeTap(decide.buttons["Done"], in: app, inSheet: true)
        XCTAssertTrue(decide.waitForNonExistence(timeout: shellTimeout))
        let close = app.buttons["shell.sheet.close"]
        if close.waitForExistence(timeout: 2) { close.tap() }

        selectShellRoot(.planning, in: app)
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        let row = lifeRow("native.plans.row.", containing: "Desk", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Bought, no record yet"), "The row says that the record is not added.")
        lifeRetain("Plans with a purchase bought without a record", in: app)
        lifeTap(row, in: app)
        let add = app.buttons["native.plan.decision.addRecord"]
        lifeReveal(add, in: app)
        lifeTap(add, in: app)
        XCTAssertTrue(app.navigationBars["Decide"].waitForExistence(timeout: shellTimeout))
        lifeTap(app.buttons["native.purchases.decide.addNew"], in: app, inSheet: true)
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        lifeTap(app.buttons["native.entry.done"], in: app, inSheet: true)
        XCTAssertTrue(
            app.navigationBars["Decide"].waitForNonExistence(timeout: shellTimeout),
            "Saving the record links it to the purchase.")
        XCTAssertFalse(add.waitForExistence(timeout: 2), "A linked purchase asks for no record.")
    }

    func testAWaitingPurchaseIsADraftThatThePlansTotalNamesButDoesNotCount() async {
        let book = NativeTestBook(currency: "EUR").account("Checking", opening: "2000")
        let app = launchPreparedShell(book, ShellLaunch.english)

        openShellSheet(from: "shell.toolbar.add", in: app)
        let chooser = app.collectionViews["native.entry.chooser"]
        let check = app.buttons["native.entry.checkPurchase"]
        for _ in 0..<6 { guard !check.isHittable else { break }; chooser.swipeUp() }
        lifeTap(check, in: app, inSheet: true)
        await fillCheck(name: "Laptop", price: "1200", in: app)
        let wait = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Wait ")).firstMatch
        nudge(to: wait, in: app)
        lifeTap(wait, in: app, inSheet: true)
        let close = app.buttons["shell.sheet.close"]
        if close.waitForExistence(timeout: 2) { close.tap() }

        selectShellRoot(.planning, in: app)
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        let laptop = lifeRow("native.plans.row.", containing: "Laptop", in: app)
        XCTAssertTrue(laptop.waitForExistence(timeout: shellTimeout))
        let summary = app.shellElement("native.plans.summary")
        lifeWaitLabel(summary, contains: "1 draft not counted", "The summary names the draft that it leaves out.")
        XCTAssertTrue(summary.label.contains("€1,200.00"), "The summary gives the amount of the draft.")
        XCTAssertFalse(summary.label.contains("Estimated total"), "With drafts only, no zero total is shown.")
        lifeRetain("Plans with one waiting draft", in: app)
    }

    func testSavedPartsBecomePlanPaymentsAndRecordPaymentOpensTheFirst() async {
        let app = await enterParts(price: "600", fees: "24")
        let saveParts = app.buttons["native.purchases.check.saveParts"]
        nudge(to: saveParts, in: app)
        lifeRetain("Pay in parts ready to save", in: app)
        saveParts.tap()

        let plan = lifeRow("native.plans.row.", containing: "Bike", in: app)
        lifeTap(plan, in: app)
        let first = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Payment 1 of 4")).firstMatch
        lifeReveal(first, in: app)
        XCTAssertTrue(first.exists, "The payments are stages of the plan.")
        lifeRetain("Plan with four payments", in: app)

        let record = app.buttons["native.plan.record"]
        lifeReveal(record, in: app)
        record.tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout), "Record payment opens the form.")
        XCTAssertTrue(
            (amount.value as? String)?.contains("156") == true,
            "A payment is the part of the price with its part of the fees.")
        XCTAssertTrue(app.staticTexts["Bike · Payment 1 of 4"].exists)
    }

    func testFeesCannotHideAZeroPrincipalPayment() async {
        let app = await enterParts(price: "0.03", fees: "0.04")
        let message = "The price is too low for this many payments."
        let issue = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", message, message)
        ).firstMatch
        nudge(to: issue, in: app)
        XCTAssertTrue(issue.exists)
        XCTAssertFalse(app.buttons["native.purchases.check.saveParts"].exists)
        lifeRetain("No zero principal payments", in: app)
    }

    private func enterParts(price: String, fees: String) async -> XCUIApplication {
        let book = NativeTestBook(currency: "EUR").account("Checking", opening: "2000")
        let app = launchPreparedShell(book, ShellLaunch.english)

        selectShellRoot(.planning, in: app)
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        lifeTap(app.buttons["native.plans.checkEmpty"], in: app)
        await fillCheck(name: "Bike", price: price, in: app)
        let parts = app.switches["Pay in parts"]
        nudge(to: parts, in: app)
        setShellSwitch(parts, to: "1")
        XCTAssertFalse(
            app.buttons["native.purchases.check.saveParts"].exists, "Saving waits for the stated fees and interest.")
        for (field, text) in [("fees", fees), ("interest", "0")] {
            let input = app.textFields["native.purchases.check.\(field)"]
            nudge(to: input, in: app)
            input.tap(); input.typeText(text)
        }
        return app
    }

    private func nudge(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            if element.exists, element.isHittable { return }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.38))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(element.isHittable, "\(element) must come into view.")
    }

    private func fillCheck(name: String, price: String, in app: XCUIApplication) async {
        let field = app.textFields["native.purchases.check.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText(name)
        let amount = app.textFields["native.purchases.check.price"]
        amount.tap(); amount.typeText(price)
    }

}
