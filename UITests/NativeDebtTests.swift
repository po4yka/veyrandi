import XCTest

@MainActor
final class NativeDebtTests: XCTestCase {
    func testPersonalDebtCreationAndRepaymentRetainExactCashAndPrincipalAfterRelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Debt source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let setupReady = await waitForNativeAction(
            app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.capital, in: app).tap()
        let create = app.buttons["native.debt.new"]
        lifeReveal(create, in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return }
        create.tap()
        let name = app.textFields["native.debt.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Personal loan")
        app.shellElement("native.debt.direction").tap(); app.buttons["Money I owe"].firstMatch.tap()
        app.shellElement("native.debt.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.debt.accrual").tap(); app.buttons["Interest-free"].firstMatch.tap()
        let principal = app.textFields["native.debt.principal"]
        principal.tap()
        XCTAssertTrue(app.keyboards.keys["1"].waitForExistence(timeout: shellTimeout))
        principal.typeText("100")
        guard await completeSyntheticNativeInput(in: app, identifier: "native.debt.inputDone") else { return }
        XCTAssertEqual(principal.value as? String, "100")
        XCTAssertTrue(principal.exists); XCTAssertFalse(app.shellElement("native.debt.saved").exists)
        let ownerReady = await waitForNativeAction(app.buttons["native.debt.save"], in: app)
        XCTAssertTrue(ownerReady); guard ownerReady else { return }
        app.buttons["native.debt.save"].tap()
        XCTAssertTrue(app.shellElement("native.debt.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.done"].tap()
        assertCash("€500.00", in: app, root: .capital)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.capital, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.row."))
            .firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.debt.remaining", includes: "€100.00", in: app)
        let repay = app.buttons["native.debt.repay"]
        XCTAssertTrue(repay.waitForExistence(timeout: shellTimeout)); repay.tap()
        app.shellElement("native.debt.payment.account").tap()
        app.buttons["Debt source · EUR"].firstMatch.tap()
        let amount = app.textFields["native.debt.payment.principal"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap()
        XCTAssertTrue(app.keyboards.keys["7"].waitForExistence(timeout: shellTimeout))
        amount.typeText("70")
        guard await completeSyntheticNativeInput(in: app, identifier: "native.debt.payment.inputDone") else { return }
        XCTAssertEqual(amount.value as? String, "70")
        XCTAssertTrue(amount.exists)
        XCTAssertFalse(app.shellElement("native.debt.payment.review.remaining").exists)
        XCTAssertFalse(app.shellElement("native.debt.payment.saved").exists)
        let reviewReady = await waitForNativeAction(app.buttons["native.debt.payment.review"], in: app)
        XCTAssertTrue(reviewReady); guard reviewReady else { return }
        app.buttons["native.debt.payment.review"].tap()
        assertValue("native.debt.payment.review.remaining", includes: "€30.00", in: app)
        assertValue("native.debt.payment.review.cash", includes: "€430.00", in: app)
        let paymentReady = await waitForNativeAction(app.buttons["native.debt.payment.save"], in: app)
        XCTAssertTrue(paymentReady); guard paymentReady else { return }
        let review = XCTAttachment(screenshot: app.screenshot())
        review.name = "Debt repayment explicit original70 cash430 remaining30 EN"
        review.lifetime = .keepAlways; add(review)
        app.buttons["native.debt.payment.save"].tap()
        XCTAssertTrue(app.shellElement("native.debt.payment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.payment.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.capital, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.debt.remaining", includes: "€30.00", in: app)
        let settlements = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.settlement."))
        XCTAssertEqual(settlements.count, 1)
        let detail = XCTAttachment(screenshot: app.screenshot())
        detail.name = "Retained debt principal30 and one original70 settlement EN"
        detail.lifetime = .keepAlways; add(detail)
        shellTabButton(.overview, in: app).tap(); assertCash("€430.00", in: app, root: .overview)
    }

    private func assertValue(_ identifier: String, includes amount: String, in app: XCUIApplication) {
        let value = app.shellElement(identifier)
        XCTAssertTrue(value.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue((value.label + " " + (value.value as? String ?? "")).contains(amount))
    }

    private func assertCash(_ amount: String, in app: XCUIApplication, root: ShellRoot) {
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        if root == .overview { revealNativeOverview(account, in: app) }
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains(amount))
    }
}
