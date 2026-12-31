import XCTest

extension NativeOverviewTests {
    func checkLeftForEachDayAndMonthShadow(_ app: XCUIApplication, comparing amount: String) {
        let left = app.buttons["native.overview.left"]
        XCTAssertTrue(left.label.hasPrefix("Over in the budget"), left.label)
        XCTAssertFalse(left.label.contains(" a day"), "An overspent budget has no amount for each day: \(left.label)")
        let change = app.shellElement("native.overview.month.shadow")
        XCTAssertTrue(change.waitForExistence(timeout: shellTimeout), "The example compares with August.")
        XCTAssertTrue(change.label.contains(amount), change.label)
        reveal(change, in: app)
        change.tap()
        let shown = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "On"), object: change)
        XCTAssertEqual(XCTWaiter().wait(for: [shown], timeout: shellTimeout), .completed, "A tap shows the shadow.")
        let chart = app.shellElement("native.overview.dailyChart")
        let seen = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: chart)
        XCTAssertEqual(XCTWaiter().wait(for: [seen], timeout: shellTimeout), .completed, "The tap shows the chart.")
        capture(app, name: "Overview last month as a shadow")
        XCTAssertTrue(app.buttons["native.overview.month.change"].exists, "The largest change opens the comparison.")
    }
}
