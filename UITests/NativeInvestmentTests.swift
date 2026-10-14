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
        opening.tap(); opening.typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.capital, in: app).tap()
        let create = app.buttons["native.investment.new"]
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
    func testOpeningAndManualPriceKeepOriginalHoldingAndCashAfterRelaunchAndCorrection() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        let create = app.buttons["native.investment.new"]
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
        assertCash(in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.capital, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        assertValue("native.investment.currentOwnership", includes: "50%", in: app)
        XCTAssertTrue(app.staticTexts["No selected price"].exists)
        let newPrice = app.buttons["native.investment.price.new"]
        reach(newPrice, in: app); newPrice.tap()
        app.shellElement("native.investment.price.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let price = app.textFields["native.investment.price.amount"]
        XCTAssertTrue(price.waitForExistence(timeout: shellTimeout)); price.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); price.typeText("20")
        await reviewAndSavePrice(in: app, expected: "€20.00")
        assertValue("native.investment.currentValue", includes: "€100.00", in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.capital, in: app).tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentValue", includes: "€100.00", in: app)
        let edit = app.buttons["native.investment.price.edit"]
        reach(edit, in: app); edit.tap()
        XCTAssertTrue(price.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(price.value as? String, "20")
        price.tap(); price.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); price.typeText("25")
        await reviewAndSavePrice(in: app, expected: "€25.00")
        assertValue("native.investment.currentValue", includes: "€125.00", in: app)
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        attach(app, named: "Investment owned value125 full cost100 quantity10 EN")
        shellTabButton(.overview, in: app).tap(); assertCash(in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        assertCash(in: app)
        shellTabButton(.capital, in: app).tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentValue", includes: "€125.00", in: app)
    }
    private func createCash(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        account.typeText("Investment cash")
        app.textFields["native.setup.opening"].tap(); app.textFields["native.setup.opening"].typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app)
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
        for _ in 0..<4 where !target.exists || !target.isHittable { app.swipeUp() }
        XCTAssertTrue(target.exists); XCTAssertTrue(target.isHittable)
    }
    private func reviewAndSavePrice(in app: XCUIApplication, expected: String) async {
        let review = app.buttons["native.investment.price.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        review.tap()
        assertValue("native.investment.price.review.amount", includes: expected, in: app)
        attach(app, named: "Explicit reviewed manual unit price " + expected)
        let save = app.buttons["native.investment.price.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.investment.price.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.price.done"].tap()
    }
    private func assertCash(in app: XCUIApplication) {
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("€500.00"))
    }
    private func assertValue(_ id: String, includes expected: String, in app: XCUIApplication) {
        let element = app.shellElement(id)
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
        let description = element.label + " " + (element.value as? String ?? "")
        XCTAssertTrue(description.contains(expected), "Actual investment readout: " + description)
    }
    private func attach(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }

}
