import XCTest

@MainActor
extension NativeRecordPageTests {
    func testSplitPartMovesMoneyToAnotherAccount() async {
        let app = launchShell(args)
        await createAccount(app)
        await createSecondAccount("Savings", in: app)
        await createExpense("60", in: app)
        openFirstRecord(app)
        openMore(app, action: "native.transaction.split.open")
        let first = app.textFields["native.record.split.amount.0"]
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        first.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        first.typeText("35")
        closeKeyboard(app)
        let remainder = app.buttons["native.record.split.remainder.1"]
        scrollTo(remainder, in: app)
        remainder.tap()
        let use = app.buttons["native.record.split.category.1"]
        scrollTo(use, in: app)
        use.tap()
        let transfer = app.buttons["Transfer to Savings · EUR"].firstMatch
        XCTAssertTrue(transfer.waitForExistence(timeout: shellTimeout))
        transfer.tap()
        XCTAssertTrue(use.label.contains("Savings"), use.label)
        app.buttons["native.record.split.confirm"].tap()
        XCTAssertTrue(app.staticTexts["Parts"].waitForExistence(timeout: shellTimeout))
        let part = app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", "Transfer to Savings · EUR", "€25.00")
        ).firstMatch
        XCTAssertTrue(part.waitForExistence(timeout: shellTimeout))
        attach(app, "Split with a transfer part")
    }

    func testRefundOfASplitPurchaseStartsWithItsShares() async {
        let app = launchShell(args)
        await createAccount(app)
        await createExpense("60", in: app)
        openFirstRecord(app)
        openMore(app, action: "native.transaction.split.open")
        let first = app.textFields["native.record.split.amount.0"]
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        first.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        first.typeText("45")
        closeKeyboard(app)
        let remainder = app.buttons["native.record.split.remainder.1"]
        scrollTo(remainder, in: app)
        remainder.tap()
        app.buttons["native.record.split.confirm"].tap()
        XCTAssertTrue(app.staticTexts["Parts"].waitForExistence(timeout: shellTimeout))
        openMore(app, action: "native.transaction.refund")
        let amount = app.textFields["native.record.linked.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        amount.press(forDuration: 1.1)
        if app.menuItems["Select All"].waitForExistence(timeout: 2) { app.menuItems["Select All"].tap() }
        amount.typeText("20")
        closeKeyboard(app)
        let shares = [app.buttons["native.record.refund.share.0"], app.buttons["native.record.refund.share.1"]]
        scrollTo(shares[1], in: app)
        XCTAssertTrue(shares[0].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(shares[0].label.contains("€15.00"), shares[0].label)
        XCTAssertTrue(shares[1].label.contains("€5.00"), shares[1].label)
        attach(app, "Refund shares of a split purchase")
        app.buttons["native.record.linked.save"].tap()
        let net = app.shellElement("native.transaction.refundNet")
        XCTAssertTrue(net.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(net.label.contains("€40.00"), net.label)
    }

    func testForeignRefundMovesTheCreditedAmount() async {
        let app = launchShell(args)
        await createAccount(app)
        await createExpense("100", in: app, currency: "USD", rate: "0.5")
        openFirstRecord(app)
        openMore(app, action: "native.transaction.refund")
        let credited = app.textFields["native.record.refund.credited"]
        XCTAssertTrue(credited.waitForExistence(timeout: shellTimeout))
        credited.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        credited.typeText("45.80")
        let loss = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Loss from the rate"))
            .firstMatch
        XCTAssertTrue(loss.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(loss.label.contains("4.20"), loss.label)
        attach(app, "Refund of a foreign purchase")
        app.buttons["native.record.linked.save"].tap()
        XCTAssertTrue(app.shellElement("native.transaction.refundNet").waitForExistence(timeout: shellTimeout))
        app.shellRootControl(.overview).tap()
        let balance = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "495.80")).firstMatch
        for _ in 0..<4 where !balance.exists { app.swipeUp() }
        XCTAssertTrue(balance.waitForExistence(timeout: shellTimeout))
    }

    private func closeKeyboard(_ app: XCUIApplication) {
        let done = app.toolbars.buttons["Done"].firstMatch
        if done.exists, done.isHittable { done.tap() }
        _ = app.keyboards.firstMatch.waitForNonExistence(timeout: 3)
    }
}
