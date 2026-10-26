import XCTest

@MainActor
final class NativeCashBudgetTests: XCTestCase {
    func testExplicitCategoryCashBudgetOwnerSurvivesRelaunchWithoutAssigningMoney() async {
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
        guard await completeSyntheticNativeInput(in: app, identifier: "native.budget.cash.inputDone") else { return }
        XCTAssertEqual(category.value as? String, "Groceries")
        XCTAssertEqual(name.value as? String, "Food envelope")
        XCTAssertTrue(category.exists); XCTAssertFalse(app.shellElement("native.budget.cash.saved").exists)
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
        let cycle = app.shellElement("native.budget.cash.cycle")
        XCTAssertTrue(cycle.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(cycle.label.contains("1 week"))
        let pool = app.shellElement("native.budget.cash.pool")
        XCTAssertTrue(pool.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(pool.label.contains("500.00"))
        app.buttons["native.budget.cash.edit"].tap()
        let correctedName = app.textFields["native.budget.cash.name"]
        XCTAssertTrue(correctedName.waitForExistence(timeout: shellTimeout))
        correctedName.tap(); correctedName.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout))
        guard selectAll.exists else { return }
        selectAll.tap(); correctedName.typeText("Food envelope revised")
        guard await completeSyntheticNativeInput(in: app, identifier: "native.budget.cash.inputDone") else { return }
        XCTAssertEqual(correctedName.value as? String, "Food envelope revised")
        XCTAssertTrue(correctedName.exists); XCTAssertFalse(app.shellElement("native.budget.cash.saved").exists)
        let correctionReady = await waitForNativeAction(app.buttons["native.budget.cash.save"], in: app)
        XCTAssertTrue(correctionReady); guard correctionReady else { return }
        app.buttons["native.budget.cash.save"].tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Food envelope revised")); row.tap()
        XCTAssertTrue(categoryValue.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(categoryValue.label.contains("Groceries"))
        XCTAssertTrue(pool.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(pool.label.contains("500.00"))
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Retained explicit category cash budget with unassigned500 EN"
        screen.lifetime = .keepAlways; add(screen)
        shellTabButton(.overview, in: app).tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("500.00"))
    }
}
