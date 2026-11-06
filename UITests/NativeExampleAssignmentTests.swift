import XCTest

/// Cash assignment on the example book, which has a fixed day. A reviewed assignment must save on that day, not on
/// the day of the device clock.
@MainActor
final class NativeExampleAssignmentTests: XCTestCase {
    func testGoalAssignmentSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        selectShellRoot(.planning, in: app)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.goal.row.", "Emergency fund")
        ).firstMatch
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
        let assign = app.buttons["native.goal.assign"]
        lifeReveal(assign, in: app)
        lifeTap(assign, in: app)
        lifeTap(app.buttons["native.goal.assignment.source"], in: app, inSheet: true)
        lifeTap(app.buttons["native.goal.assignment.source.pool"], in: app, inSheet: true)
        lifeType("10", into: app.textFields["native.goal.assignment.amount"], in: app)
        let save = app.buttons["native.goal.assignment.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(
            app.shellElement("native.goal.assignment.saved").waitForExistence(timeout: shellTimeout),
            "The assignment must save on the fixed day.")
    }

    func testBudgetAssignmentSavesOnTheFixedDay() async {
        let app = launchLifeExample()
        selectShellRoot(.planning, in: app)
        let new = app.buttons["native.budget.cash.new"]
        lifeReveal(new, in: app)
        lifeTap(new, in: app)
        lifeType("Food envelope", into: app.textFields["native.budget.cash.name"], in: app)
        app.shellElement("native.budget.cash.currency").tap()
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.budget.cash.category").tap()
        app.buttons["native.budget.cash.category.new"].tap()
        lifeType("Groceries", into: app.textFields["native.budget.cash.categoryName"], in: app)
        let create = app.buttons["native.budget.cash.save"]
        let created = await waitForNativeAction(create, in: app)
        XCTAssertTrue(created)
        guard created else { return }
        create.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
        let assign = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.assign."))
            .firstMatch
        lifeReveal(assign, in: app)
        lifeTap(assign, in: app)
        app.shellElement("native.budget.cash.assignment.source").tap()
        app.buttons["Unassigned pool"].firstMatch.tap()
        lifeType("10", into: app.textFields["native.budget.cash.assignment.amount"], in: app)
        let confirm = app.buttons["native.budget.cash.assignment.confirm"]
        let ready = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        confirm.tap()
        XCTAssertTrue(
            app.shellElement("native.budget.cash.assignment.saved").waitForExistence(timeout: shellTimeout),
            "The assignment must save on the fixed day.")
    }
}
