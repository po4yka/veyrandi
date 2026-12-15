import XCTest

@MainActor
final class NativeRepeatingPaymentTests: XCTestCase {
    func testChangingCurrencyKeepsSeparateDraftsAndCancelProtectsEdits() {
        let book = NativeTestBook(currency: "EUR").account("Euro").account("Lari", currency: "GEL")
        let app = launchPreparedShell(book, ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        revealRootMoreItem("native.repeating.new", in: app).tap()
        let account = app.shellElement("native.repeating.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        app.buttons["Euro · EUR"].firstMatch.tap()
        let amount = app.textFields["native.repeating.amount"]
        amount.tap()
        amount.typeText("8")
        account.tap()
        app.buttons["Lari · GEL"].firstMatch.tap()
        XCTAssertNotEqual(amount.value as? String, "8")
        account.tap()
        app.buttons["Euro · EUR"].firstMatch.tap()
        XCTAssertTrue(waitForShell(amount, property: "value", equals: "8"))
        app.buttons["Cancel"].firstMatch.tap()
        let keep = app.buttons["Keep editing"]
        XCTAssertTrue(keep.waitForExistence(timeout: shellTimeout))
        keep.tap()
        XCTAssertEqual(amount.value as? String, "8")
        app.buttons["Cancel"].firstMatch.tap()
        app.buttons["Discard changes"].tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: shellTimeout))
    }

    func testRuleAndOccurrenceActionsSurviveRelaunch() async {
        let book = NativeTestBook(currency: "EUR").account("Source", opening: "1000")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let args = app.launchArguments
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

        XCTAssertTrue(app.buttons["native.occurrence.postpone"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.postpone"].tap()
        XCTAssertTrue(app.buttons["native.occurrence.postpone.tomorrow"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.postpone.tomorrow"].tap()
        XCTAssertTrue(app.buttons["native.occurrence.back"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.back"].tap()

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

    func testARepeatingIncomeIsPlannedWithAPlusAndApproved() async {
        let book = NativeTestBook(currency: "EUR").account("Source", opening: "1000")
        let app = launchPreparedShell(book, ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        revealRootMoreItem("native.repeating.new", in: app).tap()
        let direction = app.segmentedControls["native.repeating.direction"]
        XCTAssertTrue(direction.waitForExistence(timeout: shellTimeout))
        direction.buttons["Income"].tap()
        XCTAssertTrue(app.staticTexts["New repeating income"].waitForExistence(timeout: shellTimeout))
        let name = app.textFields["native.repeating.name"]
        name.tap(); name.typeText("Salary")
        let amount = app.textFields["native.repeating.amount"]
        amount.tap(); amount.typeText("2000")
        app.buttons["native.repeating.save"].tap()

        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.repeating.row."))
            .firstMatch
        scrollTo(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Salary"), row.label)
        row.tap()
        let occurrence = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.occurrence.row.")
        ).firstMatch
        XCTAssertTrue(occurrence.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(occurrence.label.contains("+€2,000.00"), occurrence.label)
        occurrence.tap()
        XCTAssertTrue(app.navigationBars["Planned income"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.approve"].tap()
        let confirm = app.buttons["native.occurrence.approve.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Approved"].waitForExistence(timeout: shellTimeout))
    }

    func testPauseResumeAndEndKeepThePlanStateAcrossARelaunch() async {
        let book = NativeTestBook(currency: "EUR").account("Source", opening: "1000")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let args = app.launchArguments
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

    func testUndoAfterApproveReturnsThePendingPayment() async {
        let book = NativeTestBook(currency: "EUR").account("Source", opening: "1000")
        let app = launchPreparedShell(book, ShellLaunch.english)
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

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<6 { guard !element.exists || !element.isHittable else { break }; app.swipeUp() }
    }
}
