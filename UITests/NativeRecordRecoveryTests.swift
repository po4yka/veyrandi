import XCTest

/// Actual local record effects survive relaunch and grouped recovery without duplicate fees.
@MainActor
final class NativeRecordRecoveryTests: XCTestCase {
    func testReviewedTrashAndRestoreSurviveRelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createExpense(app)
        app.shellRootControl(.transactions).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        let trash = app.buttons["native.transaction.trash"]
        XCTAssertTrue(trash.waitForExistence(timeout: shellTimeout))
        guard trash.exists else { return }
        trash.tap()
        let confirmTrash = app.buttons["native.records.confirm"]
        XCTAssertTrue(confirmTrash.waitForExistence(timeout: shellTimeout))
        confirmTrash.tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(row.exists)
        app.terminate()
        _ = launchShell(args)
        app.shellRootControl(.transactions).tap()
        app.buttons["native.transactions.trash"].tap()
        let removed = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.trash.group."))
            .firstMatch
        XCTAssertTrue(removed.waitForExistence(timeout: shellTimeout))
        removed.tap()
        app.buttons["native.trash.restore"].tap()
        let confirmRestore = app.buttons["native.records.confirm"]
        XCTAssertTrue(confirmRestore.waitForExistence(timeout: shellTimeout))
        confirmRestore.tap()
        XCTAssertTrue(removed.waitForNonExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        app.terminate()
        _ = launchShell(args)
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
                .count, 1)
    }

    private func createExpense(_ app: XCUIApplication) async {
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Recovery source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap(); opening.typeText("100")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.buttons["native.entry.manual"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.manual"].tap()
        app.shellElement("native.entry.account").tap()
        app.buttons["Recovery source · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        XCTAssertEqual(amount.value as? String, "12.50")
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let entrySave = app.shellElement("native.entry.save")
        let entryReady = await waitForNativeAction(entrySave, in: app)
        XCTAssertTrue(entryReady)
        entrySave.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
    }
}
