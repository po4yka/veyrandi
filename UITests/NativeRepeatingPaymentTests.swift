import XCTest

@MainActor
final class NativeRepeatingPaymentTests: XCTestCase {
    /// Creates a rule on today's date, then uses each occurrence action and proves relaunch.
    func testRuleAndOccurrenceActionsSurviveRelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createAccount(app)
        shellTabButton(.planning, in: app).tap()

        let new = revealRootMoreItem("native.repeating.new", in: app)
        new.tap()
        let name = app.textFields["native.repeating.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Rent 900")
        let amount = app.textFields["native.repeating.amount"]
        amount.tap(); amount.typeText("100")
        app.buttons["native.repeating.save"].tap()

        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.repeating.row."))
        let row = rows.firstMatch
        scrollTo(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Rent 900"), row.label)

        // Skip and Restore on the first payment. The payment is due today, so Approve is on offer.
        row.tap()
        XCTAssertTrue(app.shellElement("native.repeating.sheet").waitForExistence(timeout: shellTimeout))
        let occurrences = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.occurrence.row."))
        XCTAssertTrue(occurrences.firstMatch.waitForExistence(timeout: shellTimeout))
        occurrences.firstMatch.tap()
        XCTAssertTrue(app.buttons["native.occurrence.skip"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.skip"].tap()
        XCTAssertTrue(app.buttons["native.occurrence.restore"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Skipped"].exists)
        app.buttons["native.occurrence.restore"].tap()

        // Postpone by a day, then go back.
        XCTAssertTrue(app.buttons["native.occurrence.postpone"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.postpone"].tap()
        XCTAssertTrue(app.buttons["native.occurrence.postpone.tomorrow"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.postpone.tomorrow"].tap()
        XCTAssertTrue(app.buttons["native.occurrence.back"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.back"].tap()

        // Approve saves one record.
        XCTAssertTrue(app.buttons["native.occurrence.approve"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.approve"].tap()
        let confirm = app.buttons["native.occurrence.approve.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Approved"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.occurrence.approve"].exists)

        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        scrollTo(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        XCTAssertTrue(occurrences.firstMatch.waitForExistence(timeout: shellTimeout))
        occurrences.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Approved"].waitForExistence(timeout: shellTimeout))

        // Record early uses the amount that the form fills in, and pays the next payment.
        app.navigationBars.buttons.firstMatch.tap()
        let next = occurrences.element(boundBy: 1)
        XCTAssertTrue(next.waitForExistence(timeout: shellTimeout))
        next.tap()
        XCTAssertTrue(app.buttons["native.occurrence.record"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.record"].tap()
        let saveRecord = app.buttons["native.occurrence.level.save"]
        XCTAssertTrue(saveRecord.waitForExistence(timeout: shellTimeout))
        saveRecord.tap()
        XCTAssertTrue(app.staticTexts["Paid"].waitForExistence(timeout: shellTimeout))
    }

    /// Pause, Resume and End change the plan state, keep it across a relaunch, and move no cash.
    func testPauseResumeAndEndKeepThePlanStateAcrossARelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createAccount(app)
        shellTabButton(.planning, in: app).tap()
        let new = revealRootMoreItem("native.repeating.new", in: app)
        new.tap()
        let name = app.textFields["native.repeating.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Gym")
        let amount = app.textFields["native.repeating.amount"]
        amount.tap(); amount.typeText("30")
        app.buttons["native.repeating.save"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.repeating.row."))
            .firstMatch
        let state = app.staticTexts["native.repeating.state"]

        openRule(row, in: app)
        XCTAssertTrue(state.label.contains("Active"), state.label)
        level("native.repeating.pause", in: app)
        waitState(state, "Paused since")
        XCTAssertTrue(app.buttons["native.repeating.resume"].exists)
        XCTAssertFalse(app.buttons["native.repeating.pause"].exists)

        relaunch(app, args: args); openRule(row, in: app)
        waitState(state, "Paused since")
        app.buttons["native.repeating.resume"].tap()
        waitState(state, "Active")
        // End after today's first payment leaves one payment, so the rule reads as a planned payment.
        level("native.repeating.end", in: app)
        assertEndedOnFirstPayment(in: app)

        relaunch(app, args: args); openRule(row, in: app)
        assertEndedOnFirstPayment(in: app)
        app.buttons["native.repeating.done"].tap()
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("1,000.00"), "Pause, Resume and End move no cash: \(account.label).")
    }

    /// Approve shows the undo banner. Undo removes the record, and the payment is pending again.
    func testUndoAfterApproveReturnsThePendingPayment() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createAccount(app)
        shellTabButton(.planning, in: app).tap()
        let new = revealRootMoreItem("native.repeating.new", in: app)
        new.tap()
        let name = app.textFields["native.repeating.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Rent")
        let amount = app.textFields["native.repeating.amount"]
        amount.tap(); amount.typeText("40")
        app.buttons["native.repeating.save"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.repeating.row."))
            .firstMatch
        openRule(row, in: app)
        let payment = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.occurrence.row."))
            .firstMatch
        XCTAssertTrue(payment.waitForExistence(timeout: shellTimeout))
        payment.tap()

        let approve = app.buttons["native.occurrence.approve"]
        XCTAssertTrue(approve.waitForExistence(timeout: shellTimeout))
        approve.tap()
        let confirm = app.buttons["native.occurrence.approve.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Approved"].waitForExistence(timeout: shellTimeout))
        let notice = app.staticTexts["native.record.notice"].firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout), "Approve must show the undo banner.")
        XCTAssertEqual(notice.label, "Payment approved")
        XCTAssertTrue(app.buttons["native.record.notice.close"].firstMatch.exists)

        // The stack under the sheet shows the same banner; the copy in the sheet is the one that a tap can reach.
        let banners = app.buttons.matching(identifier: "native.record.undo").allElementsBoundByIndex
        let undo = banners.first(where: \.isHittable)
        XCTAssertNotNil(undo, "Undo must be reachable in the sheet.")
        undo?.tap()
        XCTAssertTrue(approve.waitForExistence(timeout: shellTimeout), "The payment must be pending again.")
        XCTAssertFalse(app.staticTexts["Approved"].exists)
        XCTAssertTrue(notice.waitForNonExistence(timeout: shellTimeout), "A done Undo closes the banner.")

        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["native.repeating.done"].tap()
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("1,000.00"), "Undo must return the balance: \(account.label).")
    }

    private func openRule(_ row: XCUIElement, in app: XCUIApplication) {
        scrollTo(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        XCTAssertTrue(app.shellElement("native.repeating.sheet").waitForExistence(timeout: shellTimeout))
    }

    private func level(_ button: String, in app: XCUIApplication) {
        let action = app.buttons[button]
        scrollTo(action, in: app)
        XCTAssertTrue(action.waitForExistence(timeout: shellTimeout)); action.tap()
        let save = app.buttons["native.repeating.level.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout)); save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: shellTimeout), "\(button) must save.")
    }

    private func assertEndedOnFirstPayment(in app: XCUIApplication) {
        XCTAssertTrue(app.navigationBars["Planned payment"].waitForExistence(timeout: shellTimeout))
        let payments = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.occurrence.row."))
        XCTAssertEqual(payments.count, 1, "End keeps only the first payment.")
        for id in ["native.repeating.pause", "native.repeating.resume", "native.repeating.end"] {
            XCTAssertFalse(app.buttons[id].exists, "An ended rule offers no \(id).")
        }
    }

    private func waitState(_ state: XCUIElement, _ text: String) {
        XCTAssertTrue(state.waitForExistence(timeout: shellTimeout), "The rule must show its state.")
        let match = NSPredicate(format: "label CONTAINS %@", text)
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: match, object: state)], timeout: shellTimeout),
            .completed, "The state must contain \(text). Label: \(state.label).")
    }

    private func relaunch(_ app: XCUIApplication, args: [String]) {
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
    }

    private func createAccount(_ app: XCUIApplication) async {
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap(); guard waitForNativeKeyboard(in: app) else { return }; opening.typeText("1000")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }
        save.tap()
        XCTAssertTrue(app.buttons["shell.toolbar.add"].waitForExistence(timeout: shellTimeout))
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<6 where !element.exists || !element.isHittable { app.swipeUp() }
    }
}
