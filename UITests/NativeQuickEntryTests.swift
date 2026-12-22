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

    func testAddOpensTheFormFirstWithOneLeadingEdge() {
        let book = NativeTestBook(currency: "EUR").account("Cash").category("Food").category("Travel")
        let app = launchPreparedShell(book, ShellLaunch.english)
        app.shellElement("shell.toolbar.add").tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.chooser").exists)
        XCTAssertTrue(app.navigationBars["New record"].exists)
        XCTAssertFalse(app.navigationBars["New record"].buttons["Add"].exists)
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        amount.typeText("12")
        XCTAssertEqual(amount.value as? String, "12")

        let edge = amount.frame.minX
        let chip = app.buttons["native.entry.categoryChip.Food"]
        XCTAssertEqual(chip.frame.minX, edge, accuracy: 1)
        for identifier in ["native.entry.payee", "native.entry.account"] {
            let row = app.shellElement(identifier), label = row.staticTexts.firstMatch
            XCTAssertEqual((label.exists ? label : row).frame.minX, edge, accuracy: 1, identifier)
        }
        XCTAssertGreaterThanOrEqual(chip.frame.height, 44)
        XCTAssertTrue(app.shellElement("native.entry.space").exists)
        capture(app, name: "Entry form first content EN")

        app.buttons["native.entry.method"].tap()
        app.buttons["Discard draft"].tap()
        let manual = app.buttons["native.entry.manual"]
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        manual.tap()
        XCTAssertTrue(app.textFields["native.entry.amount"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.entry.chooser").waitForNonExistence(timeout: shellTimeout))
    }
}
