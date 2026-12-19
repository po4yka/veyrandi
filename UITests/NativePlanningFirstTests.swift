import XCTest

@MainActor
final class NativePlanningFirstTests: XCTestCase {
    func testEmptyPlanningNamesBudgetsGoalsAndSubscriptions() {
        let book = NativeTestBook(currency: "EUR").account("Main", opening: "500")
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString] + book.launchArguments)
        shellTabButton(.planning, in: app).tap()
        let hint = app.shellElement("native.planning.start")
        XCTAssertTrue(hint.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(hint.label.contains("Budgets, goals, and subscriptions show here."), hint.label)
        XCTAssertTrue(hint.label.contains("To make one, open More."), hint.label)
    }

    func testBudgetsComeFirstAndAGoalTakesFourTapsToSetMoneyAside() {
        let book = NativeTestBook(currency: "EUR").account("Main", opening: "500").category("Food")
            .cashBudget("Food money", category: "Food").goal("Bike", target: "300")
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString] + book.launchArguments)
        shellTabButton(.planning, in: app).tap()
        let budget = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        let goal = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row."))
            .firstMatch
        XCTAssertTrue(budget.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(goal.waitForExistence(timeout: shellTimeout))
        XCTAssertLessThan(budget.frame.minY, goal.frame.minY, "The budgets must come before the goals.")
        XCTAssertTrue(lifeWait(goal, contains: "0%"), goal.label)
        XCTAssertTrue(goal.label.contains("300.00 euros"), goal.label)

        goal.tap()
        let assign = app.buttons["native.goal.assign"]
        XCTAssertTrue(assign.waitForExistence(timeout: shellTimeout))
        assign.tap()
        let amount = app.textFields["native.goal.assignment.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        let ready = pollUntil(timeout: shellTimeout) { (amount.value(forKey: "hasKeyboardFocus") as? Bool) == true }
        XCTAssertEqual(ready, .completed, "The amount opens ready.")
        XCTAssertEqual(app.buttons["native.goal.assignment.source"].label, "Funding source, Not set aside")
        for text in ["Decimal separator", "Reviewed day", "Financial timezone", "Currency"] {
            XCTAssertFalse(
                app.shellElement("native.goal.assignment.form").staticTexts[text].exists,
                "\(text) is not a choice and must not show.")
        }
        app.typeText("120")
        let save = app.buttons["native.goal.assignment.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        save.tap()
        let done = app.buttons["native.goal.assignment.done"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        done.tap()
        XCTAssertTrue(app.shellElement("native.goal.detail").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(lifeWait(goal, contains: "40%"), goal.label)
    }

    func testUnchangedGoalEditClosesAtCancelWithNoQuestion() {
        let book = NativeTestBook(currency: "EUR").account("Main", opening: "500").goal("Bike", target: "300")
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString] + book.launchArguments)
        shellTabButton(.planning, in: app).tap()
        let goal = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row."))
            .firstMatch
        XCTAssertTrue(goal.waitForExistence(timeout: shellTimeout))
        goal.tap()
        let edit = app.buttons["native.goal.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        edit.tap()
        let form = app.shellElement("native.goal.form")
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons["Cancel"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: shellTimeout), "An unchanged form closes at Cancel.")
        XCTAssertFalse(app.buttons["Discard changes"].exists)
    }

    private func lifeWait(_ element: XCUIElement, contains text: String) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@", text)
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: shellTimeout)
            == .completed
    }
}
