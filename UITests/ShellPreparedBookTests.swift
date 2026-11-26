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
