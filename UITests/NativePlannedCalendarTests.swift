import XCTest

@MainActor
final class NativePlannedCalendarTests: XCTestCase {
    func testUpcomingKeepsTheWeekAndOpensTheOriginalPayment() {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Source", opening: "1000"), ShellLaunch.english)
        selectShellRoot(.planning, in: app)
        createRule(in: app)
        let heading = app.buttons["native.planning.agenda.open"]
        XCTAssertTrue(revealLazyRow(heading, in: app))
        heading.tap()
        let lead = app.shellElement("native.upcoming.lead")
        XCTAssertTrue(lead.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lead.label.contains("Rent 900"), lead.label)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.upcoming.row.payment/")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Rent 900"), row.label)
        let expanded = row.frame.minY
        app.swipeUp()
        XCTAssertLessThan(row.frame.minY, expanded - 100)
        XCTAssertTrue(row.isHittable)
        row.tap()
        XCTAssertTrue(app.shellElement("native.occurrence.sheet").waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.close"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        app.swipeDown()
        XCTAssertTrue(lead.waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.hasPrefix("Repeating payment 1, "), row.label)
        XCTAssertGreaterThanOrEqual(row.frame.height, 44)
        XCTAssertFalse(lead.label.contains("Rent 900"))
        XCTAssertFalse(lead.label.contains("100"))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(heading.waitForExistence(timeout: shellTimeout))
    }

    func testWrappedUpcomingLeadFitsAboveThePendingCaption() {
        let app = launchShell(
            ShellLaunch.russian
                + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"]
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let upcoming = app.buttons["native.planning.agenda.open"]
        XCTAssertTrue(upcoming.waitForExistence(timeout: shellTimeout))
        upcoming.tap()
        let lead = app.shellElement("native.upcoming.lead")
        let caption = app.staticTexts["Запланированные платежи ещё не оплачены"]
        XCTAssertTrue(lead.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(caption.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lead.label.contains("45,00"), lead.label)
        XCTAssertLessThanOrEqual(lead.frame.maxY, caption.frame.minY)
        attach(app, "Upcoming with a wrapped lead")
    }

    func testAgendaAndPlannedViewOpenTheirSourcesAndHideAmounts() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Source", opening: "1000"), ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        createRule(in: app)

        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.planned.row.payment/"))
        let row = rows.firstMatch
        for _ in 0..<6 { guard !row.exists || !row.isHittable else { break }; app.swipeDown() }
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.hasPrefix("Rent 900, Planned, not paid, "), row.label)
        row.tap()
        XCTAssertTrue(app.shellElement("native.occurrence.sheet").waitForExistence(timeout: shellTimeout))
        app.buttons["native.occurrence.close"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))

        let expand = app.buttons["native.planning.agenda.expand"]
        XCTAssertTrue(expand.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.planning.agenda.range").exists)
        expand.tap()
        XCTAssertTrue(app.shellElement("native.calendar.planned.grid").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Planned payments are not paid yet"].waitForExistence(timeout: shellTimeout))
        attach(app, "Planned view")

        let add = app.buttons["native.calendar.subscription.add"]
        for _ in 0..<8 { guard !add.exists || !add.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        add.tap()
        await addSubscription(in: app)

        let costRows = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.calendar.cost.row."))
        let costRow = costRows.firstMatch
        for _ in 0..<8 { guard !costRow.exists || !costRow.isHittable else { break }; app.swipeDown() }
        XCTAssertTrue(costRow.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.calendar.forecast").exists)
        costRow.tap()
        XCTAssertTrue(app.shellElement("native.subscription.detail").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let amounts = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        setShellSwitch(amounts, to: "1")
        app.shellElement("shell.sheet.close").tap()
        for _ in 0..<6 { guard !row.exists || !row.isHittable else { break }; app.swipeDown() }
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.hasPrefix("Repeating payment 1, "), row.label)
        XCTAssertTrue(row.label.hasSuffix(", Planned, not paid"), row.label)
        XCTAssertFalse(row.label.contains("100"), row.label)
        XCTAssertFalse(app.staticTexts["Rent 900"].exists)
        attach(app, "Hidden agenda")
    }

    func testActiveGoalPrecedesAnEmptyWeek() {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Cash", opening: "500").goal("Trip", target: "100"),
            ShellLaunch.english)
        selectShellRoot(.planning, in: app)
        let goal = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.goal.row.", "Trip")
        ).firstMatch
        let week = app.buttons["native.planning.agenda.expand"]
        XCTAssertTrue(goal.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(week.waitForExistence(timeout: shellTimeout))
        XCTAssertLessThan(goal.frame.maxY, week.frame.minY)
        attach(app, "Goals and an empty week")
    }

    func testUpcomingOpensOnTheExplicitEmptyDayWithLaterPayments() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        selectShellRoot(.planning, in: app)
        let tile = app.buttons["native.calendar.tile.2026-09-25"]
        XCTAssertTrue(revealLazyRow(tile, in: app))
        tile.tap()
        XCTAssertTrue(app.shellElement("native.planning.agenda.dayEmpty").waitForExistence(timeout: shellTimeout))
        app.buttons["native.planning.agenda.open"].tap()
        XCTAssertTrue(app.shellElement("native.upcoming.dayEmpty").waitForExistence(timeout: shellTimeout))
        let empty = app.buttons["native.upcoming.day.2026-09-25"]
        let payment = app.buttons["native.upcoming.day.2026-09-26"]
        XCTAssertTrue(empty.isSelected)
        XCTAssertTrue(app.shellElement("native.upcoming.lead").exists)
        let initial = payment.frame
        XCTAssertGreaterThanOrEqual(initial.width, 44)
        XCTAssertGreaterThanOrEqual(initial.height, 44)
        XCTAssertEqual(initial.midY, empty.frame.midY, accuracy: 1)
        payment.tap()
        XCTAssertTrue(payment.isSelected)
        XCTAssertFalse(empty.isSelected)
        XCTAssertEqual(initial.midX, payment.frame.midX, accuracy: 1)
        XCTAssertEqual(initial.width, payment.frame.width, accuracy: 1)
    }

    func testMonthSwitchKeepsTheFirstAndLastRecordedDatesVisible() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        selectShellRoot(.planning, in: app)
        app.buttons["native.planning.agenda.expand"].tap()
        let mode = app.segmentedControls["native.calendar.mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        mode.buttons["Recorded"].tap()
        let first = app.buttons["native.calendar.day.1"]
        let last = app.buttons["native.calendar.day.30"]
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(first.isHittable)
        XCTAssertTrue(last.isHittable)
        XCTAssertGreaterThanOrEqual(first.frame.width, 44)
        XCTAssertGreaterThan(last.frame.minY, first.frame.maxY)
        let today = app.buttons["native.calendar.day.24"]
        XCTAssertTrue(today.label.contains("Today"), today.label)
        XCTAssertTrue(today.label.contains("43.27"), today.label)
        XCTAssertEqual(today.value as? String, "2 records")
        mode.buttons["Planned"].tap()
        XCTAssertTrue(app.shellElement("native.calendar.planned.grid").waitForExistence(timeout: shellTimeout))
    }

    func testSelectingAnEmptyDayShowsItsMessage() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Source", opening: "1000"), ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        let tiles = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.calendar.tile."))
        XCTAssertTrue(tiles.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(tiles.count, 7)
        app.buttons["native.planning.agenda.open"].tap()
        XCTAssertTrue(app.staticTexts["No upcoming payments"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.upcoming.lead").exists)
        app.navigationBars.buttons.firstMatch.tap()
        let enabled = tiles.matching(NSPredicate(format: "isEnabled == true")).firstMatch
        XCTAssertTrue(enabled.waitForExistence(timeout: shellTimeout))
        enabled.tap()
        XCTAssertTrue(app.shellElement("native.planning.agenda.dayEmpty").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.planning.agenda.empty").exists)
        app.buttons["native.planning.agenda.open"].tap()
        XCTAssertTrue(app.shellElement("native.upcoming.dayEmpty").waitForExistence(timeout: shellTimeout))
        let days = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.upcoming.day."))
        let day = days.matching(NSPredicate(format: "isEnabled == true")).firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: shellTimeout))
        day.tap()
        XCTAssertTrue(app.shellElement("native.upcoming.dayEmpty").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(day.isSelected)
    }

    func testStoredWeekStartMovesTheWeekStrip() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        for (choice, weekday) in [("Monday", 2), ("Sunday", 1)] {
            openShellSheet(from: "shell.toolbar.avatar", in: app)
            openSettingsPage("interface", in: app)
            let row = app.shellElement("native.settings.weekStart")
            for _ in 0..<4 { guard !row.exists || !row.isHittable else { break }; app.swipeUp() }
            row.tap()
            let option = app.buttons[choice]
            XCTAssertTrue(option.waitForExistence(timeout: shellTimeout), choice)
            option.tap()
            XCTAssertTrue(waitForShell(row, property: "value", equals: choice))
            returnToSettingsRoot(in: app)
            app.shellElement("shell.sheet.close").tap()
            shellTabButton(.planning, in: app).tap()
            let tiles = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.calendar.tile."))
            XCTAssertTrue(tiles.firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(tiles.count, 7)
            XCTAssertEqual(firstTileWeekday(tiles), weekday, choice)
            XCTAssertTrue(tiles.allElementsBoundByIndex.contains { $0.label.contains("Today") }, choice)
        }
    }

    func testRussianLargestTextFitsTheWeekAndItsNavigationAfterStepping() {
        let store = ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(ShellLaunch.russian + ShellLaunch.largestText + store)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let range = app.shellElement("native.planning.agenda.range")
        XCTAssertTrue(range.waitForExistence(timeout: shellTimeout))
        let first = range.label
        let next = app.buttons["native.planning.agenda.next"]
        let previous = app.buttons["native.planning.agenda.previous"]
        let expand = app.buttons["native.planning.agenda.expand"]
        let bounds = app.windows.firstMatch.frame
        for control in [range, previous, next, expand] {
            XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
            XCTAssertGreaterThanOrEqual(control.frame.minX, bounds.minX)
            XCTAssertLessThanOrEqual(control.frame.maxX, bounds.maxX)
        }
        next.tap()
        expectation(for: NSPredicate(format: "label != %@", first), evaluatedWith: range)
        waitForExpectations(timeout: shellTimeout)
        XCTAssertGreaterThanOrEqual(range.frame.minX, bounds.minX)
        XCTAssertLessThanOrEqual(range.frame.maxX, bounds.maxX)
        XCTAssertTrue(previous.isHittable)
        previous.tap()
        XCTAssertTrue(waitForShell(range, property: "label", equals: first))
    }

    func testLargestTextKeepsTheAgendaAndTheMonthUsable() {
        let store = ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(ShellLaunch.english + ShellLaunch.largestText + store)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.planned.row."))
        lifeReveal(rows.firstMatch, in: app)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertLessThanOrEqual(rows.firstMatch.frame.maxX, app.windows.firstMatch.frame.maxX)
        attach(app, "Largest text agenda")
        let expand = app.buttons["native.planning.agenda.expand"]
        for _ in 0..<8 {
            if expand.exists, expand.isHittable, expand.frame.minY >= 160 { break }
            app.swipeDown()
        }
        XCTAssertTrue(expand.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(expand.isHittable)
        XCTAssertLessThan(expand.frame.height, 120)
        expand.tap()
        XCTAssertTrue(app.shellElement("native.calendar.page").waitForExistence(timeout: shellTimeout))
        let mode = app.shellElement("native.calendar.mode")
        lifeReveal(mode, in: app, inSheet: true)
        XCTAssertTrue(mode.isHittable)
        mode.tap()
        let recorded = app.buttons["Recorded"]
        XCTAssertTrue(recorded.waitForExistence(timeout: shellTimeout))
        recorded.tap()
        XCTAssertTrue(app.shellElement("native.calendar.recorded.total").waitForExistence(timeout: shellTimeout))
        mode.tap()
        let planned = app.buttons["Planned"]
        XCTAssertTrue(planned.waitForExistence(timeout: shellTimeout))
        planned.tap()
        let grid = app.shellElement("native.calendar.planned.grid")
        lifeReveal(grid, in: app, inSheet: true)
        XCTAssertTrue(grid.exists)
        lifeReveal(rows.firstMatch, in: app, inSheet: true)
        XCTAssertTrue(rows.firstMatch.exists)
        attach(app, "Largest text month")
    }

    private func firstTileWeekday(_ tiles: XCUIElementQuery) -> Int? {
        let key = tiles.element(boundBy: 0).identifier.replacingOccurrences(of: "native.calendar.tile.", with: "")
        let format = DateFormatter()
        format.calendar = Calendar(identifier: .gregorian)
        format.timeZone = TimeZone(identifier: "UTC")
        format.dateFormat = "yyyy-MM-dd"
        guard let date = format.date(from: key) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? calendar.timeZone
        return calendar.component(.weekday, from: date)
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = name
        capture.lifetime = .keepAlways
        add(capture)
    }

    private func createRule(in app: XCUIApplication) {
        let new = revealRootMoreItem("native.repeating.new", in: app)
        new.tap()
        let name = app.textFields["native.repeating.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Rent 900")
        let amount = app.textFields["native.repeating.amount"]
        amount.tap(); amount.typeText("100")
        app.buttons["native.repeating.save"].tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: shellTimeout))
    }

    private func addSubscription(in app: XCUIApplication) async {
        let custom = app.buttons["native.subscription.custom"]
        XCTAssertTrue(custom.waitForExistence(timeout: shellTimeout))
        custom.tap()
        let field = app.textFields["native.subscription.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText("Video service")
        app.shellElement("native.subscription.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let price = app.textFields["native.subscription.amount"]
        price.tap(); price.typeText("12.99")
        let inputDone = app.buttons["native.subscription.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        let save = app.buttons["native.subscription.save"]
        let reviewReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(reviewReady, "Review changes must be ready.")
        save.tap()
        XCTAssertTrue(waitForShell(save, property: "label", equals: "Save subscription"))
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady, "Save subscription must be ready.")
        save.tap()
        XCTAssertTrue(app.shellElement("native.subscription.saved").waitForExistence(timeout: shellTimeout))
        let done = app.buttons["native.subscription.done"]
        for _ in 0..<12 { guard !done.exists || !done.isHittable else { break }; app.swipeUp() }
        let doneReady = await waitForNativeAction(done, in: app)
        XCTAssertTrue(doneReady, "Done must be ready.")
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
    }

}

extension NativePlannedCalendarTests {
    func testPlannedCalendarShowsAmountsInLifeTime() {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Source", opening: "1000"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let args = app.launchArguments
        shellTabButton(.planning, in: app).tap()
        createRule(in: app)

        app.terminate(); app.launchArguments = args; app.launch()
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let rule = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.repeating.row."))
            .firstMatch
        XCTAssertTrue(revealLazyRow(rule, in: app), "The rule must be a Planning row.")
        XCTAssertTrue(rule.label.contains("5 hours") && !rule.label.contains("€"), rule.label)
        let expand = app.buttons["native.planning.agenda.expand"]
        XCTAssertTrue(revealLazyRow(expand, in: app), "The agenda must scroll back into view.")
        let navigation = app.navigationBars.firstMatch
        if expand.frame.minY < (navigation.exists ? navigation.frame.maxY : 160) {
            app.swipeDown()
        }
        XCTAssertTrue(waitForSettled([expand]))
        XCTAssertTrue(expand.isHittable)
        if navigation.exists { XCTAssertGreaterThanOrEqual(expand.frame.minY, navigation.frame.maxY) }
        expand.tap()
        XCTAssertTrue(app.shellElement("native.calendar.planned.grid").waitForExistence(timeout: shellTimeout))
        let total = app.shellElement("native.calendar.planned.total")
        XCTAssertTrue(total.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(total.label.contains("€"), total.label)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.planned.row.payment/"))
            .firstMatch
        for _ in 0..<6 { guard !row.exists || !row.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(row.label.contains("€"), row.label)
        XCTAssertTrue(row.label.contains("5 hours"), row.label)
    }
}
