import XCTest

@MainActor
final class NativeEmptyMonthTests: XCTestCase {
    func testFirstRecordReplacesTheEmptyMonthOfANewBook() async {
        let app = launchPreparedShell(.shellFixture, ShellLaunch.english)
        selectShellRoot(.transactions, in: app)
        let add = app.buttons["native.transactions.empty.add"]
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout), "An empty month must offer Add in place.")
        XCTAssertTrue(app.staticTexts["No records yet"].exists, "A new book must say that it has no record.")
        XCTAssertTrue(app.buttons["native.transactions.empty.import"].exists)
        XCTAssertFalse(app.buttons["native.transactions.empty.nearest"].exists, "A new book has no month to go to.")
        let line = app.shellElement("native.transactions.dayLine")
        XCTAssertEqual(line.value as? String, "0 days with records")
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        let detail = app.shellElement("native.transaction.detail")
        let window = app.windows.firstMatch.frame
        XCTAssertEqual(add.frame.midX, window.midX, accuracy: 2, "The empty month must fill the window.")
        XCTAssertGreaterThan(line.frame.width, window.width * 0.7, "The line must use the width of the page.")

        add.tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        amount.typeText("12.50")
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()

        XCTAssertTrue(add.waitForNonExistence(timeout: shellTimeout), "The first record must replace the empty month.")
        let row = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", #"native\.transaction\.[0-9A-Fa-f-]{36}"#)
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        let marked = app.buttons["native.transactions.dayLine"]
        XCTAssertTrue(marked.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(marked.value as? String, "1 day with records")
        XCTAssertEqual(
            detail.waitForExistence(timeout: isPad ? shellTimeout : 0), isPad,
            "The first record must open in the pane of an iPad and stay in the list of an iPhone.")
    }

    func testEmptyMonthOpensTheNearestMonthWithRecords() {
        let book = NativeTestBook(currency: "EUR").account("Cash", opening: "100")
            .expense("3.00", account: "Cash", daysAgo: 45)
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.transactions, in: app)
        let nearest = app.buttons["native.transactions.empty.nearest"]
        XCTAssertTrue(nearest.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(nearest.label.hasSuffix("1 record"), nearest.label)
        let empty = app.buttons["native.transactions.month"].value as? String ?? ""
        let month = nearest.label.components(separatedBy: " · ").first ?? ""
        nearest.tap()
        XCTAssertTrue(nearest.waitForNonExistence(timeout: shellTimeout))
        let selected = app.buttons["native.transactions.month"].value as? String ?? ""
        XCTAssertTrue(selected.hasPrefix(month.prefix(3)) && selected.hasSuffix(month.suffix(4)), selected)
        XCTAssertTrue(app.buttons["native.transactions.dayLine"].waitForExistence(timeout: shellTimeout))

        let months = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'native.transactions.month.'"))
        months.matching(
            NSPredicate(
                format: "label BEGINSWITH %@ AND label CONTAINS %@", String(empty.prefix(3)), String(empty.suffix(4)))
        ).firstMatch.tap()
        XCTAssertTrue(nearest.waitForExistence(timeout: shellTimeout), "The empty month must show its own page again.")
        XCTAssertFalse(app.shellElement("native.transaction.detail").exists, "An empty month has no record to show.")
        XCTAssertEqual(
            nearest.frame.midX, app.windows.firstMatch.frame.midX, accuracy: 2, "The empty month must fill the window.")
    }
}
