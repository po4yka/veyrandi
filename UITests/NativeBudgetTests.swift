import XCTest

@MainActor
final class NativeBudgetTests: XCTestCase {
    func testCustomBudgetCanBeCreatedCorrectedAndReopened() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Budget source", opening: "500"), ShellLaunch.english)
        let args = app.launchArguments
        shellTabButton(.planning, in: app).tap()
        let newBudget = revealRootMoreItem("native.budget.new", in: app)
        XCTAssertTrue(newBudget.waitForExistence(timeout: shellTimeout))
        guard newBudget.exists else { return }
        newBudget.tap()
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Fortnight")
        await selectNativeBudgetEuro(after: name, raw: "Fortnight", in: app)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let limitField = app.textFields["native.budget.limit"]
        limitField.tap()
        XCTAssertTrue(app.keyboards.keys["1"].waitForExistence(timeout: shellTimeout))
        await checkZeroLimit(limitField, in: app)
        await replaceSoftwareBudgetInput(limitField, with: "150", previous: "0", in: app)
        await completeNativeBudgetInput(limitField, raw: "150", in: app, numeric: true)
        XCTAssertEqual(app.textFields["native.budget.limit"].value as? String, "150")
        app.shellElement("native.budget.cycle").tap(); app.buttons["1 week"].tap()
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
        XCTAssertTrue(revealLazyRow(row, in: app))
        XCTAssertTrue(row.label.contains("Fortnight")); row.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        assertTerms(app, limit: "150.00")
        app.buttons["native.budget.edit"].tap()
        let limit = app.textFields["native.budget.limit"]
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        limit.tap()
        await replaceSoftwareBudgetInput(limit, with: "200", previous: "150.00", in: app)
        XCTAssertEqual(limit.value as? String, "200")
        let correctionReady = await waitForNativeAction(app.buttons["native.budget.save"], in: app)
        XCTAssertTrue(correctionReady); app.buttons["native.budget.save"].tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        assertSavedBudget(app, limit: "€200.00")
        app.buttons["native.budget.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        XCTAssertTrue(revealLazyRow(row, in: app)); row.tap()
        assertTerms(app, limit: "200.00")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Native anchored budget after correction and relaunch EN"
        screenshot.lifetime = .keepAlways; add(screenshot)
    }

    private func checkZeroLimit(_ field: XCUIElement, in app: XCUIApplication) async {
        field.typeText("0")
        await completeNativeBudgetInput(field, raw: "0", in: app, numeric: true)
        let preview = app.shellElement("native.budget.preview")
        let save = app.buttons["native.budget.save"]
        showCoreControl(preview, in: app, completeFrame: true)
        XCTAssertLessThanOrEqual(preview.frame.maxY, save.frame.minY)
        XCTAssertTrue(preview.label.contains("0.00 euros limit"), preview.label)
        XCTAssertTrue(save.isEnabled)
        attachRolloverState(app, name: "Zero budget limit above Save")
        showCoreControl(field, in: app, searchUpward: true, completeFrame: true)
        field.tap()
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

    private func assertTerms(_ app: XCUIApplication, limit: String) {
        let row = app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", "Limit, ", limit)
        ).firstMatch
        XCTAssertTrue(revealLazyRow(row, in: app), "The budget terms must state the limit \(limit).")
        assertFortnightSchedule(app)
        XCTAssertTrue(revealLazyRow(app.staticTexts["Signed rollover"], in: app))
    }

    private func assertFortnightSchedule(_ app: XCUIApplication) {
        let schedule = app.shellElement("native.budget.schedule")
        XCTAssertTrue(revealLazyRow(schedule, in: app))
        let description = schedule.label + " " + (schedule.value as? String ?? "")
        XCTAssertTrue(description.contains("2 weeks"), "Accepted schedule readout: \(description)")
        let readout = XCTAttachment(string: description)
        readout.name = "Accepted native two-week schedule AX"
        readout.lifetime = .keepAlways; add(readout)
    }
}
