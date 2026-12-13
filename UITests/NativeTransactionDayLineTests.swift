import XCTest

@MainActor
final class NativeTransactionDayLineTests: XCTestCase {
    func testSingleDayKeepsItsDateAndFilterReachable() {
        let book = NativeTestBook(currency: "EUR").account("Cash", opening: "100")
            .category("Cafe").expense("3.00", account: "Cash", category: "Cafe")
            .expense("4.50", account: "Cash", category: "Cafe")
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.transactions, in: app)
        let line = app.buttons["native.transactions.dayLine"]
        XCTAssertTrue(line.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(line.value as? String, "1 day with records")
        let day = app.shellElement("native.transactions.token.day")
        XCTAssertFalse(day.exists)
        line.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)).tap()
        XCTAssertTrue(day.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue((line.value as? String ?? "").contains("2 records"))
        XCTAssertTrue((line.value as? String ?? "").contains("Expense"))
        line.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).tap()
        XCTAssertTrue(day.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(line.value as? String, "1 day with records")
    }

    func testTapOnDayFiltersListAndSecondTapRemovesFilter() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        selectShellRoot(.transactions, in: app)
        let line = app.shellElement("native.transactions.dayLine")
        XCTAssertTrue(line.waitForExistence(timeout: shellTimeout), "The day line must show below the period row.")
        XCTAssertEqual(line.label, "Days of the period")
        let rest = line.value as? String ?? ""
        XCTAssertTrue(rest.hasSuffix("days with records"), "The value at rest must count the days: \(rest)")
        XCTAssertFalse(rest.hasPrefix("0 "), "The example month must have days with records: \(rest)")
        XCTContext.runActivity(named: "Day line value at rest: \(rest)") { _ in }
        let token = app.shellElement("native.transactions.token.day")
        XCTAssertFalse(token.exists, "No day filter must be set before a tap.")
        let summary = app.shellElement("native.transactions.summary")
        XCTAssertTrue(summary.waitForExistence(timeout: shellTimeout), "The summary must show the month.")
        let month = summary.value as? String
        let frame = line.frame

        let place = line.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5))
        place.tap()
        XCTAssertTrue(token.waitForExistence(timeout: shellTimeout), "A tap on a day must set the day filter.")
        let chosen = NSPredicate(format: "value CONTAINS %@ AND value CONTAINS %@", "record", "Expense")
        expectation(for: chosen, evaluatedWith: line)
        waitForExpectations(timeout: shellTimeout)
        let selected = line.value as? String ?? ""
        XCTAssertFalse(selected.contains("nan"), "The spoken value must have real amounts: \(selected)")
        XCTContext.runActivity(named: "Day line value of the selected day: \(selected)") { _ in }
        XCTAssertTrue(line.isHittable, "The day line must stay on the screen after a tap.")
        XCTAssertEqual(line.frame, frame, "The day line must stay in its place: the list must not scroll.")
        XCTAssertTrue(summary.waitForExistence(timeout: shellTimeout), "The summary must show the selected day.")
        XCTAssertNotEqual(summary.value as? String, month, "The summary must change to the selected day.")

        place.tap()
        XCTAssertTrue(waitForShell(line, property: "value", equals: rest), "A second tap must remove the selection.")
        XCTAssertFalse(token.exists, "A second tap must remove the day filter.")
        XCTAssertTrue(waitForShell(summary, property: "value", equals: month ?? ""), "The month must show again.")
    }
}
