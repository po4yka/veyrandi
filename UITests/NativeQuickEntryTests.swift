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

    func testExpenseShowsWhatIsLeftInTheBudgetWhileTyping() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Cash", opening: "500"), ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        revealRootMoreItem("native.budget.new", in: app).tap()
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Month")
        await selectNativeBudgetEuro(after: name, raw: "Month", in: app)
        let limit = app.textFields["native.budget.limit"]
        limit.tap(); limit.typeText("80")
        await completeNativeBudgetInput(limit, raw: "80", in: app, numeric: true)
        app.buttons["native.budget.save"].tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForNonExistence(timeout: shellTimeout))
        shellTabButton(.overview, in: app).tap()

        app.shellElement("shell.toolbar.add").tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        let line = app.staticTexts["native.entry.budgetLeft"]
        XCTAssertFalse(line.exists)
        amount.typeText("12")
        await expect(line, toContain: "68")
        XCTAssertTrue(line.label.contains("left until"), line.label)
        capture(app, name: "Entry budget left EN")
        amount.typeText("0")
        await expect(line, toContain: "40")
        XCTAssertTrue(line.label.contains("over the budget"), line.label)
        app.buttons["Income"].tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: shellTimeout))
    }

    private func expect(_ line: XCUIElement, toContain text: String) async {
        let match = NSPredicate(format: "exists == true AND label CONTAINS %@", text)
        await fulfillment(of: [expectation(for: match, evaluatedWith: line)], timeout: shellTimeout)
    }
}
