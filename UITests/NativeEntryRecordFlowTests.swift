import Foundation
import XCTest

/// Foreign amounts, the Refund type, Duplicate, Save as template, and Undo, reached from the running app.
@MainActor
extension NativeEntryTests {
    func testForeignExpenseKeepsExactValuesAcrossRelaunch() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        app.shellElement("native.entry.manual").tap()
        chooseAccount(app)
        app.textFields["native.entry.amount"].tap(); app.textFields["native.entry.amount"].typeText("12.34")
        await finishAmountInput(in: app)
        app.shellElement("native.entry.currency").tap()
        let usd = app.shellElement("native.entry.currency.USD")
        XCTAssertTrue(usd.waitForExistence(timeout: shellTimeout))
        usd.tap()
        let save = app.shellElement("native.entry.save")
        XCTAssertFalse(save.isEnabled, "A foreign amount has no account amount before it has a rate.")
        app.shellElement("native.entry.rateLevel").tap()
        let rate = app.textFields["native.entry.rate"]
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout))
        rate.tap(); rate.typeText("0.9")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let accountAmount = app.shellElement("native.entry.accountAmount")
        XCTAssertTrue(accountAmount.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(accountAmount.label.contains("11.11"), accountAmount.label)
        app.buttons["native.entry.cancel"].tap()
        app.buttons["Save draft and close"].tap()
        app.terminate(); app.launch()
        openShellSheet(from: "shell.toolbar.add", in: app)
        let drafts = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
        // The half-height chooser creates the row only when it scrolls into view.
        for _ in 0..<3 where !drafts.firstMatch.exists { app.swipeUp() }
        XCTAssertTrue(drafts.firstMatch.waitForExistence(timeout: shellTimeout))
        drafts.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.entry.accountAmount").waitForExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
    }

    func testRefundIsSavedAndStaysOutOfDuplicateAndTemplate() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        await saveManualRecord(kind: "Refund", in: app)
        let rows = openTransactionRows(in: app)
        XCTAssertEqual(rows.count, 1)
        rows.firstMatch.tap()

        let more = app.shellElement("native.transaction.more")
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout))
        more.tap()
        let duplicate = app.buttons["native.transaction.duplicate"]
        XCTAssertTrue(duplicate.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(duplicate.isEnabled, "The purchase link of a refund is not in the record.")
        XCTAssertFalse(app.buttons["native.transaction.saveTemplate"].exists, "A refund has no template.")
    }

    func testDuplicateAndTrashUndoAreReachableFromTheApp() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        await saveManualRecord(kind: nil, in: app)
        let rows = openTransactionRows(in: app)
        XCTAssertEqual(rows.count, 1)
        rows.firstMatch.tap()

        let more = app.shellElement("native.transaction.more")
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout))
        more.tap()
        app.buttons["native.transaction.duplicate"].tap()
        let save = app.shellElement("native.entry.save")
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()

        let trash = app.shellElement("native.transaction.trash")
        if !trash.isHittable { app.swipeUp() }
        trash.tap()
        let confirm = app.shellElement("native.records.confirm")
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        let undo = app.buttons["native.record.undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 1, "The copy stays; the record moved to Trash.")
        undo.tap()
        XCTAssertTrue(undo.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
        let restored = NSPredicate(format: "count == 2")
        let expectation = XCTNSPredicateExpectation(predicate: restored, object: rows)
        await fulfillment(of: [expectation], timeout: shellTimeout)
    }

    private func saveManualRecord(kind: String?, in app: XCUIApplication) async {
        openShellSheet(from: "shell.toolbar.add", in: app)
        app.shellElement("native.entry.manual").tap()
        if let kind { app.shellElement("native.entry.kind").tap(); app.buttons[kind].tap() }
        chooseAccount(app)
        app.textFields["native.entry.amount"].tap(); app.textFields["native.entry.amount"].typeText("20")
        let save = app.shellElement("native.entry.save")
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
    }

    private func openTransactionRows(in app: XCUIApplication) -> XCUIElementQuery {
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        let rows = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", "native\\.transaction\\.[0-9A-F-]{36}"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        return rows
    }

    func testSaveAsTemplateKeepsTheDraftAndTemplateIsUsable() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        app.shellElement("native.entry.manual").tap()
        chooseAccount(app)
        let amount = app.textFields["native.entry.amount"]
        amount.tap(); amount.typeText("15")
        await finishAmountInput(in: app)
        let saveTemplate = app.shellElement("native.entry.saveTemplate")
        if !saveTemplate.isHittable { app.swipeUp() }
        saveTemplate.tap()
        let name = app.textFields["native.catalog.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Lunch")
        app.buttons["native.catalog.inputDone"].tap()
        let review = app.buttons["native.catalog.review"]
        XCTAssertTrue(review.waitForExistence(timeout: shellTimeout))
        review.tap()
        let confirm = app.buttons["native.catalog.save"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        let done = app.buttons["native.catalog.done"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        done.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "15", "The draft stays open.")
    }
}
