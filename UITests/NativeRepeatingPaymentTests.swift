import XCTest

@MainActor
final class NativeRepeatingPaymentTests: XCTestCase {
    /// Creates a rule on today's date, then uses each occurrence action and proves relaunch.
    func testRuleAndOccurrenceActionsSurviveRelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createAccount(app)
        shellTabButton(.planning, in: app).tap()

        let new = app.buttons["native.repeating.new"]
        scrollTo(new, in: app)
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
