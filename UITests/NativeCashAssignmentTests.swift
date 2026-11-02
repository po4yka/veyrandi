import XCTest

@MainActor
final class NativeCashAssignmentTests: XCTestCase {
    func testExplicitFirstPeriodAssignmentSurvivesRelaunchWithoutMovingCash() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Cash backing")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let setupReady = await waitForNativeAction(
            app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.budget.cash.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return }
        create.tap()
        let name = app.textFields["native.budget.cash.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Food envelope")
        app.shellElement("native.budget.cash.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.budget.cash.category").tap(); app.buttons["native.budget.cash.category.new"].tap()
        let category = app.textFields["native.budget.cash.categoryName"]
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout)); category.tap(); category.typeText("Groceries")
        let save = app.buttons["native.budget.cash.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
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
        XCTAssertTrue(assign.waitForExistence(timeout: shellTimeout))
        guard assign.exists else { return }
        assign.tap()
        app.shellElement("native.budget.cash.assignment.source").tap()
        app.buttons["Unassigned pool"].firstMatch.tap()
        let amount = app.textFields["native.budget.cash.assignment.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap(); amount.typeText("100")
        let confirm = app.buttons["native.budget.cash.assignment.confirm"]
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady); guard confirmReady else { return }
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.assignment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.assignment.done"].tap()
        XCTAssertTrue(pool.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(pool.label.contains("400.00"))
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        XCTAssertTrue(pool.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(pool.label.contains("400.00"))
        let assigned = app.shellElement("native.budget.cash.period.assigned.0")
        XCTAssertTrue(assigned.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(assigned.label.contains("100.00"))
        shellTabButton(.overview, in: app).tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("500.00"))
    }
}
