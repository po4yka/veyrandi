import XCTest

@MainActor
final class NativeDebtPrivacyTests: XCTestCase {
    func testHiddenOrdinaryRepaymentRequiresNeutralConfirmation() async {
        await assertHiddenReview(principal: "70", expectedCash: "430.00")
    }
    func testHiddenExcessRepaymentRequiresTheSameNeutralConfirmation() async {
        await assertHiddenReview(principal: "120", expectedCash: "380.00")
    }
    private func assertHiddenReview(principal: String, expectedCash: String) async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await setup(app)
        shellTabButton(.overview, in: app).tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hidden = app.switches["shell.settings.amounts"]
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout)); setShellSwitch(hidden, to: "1")
        XCTAssertEqual(hidden.value as? String, "1"); app.buttons["shell.sheet.close"].tap()
        shellTabButton(.capital, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        app.buttons["native.debt.repay"].tap()
        app.shellElement("native.debt.payment.account").tap(); app.buttons["Account 1 · EUR"].firstMatch.tap()
        let amount = app.textFields["native.debt.payment.principal"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); amount.typeText(principal)
        let ready = await waitForNativeAction(app.buttons["native.debt.payment.review"], in: app)
        XCTAssertTrue(ready); guard ready else { return }; app.buttons["native.debt.payment.review"].tap()
        let affirmation = app.switches["native.debt.payment.confirmation"]
        let form = app.collectionViews["native.debt.payment.form"]
        let save = app.buttons["native.debt.payment.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        for _ in 0..<8 {
            let viewport = CGRect(
                x: form.frame.minX, y: form.frame.minY, width: form.frame.width,
                height: max(0, min(form.frame.maxY, save.frame.minY) - form.frame.minY))
            if affirmation.exists && viewport.contains(affirmation.frame) { break }
            form.swipeUp()
        }
        let viewport = CGRect(
            x: form.frame.minX, y: form.frame.minY, width: form.frame.width,
            height: max(0, min(form.frame.maxY, save.frame.minY) - form.frame.minY))
        XCTAssertTrue(affirmation.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(viewport.contains(affirmation.frame), "Confirmation must be fully above the fixed Save bar.")
        XCTAssertEqual(affirmation.label, "Confirm reviewed repayment")
        XCTAssertFalse(app.staticTexts["Confirm overpayment credit"].exists)
        XCTAssertFalse(save.isEnabled)
        let image = XCTAttachment(screenshot: app.screenshot()); image.name = "Uniform hidden repayment affirmation"
        image.lifetime = .keepAlways; add(image)
        let accessibility = XCTAttachment(string: app.debugDescription)
        accessibility.name = "Hidden repayment controls"; accessibility.lifetime = .keepAlways; add(accessibility)
        setShellSwitch(affirmation, to: "1"); XCTAssertEqual(affirmation.value as? String, "1")
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }; save.tap()
        XCTAssertTrue(app.shellElement("native.debt.payment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.payment.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.overview, in: app).tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(hidden.value as? String, "0"); app.buttons["shell.sheet.close"].tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains(expectedCash))
        shellTabButton(.capital, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let settlements = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.settlement."))
        XCTAssertEqual(settlements.count, 1)
    }
    private func setup(_ app: XCUIApplication) async {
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
        let ownerReady = await waitForNativeAction(app.buttons["native.debt.save"], in: app)
        XCTAssertTrue(ownerReady); guard ownerReady else { return }
        app.buttons["native.debt.save"].tap()
        XCTAssertTrue(app.shellElement("native.debt.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.done"].tap()
    }
}
