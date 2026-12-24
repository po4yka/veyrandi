import XCTest

@MainActor
final class NativeLifeTimeThreadTests: XCTestCase {
    private func launch(_ language: [String] = ShellLaunch.english, payRate: Bool = true) -> XCUIApplication {
        var arguments = language + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        if payRate { arguments += ["-native-test-pay-rate", "20", "EUR"] }
        return launchShell(arguments)
    }

    private func openWorkDays(_ app: XCUIApplication) {
        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(app.segmentedControls["native.analytics.range"].waitForExistence(timeout: shellTimeout))
        let row = app.buttons["native.analytics.report.workDays"]
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
        XCTAssertTrue(app.shellElement("native.analytics.workDays").waitForExistence(timeout: shellTimeout))
    }

    private func readout(_ app: XCUIApplication, contains text: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func promise(_ app: XCUIApplication, _ index: Int = 0) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.promisedTime.promise."))
            .element(boundBy: index)
    }

    private func counted(_ app: XCUIApplication, _ index: Int = 0) -> XCUIElement {
        app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.promisedTime.count."))
            .element(boundBy: index)
    }

    private func total(_ app: XCUIApplication) -> XCUIElement { readout(app, contains: "Next 12 months, planned") }

    func testAWorkDayOfThePeriodNamesItsCategory() {
        let app = launch()
        openWorkDays(app)
        let part = app.buttons["native.workDays.part.0"]
        XCTAssertTrue(part.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(readout(app, contains: "Earned: ").exists)
        lifeRetain("Work days", in: app)
        let category = String(part.label.prefix { $0 != "," })
        let selected = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "\(category), ")).firstMatch
        XCTAssertFalse(category.isEmpty || selected.exists)
        part.tap()
        XCTAssertTrue(selected.waitForExistence(timeout: shellTimeout), category)
        XCTAssertTrue(part.isSelected)
        lifeRetain("Work days, one category", in: app)
        lifeTap(app.buttons["native.workDays.records"], in: app)
        XCTAssertTrue(app.navigationBars["Category"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(readout(app, contains: category).exists, "The records must be those of the category.")
        lifeRetain("Work days, records of a category", in: app)
        lifeBack(in: app)
        XCTAssertTrue(part.waitForExistence(timeout: shellTimeout))
        part.tap()
        XCTAssertTrue(readout(app, contains: "Earned: ").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(part.isSelected)
        XCTAssertFalse(app.buttons["native.workDays.records"].exists)
        part.tap()
        lifeTap(app.buttons["native.threads.clear"], in: app)
        XCTAssertTrue(readout(app, contains: "Earned: ").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(part.isSelected || app.buttons["native.threads.clear"].exists)
    }

    func testThePagesAskForARateWhenThereIsNone() {
        let app = launch(payRate: false)
        openWorkDays(app)
        XCTAssertTrue(app.buttons["native.threads.setRate"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.workDays.part.0"].exists)
        lifeRetain("Work days, no rate", in: app)
        openPlanningLink("native.planning.promisedTime", page: "native.planning.promisedTime.page", in: app)
        XCTAssertTrue(app.buttons["native.threads.setRate"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(total(app).exists || promise(app).exists)
    }

    func testAPromiseLeavesTheTotalAndOpensItsRecord() {
        let app = launch()
        openPlanningLink("native.planning.promisedTime", page: "native.planning.promisedTime.page", in: app)
        let promise = self.promise(app), counted = self.counted(app)
        XCTAssertTrue(promise.waitForExistence(timeout: shellTimeout))
        let whole = total(app).label, name = String(promise.label.prefix { $0 != "," })
        XCTAssertEqual(counted.label, "Count \(name) in the total")
        lifeRetain("Promised time", in: app)
        lifeTap(counted, in: app)
        lifeWaitLabel(total(app), contains: "Not counted: \(name)", "The total must name the excluded promise.")
        lifeTap(self.counted(app, 1), in: app)
        lifeWaitLabel(total(app), contains: "Not counted: \(name) and ", "Two promises can be excluded.")
        lifeRetain("Promised time, two excluded", in: app)
        lifeTap(self.counted(app, 1), in: app)
        lifeTap(counted, in: app)
        lifeWaitLabel(total(app), contains: whole, "The total must come back when each promise counts.")

        lifeTap(promise, in: app)
        XCTAssertTrue(
            app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR value == %@", name, name))
                .firstMatch.waitForExistence(timeout: shellTimeout))
        let covered = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in MainActor.assumeIsolated { !promise.exists || !promise.isHittable } },
            object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [covered], timeout: shellTimeout), .completed)
        lifeRetain("Promised time, its record", in: app)
    }

    func testAThingShowsItsWorkTimeUntilItsLastDay() {
        let app = launch()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeReveal(app.buttons["native.life.new.item"], in: app)
        lifeTap(app.buttons["native.life.new.item"], in: app)
        lifeType("Synthetic kettle", into: app.textFields["native.life.item.name"], in: app, inSheet: true)
        XCTAssertFalse(app.switches["native.life.item.ended"].exists, "A new item has no last day.")
        lifeTap(app.buttons["native.life.item.save"], in: app, inSheet: true)
        let row = lifeRow("native.life.item.row.", containing: "Synthetic kettle", in: app)
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
        let thread = app.shellElement("native.life.item.thread")
        XCTAssertFalse(thread.exists)

        lifeReveal(app.buttons["native.life.item.purchase.add"], in: app)
        lifeTap(app.buttons["native.life.item.purchase.add"], in: app)
        let source = app.buttons.matching(identifier: "native.life.source.row").element(boundBy: 3)
        lifeTap(source, in: app, inSheet: true)
        XCTAssertTrue(thread.waitForExistence(timeout: shellTimeout))
        let value = app.shellElement("native.threads.readout")
        XCTAssertTrue((value.value as? String)?.contains("with you") == true, "\(value.value ?? "")")
        lifeRetain("Thing", in: app)

        let edit = app.buttons["native.life.item.edit"]
        lifeReveal(edit, in: app)
        lifeTap(edit, in: app)
        let ended = app.switches["native.life.item.ended"]
        lifeReveal(ended, in: app, inSheet: true)
        ended.switches.firstMatch.tap()
        lifeTap(app.buttons["native.life.item.save"], in: app, inSheet: true)
        app.swipeDown()
        app.swipeDown()
        let ownership = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value CONTAINS %@", "It was with you"), object: value)
        XCTAssertEqual(XCTWaiter.wait(for: [ownership], timeout: shellTimeout), .completed)
        let last = readout(app, contains: "Last day")
        lifeReveal(last, in: app)
        XCTAssertTrue(last.exists, "The details must show the last day.")
        lifeRetain("Thing with a last day", in: app)
        lifeBack(in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("a day"), row.label)
        lifeRetain("Thing in the list", in: app)

        lifeBack(in: app)
        chooseShellMenuItem(openShellMoreMenu(root: .planning, in: app), root: .planning)
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeReveal(row, in: app)
        XCTAssertFalse(row.label.contains("a day"), row.label)
        lifeTap(row, in: app)
        XCTAssertTrue(app.navigationBars["Synthetic kettle"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(thread.exists, "Hidden amounts hide the work time of a thing.")
        lifeRetain("Thing, hidden amounts", in: app)
    }

    func testHiddenAmountsHideTheTimeOfEachPage() {
        let app = launch()
        lifeTap(app.buttons["shell.toolbar.amounts"], in: app)
        openWorkDays(app)
        XCTAssertTrue(app.staticTexts["Amounts are hidden"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.workDays.part.0"].exists)
        XCTAssertFalse(readout(app, contains: "Earned: ").exists)
        lifeRetain("Work days, hidden amounts", in: app)
        openPlanningLink("native.planning.promisedTime", page: "native.planning.promisedTime.page", in: app)
        XCTAssertTrue(app.staticTexts["Amounts are hidden"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(promise(app).exists)
        XCTAssertFalse(readout(app, contains: "Average a month: ").exists)
        lifeRetain("Promised time, hidden amounts", in: app)
    }
}
