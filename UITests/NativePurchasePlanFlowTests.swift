import XCTest

/// Purchase decisions with their plans, on a store with its own account: the Add chooser entry, Buy now with a new
/// record and its match card, and saved payments with Record payment from the plan page.
@MainActor
final class NativePurchasePlanFlowTests: XCTestCase {
    func testBuyNowFromAddOpensTheFilledFormAndTheRecordConfirmsThePlan() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(in: app)

        openShellSheet(from: "shell.toolbar.add", in: app)
        // The half-height chooser shows capture methods, drafts, and recents first.
        let chooser = app.collectionViews["native.entry.chooser"]
        let check = app.buttons["native.entry.checkPurchase"]
        for _ in 0..<6 where !check.isHittable { chooser.swipeUp() }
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

        let candidate = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "€30.00")).firstMatch
        XCTAssertTrue(candidate.waitForExistence(timeout: shellTimeout), "The new record is a candidate.")
        lifeRetain("Decide with the new record", in: app)
        app.buttons["Done"].firstMatch.tap()
        // The Add chooser stays under the check until its own close.
        let close = app.buttons["shell.sheet.close"]
        XCTAssertTrue(close.waitForExistence(timeout: shellTimeout))
        close.tap()

        selectShellRoot(.transactions, in: app)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.transaction.", "Desk")
        ).firstMatch
        lifeTap(row, in: app)
        let confirm = app.buttons["native.transaction.match.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout), "The record page asks about the match.")
        XCTAssertTrue(app.staticTexts["Matches waiting item Desk"].exists)
        lifeRetain("Record with a match card", in: app)
        confirm.tap()
        XCTAssertTrue(
            app.shellElement("native.transaction.match.confirmed").waitForExistence(timeout: shellTimeout),
            "Confirm links the record.")
        XCTAssertFalse(confirm.exists, "A confirmed record asks nothing more.")
        XCTAssertTrue(app.buttons["native.transaction.worthIt"].exists, "A linked purchase offers Worth it?.")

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

    func testSavedPartsBecomePlanPaymentsAndRecordPaymentOpensTheFirst() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(in: app)

        selectShellRoot(.planning, in: app)
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        lifeTap(app.buttons["native.plans.checkEmpty"], in: app)
        await fillCheck(name: "Bike", price: "600", in: app)
        let parts = app.switches["Pay in parts"]
        nudge(to: parts, in: app)
        setShellSwitch(parts, to: "1")
        XCTAssertFalse(
            app.buttons["native.purchases.check.saveParts"].exists, "Saving waits for the stated fees and interest.")
        for (field, text) in [("fees", "24"), ("interest", "0")] {
            let input = app.textFields["native.purchases.check.\(field)"]
            nudge(to: input, in: app)
            input.tap(); input.typeText(text)
        }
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

    /// Scrolls the open form in short steps above the keyboard, so a lazy row is neither missed nor passed.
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

    private func createAccount(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Checking")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        _ = waitForNativeKeyboard(in: app)
        opening.typeText("2000")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }
}
