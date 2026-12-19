import Foundation
import XCTest

extension NativeEntryTests {
    func testAFirstExpenseTakesAStarterCategoryAndTheRowOpensTransactions() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.typeText("12")
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Entry source"))
        let groceries = app.buttons["native.entry.categoryChip.Groceries"]
        XCTAssertTrue(groceries.waitForExistence(timeout: shellTimeout))
        groceries.tap()
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        let notice = app.shellElement("native.record.notice")
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout))
        let row = NSPredicate(format: "label CONTAINS %@", "Groceries")
        await fulfillment(of: [expectation(for: row, evaluatedWith: notice)], timeout: shellTimeout)
        capture(app, name: "Native saved record row EN")
        notice.tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        let message = NSPredicate(format: "NOT (label CONTAINS %@)", "Groceries")
        await fulfillment(of: [expectation(for: message, evaluatedWith: notice)], timeout: shellTimeout)
        app.buttons["native.record.undo"].tap()
        XCTAssertTrue(
            app.shellElement("native.record.notice").label.contains("Moved to Trash")
                || app.staticTexts["Moved to Trash"].waitForExistence(timeout: shellTimeout))
    }
}
