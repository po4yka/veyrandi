import XCTest

/// Life tools on the example store: a shopping checkout and its reversal, a weekend budget that reads recorded
/// spending, and a business allocation with the local CSV export.
@MainActor
final class NativeLifeToolsTests: XCTestCase {
    /// Two priced items and one item with no price leave the estimate incomplete. The explicit checkout amount is
    /// reviewed, recorded once, shown in Checkout history, and reversed with a reason.
    func testShoppingCheckoutRecordsExplicitAmountAndReversesWithReason() {
        let app = launchLifeExample()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.list"], in: app)
        lifeType("Weekly shop", into: app.textFields["native.life.list.name"], in: app)
        lifeTap(app.buttons["native.life.list.save"], in: app)
        let list = lifeRow("native.life.list.row.", containing: "Weekly shop", in: app)
        XCTAssertTrue(list.waitForExistence(timeout: shellTimeout), "The new list must show in Life tools.")
        list.tap()
        XCTAssertTrue(app.shellElement("native.life.list").waitForExistence(timeout: shellTimeout))

        addItem("Milk", price: "10", in: app)
        addItem("Bread", price: "12.50", in: app)
        addItem("Mystery gift", price: nil, in: app)
        for name in ["Milk", "Bread", "Mystery gift"] {
            let item = lifeRow("native.life.item.", containing: name, in: app)
            lifeTap(item, in: app)
            lifeWaitValue(item, equals: "In basket", "A tap must put \(name) in the basket.")
        }
        let estimate = app.shellElement("native.life.list.estimate")
        lifeWaitLabel(estimate, contains: "Estimate incomplete", "An unknown price must leave the estimate open.")
        lifeWaitLabel(
            app.shellElement("native.life.list.known"), contains: "€22.50", "The known subtotal adds priced items.")
        lifeRetain("Shopping list with an incomplete estimate", in: app)

        lifeTap(app.buttons["native.life.checkout.review"], in: app)
        let amount = app.textFields["native.life.checkout.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String ?? "", "Actual checkout", "An incomplete estimate prefills nothing.")
        lifeType("25.40", into: amount, in: app)
        lifeTap(app.buttons["native.life.checkout.prepare"], in: app, inSheet: true)
        let actual = app.shellElement("native.life.checkout.actual")
        XCTAssertTrue(
            actual.waitForExistence(timeout: shellTimeout),
            "Review must show the actual amount. Error: \(app.shellElement("native.life.checkout.error").label)")
        lifeWaitLabel(actual, contains: "€25.40", "Review keeps the explicit amount.")
        lifeWaitLabel(
            app.shellElement("native.life.checkout.estimate"), contains: "Estimate incomplete",
            "Review keeps the incomplete estimate.")
        lifeRetain("Checkout review", in: app)
        lifeTap(app.buttons["native.life.checkout.save"], in: app, inSheet: true)
        XCTAssertTrue(
            app.shellElement("native.life.checkout.saved").waitForExistence(timeout: shellTimeout),
            "The checkout must record. Error: \(app.shellElement("native.life.checkout.error").label)")
        lifeTap(app.buttons["native.life.checkout.close"], in: app)

        let recorded = app.shellElement("native.life.checkout.recorded")
        XCTAssertTrue(recorded.waitForExistence(timeout: shellTimeout), "The list must link the recorded checkout.")
        XCTAssertFalse(app.buttons["native.life.checkout.review"].exists, "A recorded list offers no second checkout.")
        let history = app.staticTexts["Checkout history"]
        lifeReveal(history, in: app)
        XCTAssertTrue(history.exists, "The list must show Checkout history.")
        lifeRetain("Checkout history", in: app)

        lifeTap(app.buttons["native.life.checkout.reverse"], in: app)
        lifeType("Wrong receipt", into: app.shellElement("native.life.reverse.reason"), in: app)
        lifeTap(app.buttons["native.life.reverse.confirm"], in: app, inSheet: true)
        XCTAssertTrue(
            app.buttons["native.life.reverse.confirm"].waitForNonExistence(timeout: shellTimeout),
            "A saved reversal closes the sheet. Error: \(app.shellElement("native.life.reverse.error").label)")
        let reversed = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Wrong receipt")).firstMatch
        lifeReveal(reversed, in: app)
        XCTAssertTrue(reversed.waitForExistence(timeout: shellTimeout), "The history must keep the reason.")
        XCTAssertTrue(reversed.label.contains("Reversed"), "The history must show the reversal: \(reversed.label)")
        XCTAssertFalse(app.buttons["native.life.checkout.reverse"].exists, "A reversed checkout cannot reverse again.")
        lifeRetain("Reversed checkout", in: app)
    }

    /// A weekend budget from the reference day reads the expenses recorded that day: €30.80 and €12.47.
    func testWeekendBudgetShowsRecordedSpendingBetweenItsDates() {
        let app = launchLifeExample()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.window"], in: app)
        lifeType("Reference weekend", into: app.textFields["native.life.window.name"], in: app)
        lifeChooseDay("September 24", picker: 0, title: "New weekend budget", in: app)
        lifeType("100", into: app.textFields["native.life.window.budget.input"], in: app)
        lifeTap(app.buttons["native.life.window.save"], in: app)
        XCTAssertTrue(
            app.buttons["native.life.window.save"].waitForNonExistence(timeout: shellTimeout),
            "The form must save. Error: \(app.shellElement("native.life.form.error").label)")
        let window = lifeRow("native.life.window.row.", containing: "Reference weekend", in: app)
        lifeReveal(window, in: app)
        XCTAssertTrue(window.waitForExistence(timeout: shellTimeout)); window.tap()
        let spent = app.shellElement("native.life.window.spent")
        XCTAssertTrue(spent.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(spent.label.hasPrefix("Recorded spending"), spent.label)
        lifeWaitLabel(spent, contains: "€43.27", "The window reads the expenses of 24 September.")
        lifeWaitLabel(
            app.shellElement("native.life.window.remaining"), contains: "€56.73",
            "The remaining budget subtracts the recorded spending.")
        lifeRetain("Weekend budget with recorded spending", in: app)
    }

    /// A business allocates the 19 September income with a label that starts with "=", and its export sheet
    /// offers Save CSV. The system file exporter is not opened.
    func testBusinessAllocationShowsInSummaryAndOffersCSVExport() {
        let app = launchLifeExample()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.business"], in: app)
        lifeType("Studio work", into: app.textFields["native.life.business.name"], in: app)
        lifeTap(app.buttons["native.life.business.save"], in: app)
        let business = lifeRow("native.life.business.row.", containing: "Studio work", in: app)
        lifeReveal(business, in: app)
        XCTAssertTrue(business.waitForExistence(timeout: shellTimeout)); business.tap()
        XCTAssertTrue(app.shellElement("native.life.business").waitForExistence(timeout: shellTimeout))

        lifeTap(app.buttons["native.life.allocation.add"], in: app)
        lifeChoose(
            app.buttons["native.life.allocation.source"],
            option: NSPredicate(format: "label CONTAINS %@", "€1,210.00"), in: app)
        let amount = app.textFields["native.life.allocation.amount"]
        XCTAssertEqual(amount.value as? String, "1210.00", "The source record prefills its amount.")
        lifeType("=SUM(A1)", into: app.textFields["Label"], in: app)
        lifeTap(app.buttons["native.life.allocation.save"], in: app)
        XCTAssertTrue(
            app.buttons["native.life.allocation.save"].waitForNonExistence(timeout: shellTimeout),
            "The allocation must save. Error: \(app.shellElement("native.life.form.error").label)")
        let allocation = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.life.allocation.", "Income")
        ).firstMatch
        XCTAssertTrue(allocation.waitForExistence(timeout: shellTimeout), "The allocation row must show.")
        lifeWaitLabel(
            app.shellElement("native.life.business.income"), contains: "€1,210.00",
            "The summary adds the allocated income.")
        lifeRetain("Business with one allocation", in: app)

        lifeTap(app.buttons["native.life.business.export"], in: app)
        XCTAssertTrue(app.navigationBars["Export business records"].waitForExistence(timeout: shellTimeout))
        lifeWaitLabel(app.shellElement("native.life.export.count"), contains: "1", "The export counts one row.")
        let save = app.buttons["native.life.export.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout), "The export sheet must offer Save CSV.")
        XCTAssertEqual(save.label, "Save CSV")
        XCTAssertTrue(save.isEnabled && save.isHittable)
        XCTAssertGreaterThanOrEqual(save.frame.height, 44)
        lifeRetain("Export business records", in: app)
    }

    /// Adds one item through the item form. A nil price leaves the price unknown.
    private func addItem(_ name: String, price: String?, in app: XCUIApplication) {
        lifeTap(app.buttons["native.life.item.add"], in: app)
        lifeType(name, into: app.textFields["native.life.item.name"], in: app)
        if let price { lifeType(price, into: app.textFields["native.life.item.price"], in: app) }
        lifeTap(app.buttons["native.life.item.save"], in: app)
        XCTAssertTrue(
            app.buttons["native.life.item.save"].waitForNonExistence(timeout: shellTimeout),
            "The item form must save. Error: \(app.shellElement("native.life.form.error").label)")
        XCTAssertTrue(lifeRow("native.life.item.", containing: name, in: app).waitForExistence(timeout: shellTimeout))
    }
}
