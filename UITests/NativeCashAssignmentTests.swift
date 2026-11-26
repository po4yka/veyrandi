import XCTest

@MainActor
final class NativeCashAssignmentTests: XCTestCase {
    func testExplicitFirstPeriodAssignmentSurvivesRelaunchWithoutMovingCash() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Cash backing", opening: "500")
                .cashBudget("Food envelope", category: "Groceries"), ShellLaunch.english)
        let args = app.launchArguments
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(revealLazyRow(row, in: app)); row.tap()
        let detail = app.shellElement("native.budget.cash.detail")
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
        let categoryValue = app.shellElement("native.budget.cash.categoryValue")
        XCTAssertTrue(categoryValue.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(categoryValue.label.contains("Groceries"))
        let pool = app.shellElement("native.budget.cash.pool")
        XCTAssertTrue(pool.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(pool.label.contains("500.00"))
        let assign = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.assign."))
            .firstMatch
        XCTAssertTrue(revealLazyRow(assign, in: app))
        guard assign.exists else { return }
        assign.tap()
        app.shellElement("native.budget.cash.assignment.source").tap()
        app.buttons["Unassigned pool"].firstMatch.tap()
        let amount = app.textFields["native.budget.cash.assignment.amount"]
        lifeType("100", into: amount, in: app)
        let confirm = app.buttons["native.budget.cash.assignment.confirm"]
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady); guard confirmReady else { return }
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.assignment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.assignment.done"].tap()
        XCTAssertTrue(revealUpperRow(pool, in: app)); XCTAssertTrue(pool.label.contains("400.00"))
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        XCTAssertTrue(revealLazyRow(row, in: app)); row.tap()
        XCTAssertTrue(revealUpperRow(pool, in: app)); XCTAssertTrue(pool.label.contains("400.00"))
        let assigned = app.shellElement("native.budget.cash.period.assigned.0")
        XCTAssertTrue(revealLazyRow(assigned, in: app))
        XCTAssertTrue(assigned.label.contains("100.00"))
        shellTabButton(.overview, in: app).tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("500.00"))
    }
}
