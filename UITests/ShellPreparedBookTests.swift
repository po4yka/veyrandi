import XCTest

@MainActor
final class ShellPreparedBookTests: XCTestCase {
    func testPreparedBookOpensWithItsAccountsAndRecordAndIsSeededOnce() {
        let book = NativeTestBook(currency: "EUR")
            .account("Everyday", opening: "1200")
            .account("Savings", opening: "500", type: "savings")
            .category("Groceries")
            .expense("12.50", account: "Everyday", category: "Groceries", note: "Market")
        let store = UUID().uuidString
        var app = launchPreparedShell(book, store: store, ShellLaunch.english)
        assertAccounts(in: app)
        assertRecord(in: app)

        app.terminate()
        app = launchPreparedShell(book, store: store, ShellLaunch.english)
        assertAccounts(in: app)
        assertRecord(in: app)
    }

    func testPreparedOwnersShowOnTheirRoots() {
        let book = NativeTestBook(currency: "EUR")
            .account("Investment cash", opening: "500", type: "cash")
            .account("Record source", opening: "1000")
            .expense("100", account: "Record source", currency: "USD", rate: "0.5")
            .category("Groceries")
            .tag("Work")
            .goal("Trip", target: "300")
            .cashBudget("Food envelope", category: "Groceries")
            .debt("Personal loan", principal: "100")
            .holding("Editable asset")
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.planning, in: app)
        assertShown(["Trip", "Food envelope"], in: app)
        selectShellRoot(.capital, in: app)
        assertShown(["Investment cash", "Personal loan", "Editable asset"], in: app)
        let converted = app.buttons.matching(
            NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "Record source", "€950.00")
        ).firstMatch
        XCTAssertTrue(
            revealLazyRow(converted, in: app),
            "100 USD at 0.5 EUR for each USD must leave €950.00 of €1,000.00.")
    }

    private func assertShown(_ names: [String], in app: XCUIApplication, line: UInt = #line) {
        for name in names {
            let element = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
            XCTAssertTrue(revealLazyRow(element, in: app), "The prepared item \(name) must show.", line: line)
        }
    }

    private func assertAccounts(in app: XCUIApplication, line: UInt = #line) {
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        revealNativeOverview(rows.firstMatch, in: app, line: line)
        XCTAssertEqual(rows.count, 2, "The book must hold exactly its two prepared accounts.", line: line)
        let labels = rows.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(
            labels.contains { $0.contains("Everyday") && $0.contains("€1,187.50") },
            "The expense must lower the opening balance once: \(labels)", line: line)
        XCTAssertTrue(
            labels.contains { $0.contains("Savings") && $0.contains("€500.00") },
            "The second account must keep its opening balance: \(labels)", line: line)
    }

    private func assertRecord(in app: XCUIApplication, line: UInt = #line) {
        selectShellRoot(.transactions, in: app)
        let records = app.buttons.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND label CONTAINS %@ AND label CONTAINS %@",
                "native.transaction.", "Groceries", "12.50"))
        XCTAssertTrue(
            records.firstMatch.waitForExistence(timeout: shellTimeout),
            "The prepared expense must show with its category.", line: line)
        XCTAssertEqual(records.count, 1, "The prepared expense must be saved once.", line: line)
        selectShellRoot(.overview, in: app)
    }
}
