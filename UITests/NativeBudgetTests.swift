import XCTest

/// Saved budget commands use the real local ledger and retain their typed schedule after relaunch.
@MainActor
final class NativeBudgetTests: XCTestCase {
    func testCustomBudgetCanBeCreatedCorrectedAndReopened() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Budget source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap(); opening.typeText("500")
        let setupSave = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(setupSave, in: app)
        XCTAssertTrue(setupReady); setupSave.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let newBudget = app.buttons["native.budget.new"]
        XCTAssertTrue(newBudget.waitForExistence(timeout: shellTimeout))
        guard newBudget.exists else { return }
        newBudget.tap()
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Fortnight")
        app.shellElement("native.budget.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let limitField = app.textFields["native.budget.limit"]
        limitField.tap()
        XCTAssertTrue(app.keyboards.keys["1"].waitForExistence(timeout: shellTimeout))
        limitField.typeText("150")
        let inputDone = app.buttons["native.budget.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        guard inputDone.exists else { return }
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(app.textFields["native.budget.limit"].value as? String, "150")
        app.shellElement("native.budget.cycle").tap(); app.buttons["Weeks"].tap()
        attachRolloverState(app, name: "Before budget interval increment")
        let increment = app.buttons["native.budget.interval-Increment"]
        let incrementReady = await waitForNativeAction(increment, in: app)
        XCTAssertTrue(incrementReady)
        guard incrementReady else { return }
        let pinnedSave = app.buttons["native.budget.save"]
        let activation = XCTAttachment(
            string: "increment: \(increment.frame); save: \(pinnedSave.frame)")
        activation.name = "Budget increment and pinned Save activation frames"
        activation.lifetime = .keepAlways
        add(activation)
        print("Budget activation frames: increment=\(increment.frame), save=\(pinnedSave.frame)")
        XCTAssertFalse(increment.frame.intersects(pinnedSave.frame))
        guard !increment.frame.intersects(pinnedSave.frame) else { return }
        increment.tap()
        attachRolloverState(app, name: "Before revealing budget rollover")
        let rollover = app.shellElement("native.budget.rollover")
        for _ in 0..<4 {
            if rollover.exists && rollover.isHittable && rollover.frame.maxY <= pinnedSave.frame.minY { break }
            app.swipeUp()
        }
        attachRolloverState(app, name: "Budget rollover after bounded form scrolling")
        XCTAssertTrue(rollover.exists)
        XCTAssertTrue(rollover.isHittable)
        XCTAssertLessThanOrEqual(
            rollover.frame.maxY, pinnedSave.frame.minY, "The complete rollover control must be above pinned Save.")
        XCTAssertFalse(rollover.frame.intersects(pinnedSave.frame))
        guard rollover.exists, rollover.isHittable, rollover.frame.maxY <= pinnedSave.frame.minY else { return }
        rollover.tap(); app.buttons["Signed rollover"].tap()
        let save = app.buttons["native.budget.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        assertSavedBudget(app, limit: "€150.00")
        app.buttons["native.budget.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Fortnight")); row.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["€150.00"].firstMatch.exists)
        XCTAssertTrue(app.staticTexts["Signed rollover"].exists)
        assertFortnightSchedule(app)
        app.buttons["native.budget.edit"].tap()
        let limit = app.textFields["native.budget.limit"]
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        limit.tap(); limit.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout))
        guard selectAll.exists else { return }
        selectAll.tap(); limit.typeText("200")
        let correctionReady = await waitForNativeAction(app.buttons["native.budget.save"], in: app)
        XCTAssertTrue(correctionReady); app.buttons["native.budget.save"].tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        assertSavedBudget(app, limit: "€200.00")
        app.buttons["native.budget.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        XCTAssertTrue(app.staticTexts["€200.00"].firstMatch.waitForExistence(timeout: shellTimeout))
        assertFortnightSchedule(app)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Native anchored budget after correction and relaunch EN"
        screenshot.lifetime = .keepAlways; add(screenshot)
    }

    private func assertSavedBudget(_ app: XCUIApplication, limit: String) {
        let name = app.shellElement("native.budget.saved.name")
        let currency = app.shellElement("native.budget.saved.currency")
        let amount = app.shellElement("native.budget.saved.limit")
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(name.label.contains("Fortnight"))
        XCTAssertTrue(currency.exists); XCTAssertTrue(currency.label.contains("EUR"))
        XCTAssertTrue(amount.exists); XCTAssertTrue(amount.label.contains(limit))
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Acknowledged budget Saved original name currency limit " + limit
        screen.lifetime = .keepAlways; add(screen)
    }

    private func attachRolloverState(_ app: XCUIApplication, name: String) {
        let hierarchy = app.debugDescription
        print(name + " (isolated synthetic store):\n" + hierarchy)
        let tree = XCTAttachment(string: hierarchy)
        tree.name = name
        tree.lifetime = .keepAlways
        add(tree)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name + " rendered"
        screen.lifetime = .keepAlways
        add(screen)
    }

    private func assertFortnightSchedule(_ app: XCUIApplication) {
        let schedule = app.shellElement("native.budget.schedule")
        XCTAssertTrue(schedule.waitForExistence(timeout: shellTimeout))
        let description = schedule.label + " " + (schedule.value as? String ?? "")
        XCTAssertTrue(description.contains("2 weeks"), "Accepted schedule readout: \(description)")
        let readout = XCTAttachment(string: description)
        readout.name = "Accepted native two-week schedule AX"
        readout.lifetime = .keepAlways; add(readout)
    }
}
