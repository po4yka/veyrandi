import XCTest

@MainActor
final class NativePlanningDraftTests: XCTestCase {
    func testIncompleteBudgetPausesReopensAndSavesCorrectedInputOnce() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Planning source")
        app.textFields["native.setup.opening"].tap(); app.textFields["native.setup.opening"].typeText("500")
        let setupReady = await waitForNativeAction(app.buttons["native.setup.save"], in: app)
        XCTAssertTrue(setupReady); guard setupReady else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let newBudget = app.buttons["native.budget.new"]
        XCTAssertTrue(newBudget.waitForExistence(timeout: shellTimeout)); guard newBudget.exists else { return }
        newBudget.tap()
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Paused budget")
        app.shellElement("native.budget.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let limit = app.textFields["native.budget.limit"]
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout)); limit.tap()
        XCTAssertTrue(app.keyboards.keys["1"].waitForExistence(timeout: shellTimeout)); limit.typeText("12.")
        app.buttons["native.budget.inputDone"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.budget.save"].isEnabled)
        keepRender("Incomplete budget before pause", in: app)
        let pause = app.buttons["native.planning.pause"]
        let pauseReady = await waitForNativeAction(pause, in: app)
        XCTAssertTrue(pauseReady); guard pauseReady else { return }
        pause.tap()
        XCTAssertTrue(app.shellElement("native.budget.form").waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(newBudget.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
                .exists)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let draft = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.planning.draft."))
            .firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: shellTimeout)); guard draft.exists else { return }
        draft.tap()
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(name.value as? String, "Paused budget")
        XCTAssertEqual(limit.value as? String, "12.")
        keepRender("Exact incomplete budget after relaunch", in: app)
        let currency = app.shellElement("native.budget.currency")
        XCTAssertTrue((currency.label + (currency.value as? String ?? "")).contains("EUR"))
        limit.tap(); limit.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); limit.typeText("20")
        let saveReady = await waitForNativeAction(app.buttons["native.budget.save"], in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        app.buttons["native.budget.save"].tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        keepRender("Corrected paused budget saved", in: app)
        app.buttons["native.budget.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let budgets = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row."))
        XCTAssertTrue(budgets.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(budgets.count, 1)
        XCTAssertTrue(budgets.firstMatch.label.contains("Paused budget"))
        XCTAssertFalse(draft.exists)
        shellTabButton(.overview, in: app).tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("500.00"))
    }
    private func keepRender(_ name: String, in app: XCUIApplication) {
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = name; capture.lifetime = .keepAlways; add(capture)
    }
}
