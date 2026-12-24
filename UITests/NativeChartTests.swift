import XCTest

@MainActor
final class NativeChartTests: XCTestCase {
    func testBudgetPaceChartAndBarsAppearForAnExpenseLimitBudget() async {
        let app = await openStore(opening: "500")
        await createBudget(in: app)
        let prefix = "native.budget.row."
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
        XCTAssertTrue(revealLazyRow(row, in: app), "The saved budget must be a Planning row.")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier == %@", row.identifier)).count, 1)
        let loaded = becomes { row.label.localizedCaseInsensitiveContains("left") }
        attach(app, "Planning budget row with status and bar", hierarchy: true)
        XCTAssertTrue(loaded, "The row combines its status text (left or over) into its label. Row: \(row.label)")
        XCTAssertTrue(row.label.contains("150.00"), "The status names the exact amount left. Row: \(row.label)")
        row.tap()
        assertPaceChart(in: app)
        assertPaceDays(in: app)
        assertPeriodStepper(in: app)
    }

    func testNetWorthDetailShowsTheBalanceBarAndTheHistoryState() async {
        let app = await openStore(opening: "500")
        let tile = app.buttons["native.overview.tile.netWorth"]
        revealNativeOverview(tile, in: app)
        tile.tap()
        let figure = app.shellElement("native.chart.balanceBar")
        XCTAssertTrue(figure.waitForExistence(timeout: shellTimeout), "The Net worth figure row carries the bar id.")
        XCTAssertTrue(figure.label.contains("500.00"), "The figure is the opening balance. Label: \(figure.label)")
        attach(app, "Net worth detail with the balance bar", hierarchy: true)
        let comparison = app.shellElement("native.chart.netWorthHistory.comparison")
        reveal(comparison, in: app)
        XCTAssertTrue(app.staticTexts["The chart needs three calculated net worth values."].exists)
        for absent in ["range", "plot", "readout", "detail", "clear"] {
            let id = "native.chart.netWorthHistory." + absent
            XCTAssertFalse(app.shellElement(id).exists, "\(id) needs three complete snapshots.")
        }
        attach(app, "Net worth history comparison state", hierarchy: false)
        let list = app.buttons["native.chart.netWorthHistory.list"]
        reveal(list, in: app)
        list.tap()
        let rowQuery = NSPredicate(format: "identifier BEGINSWITH %@", "native.chart.netWorthHistory.list.row.")
        let rows = app.buttons.matching(rowQuery)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout), "Show as list must reach the rows.")
        XCTAssertTrue(
            rows.allElementsBoundByIndex.contains { $0.label.contains("Unavailable") },
            "Month ends before the account opened are unavailable snapshots.")
        attach(app, "Net worth snapshots list", hierarchy: false)
    }

    func testAccountPageShowsALevelBalanceUntilAReconciliationBendsIt() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Chart source", opening: "500", openedDaysAgo: 20),
            ShellLaunch.english)
        app.shellRootControl(.capital).tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        let account = rows.firstMatch
        guard positionNativeRootControl(account, root: .capital, in: app, towardEndWhenAbsent: true) else { return }
        rows.firstMatch.tap()
        let balance = app.shellElement("native.account.detail.balance")
        let opening = app.shellElement("native.account.detail.opening")
        let level = app.shellElement("native.chart.balanceHistory.plot")
        XCTAssertTrue(level.waitForExistence(timeout: shellTimeout))
        let hasPeriod = becomes { (level.value as? String)?.contains("EUR") == true }
        XCTAssertTrue(hasPeriod, "The line speaks its period. Value: \(String(describing: level.value))")
        XCTAssertTrue(balance.label.contains("500.00"), balance.label)
        XCTAssertTrue(opening.label.contains("500.00"), opening.label)
        attach(app, "Account page without records", hierarchy: true)

        app.buttons["native.account.more"].tap()
        app.buttons["Reconcile"].firstMatch.tap()
        let statement = app.textFields["native.account.reconcile.statement"]
        XCTAssertTrue(statement.waitForExistence(timeout: shellTimeout))
        statement.tap()
        statement.typeText("380")
        app.buttons["native.account.reconcile.save"].tap()
        XCTAssertTrue(statement.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(becomes { balance.label.contains("380.00") }, balance.label)
        XCTAssertTrue(becomes { opening.label.contains("500.00") }, opening.label)
        XCTAssertFalse(
            app.shellElement("native.chart.balanceHistory.lowest").exists, "The balance today is the lowest.")
        level.coordinate(withNormalizedOffset: .init(dx: 0, dy: 0.5)).tap()
        XCTAssertTrue(becomes { balance.label.contains("500.00") }, "The first day shows its balance: \(balance.label)")
        level.coordinate(withNormalizedOffset: .init(dx: 0, dy: 0.5)).tap()
        XCTAssertTrue(becomes { balance.label.contains("380.00") }, "A second tap shows today: \(balance.label)")
        attach(app, "Account page after a reconciliation", hierarchy: true)
    }

    func testWorkInsightDetailShowsTheHoursBar() async {
        let app = launchShell(
            ShellLaunch.english + ShellLaunch.fullOverview
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let insight = app.buttons["native.overview.insight.open"]
        revealNativeOverview(insight, in: app)
        insight.tap()
        XCTAssertTrue(app.buttons["native.overview.insight.edit"].waitForExistence(timeout: shellTimeout))
        let bar = app.shellElement("native.chart.hoursBar")
        let shown = bar.waitForExistence(timeout: shellTimeout)
        attach(app, "Work equivalent hours bar", hierarchy: true)
        XCTAssertTrue(shown, "The work insight detail must show the hours bar.")
        XCTAssertTrue(bar.label.contains("Paid hours"), "A filled bar names its end labels. Bar: \(bar.label)")
    }

    func testSubscriptionCostsPageShowsThePlanTheCalendarTheStreamAndTheWhatIf() async {
        let app = await openStore(opening: "500")
        for (name, amount) in [("Music", "10"), ("Video", "6"), ("Cloud", "4")] {
            await createSubscription(name, amount: amount, in: app)
        }
        openCostsPage(in: app)
        assertPlanByMonth(in: app)
        assertPlanBySubscription(in: app)
        assertCalendarSelection(in: app)
        assertWhatIf(in: app)
        assertChargeStream(in: app)
        assertPlanRows(in: app)
    }

    func testHiddenAmountsKeepTheChartNamesAndHideTheValues() async {
        let app = await openStore(opening: "500")
        await createSubscription("Hidden probe", amount: "10", in: app)
        setAmountsHidden(true, in: app)
        openCostsPage(in: app)
        assertHiddenLead(in: app)
        assertHiddenSections(in: app)
        assertHiddenRows(in: app)
    }
}

extension NativeChartTests {
    private func createBudget(in app: XCUIApplication) async {
        shellTabButton(.planning, in: app).tap()
        let new = revealRootMoreItem("native.budget.new", in: app)
        XCTAssertTrue(new.waitForExistence(timeout: shellTimeout))
        new.tap()
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Pace probe")
        await selectNativeBudgetEuro(after: name, raw: "Pace probe", in: app)
        let limit = app.textFields["native.budget.limit"]
        limit.tap()
        XCTAssertTrue(app.keyboards.keys["1"].waitForExistence(timeout: shellTimeout))
        limit.typeText("150")
        await completeNativeBudgetInput(limit, raw: "150", in: app, numeric: true)
        let save = app.buttons["native.budget.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready, "The budget save must be ready above the keyboard.")
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForNonExistence(timeout: shellTimeout))
    }

    private func assertPaceChart(in app: XCUIApplication) {
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        let readout = app.shellElement("native.chart.budgetPace.readout")
        XCTAssertTrue(readout.waitForExistence(timeout: shellTimeout), "The pace readout must load.")
        XCTAssertFalse(app.shellElement("native.chart.budgetPace.loading").exists)
        XCTAssertTrue(readout.label.contains("Spent"), "Readout label: \(readout.label)")
        let plot = app.shellElement("native.chart.budgetPace.plot")
        reveal(plot, in: app)
        XCTAssertTrue(plot.exists)
        attach(app, "Budget pace chart", hierarchy: true)
    }

    private func assertPaceDays(in app: XCUIApplication) {
        let link = app.shellElement("native.chart.budgetPace.list")
        reveal(link, in: app)
        link.tap()
        XCTAssertTrue(app.shellElement("native.chart.budgetPace.days").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["No spending in this period"].exists, "A new budget has no spending days.")
        attach(app, "Budget pace days list", hierarchy: false)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
    }

    private func assertPeriodStepper(in app: XCUIApplication) {
        let menu = app.shellElement("native.chart.budgetPace.period.menu")
        let previous = app.buttons["native.chart.budgetPace.period.previous"]
        let next = app.buttons["native.chart.budgetPace.period.next"]
        reveal(menu, in: app, upward: true)
        waitUntil("Both steps name the end that they reached.") {
            previous.label == "Earliest period" && next.label == "Current period"
        }
        XCTAssertFalse(previous.isEnabled, "Previous stops at the earliest period.")
        XCTAssertFalse(next.isEnabled, "Next stops at the current period when no later record exists.")
        let first = menu.label
        menu.tap()
        let other = app.buttons.matching(NSPredicate(format: "label != %@ AND label MATCHES %@", first, ".*[0-9].*"))
        XCTAssertTrue(other.firstMatch.waitForExistence(timeout: shellTimeout), "The menu must list the periods.")
        other.firstMatch.tap()
        waitUntil("Previous turns on after a later period is chosen.") {
            previous.isEnabled && previous.label == "Previous period"
        }
        XCTAssertNotEqual(menu.label, first, "The menu shows the chosen period.")
        XCTAssertFalse(next.isEnabled, "Next stays off beyond the latest period with a record.")
        attach(app, "Budget pace chart of a later period", hierarchy: false)
        for _ in 0..<14 { guard previous.isEnabled else { break }; previous.tap() }
        waitUntil("Previous leads back to the current period.") { menu.label == first }
    }
}

extension NativeChartTests {
    private func createSubscription(_ name: String, amount: String, in app: XCUIApplication) async {
        shellTabButton(.planning, in: app).tap()
        let create = revealRootMoreItem("native.subscription.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        create.tap()
        let custom = app.buttons["native.subscription.custom"]
        XCTAssertTrue(custom.waitForExistence(timeout: shellTimeout))
        custom.tap()
        let field = app.textFields["native.subscription.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText(name)
        app.shellElement("native.subscription.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let price = app.textFields["native.subscription.amount"]
        price.tap(); price.typeText(amount)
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
        XCTAssertTrue(app.shellElement("native.subscription.form").waitForNonExistence(timeout: shellTimeout))
    }

    private func setAmountsHidden(_ hidden: Bool, in app: XCUIApplication) {
        shellTabButton(.overview, in: app).tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: hidden ? "1" : "0")
        app.buttons["shell.sheet.close"].tap()
    }

    private func openCostsPage(in app: XCUIApplication) {
        shellTabButton(.planning, in: app).tap()
        let link = app.shellElement("native.subscription.costs")
        reveal(link, in: app)
        link.tap()
        XCTAssertTrue(app.shellElement("native.chart.subscriptionPlan").waitForExistence(timeout: shellTimeout))
    }

    private func assertPlanByMonth(in app: XCUIApplication) {
        let mode = app.segmentedControls["native.chart.subscriptionPlan.mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout), "The plan needs a mode control.")
        XCTAssertTrue(mode.buttons["By month"].isSelected)
        let readout = app.shellElement("native.chart.subscriptionPlan.readout")
        XCTAssertTrue(readout.exists)
        XCTAssertTrue(readout.label.contains("Average a month"), "Readout label: \(readout.label)")
        XCTAssertTrue(app.shellElement("native.chart.subscriptionPlan.plot").exists)
        XCTAssertTrue(app.shellElement("native.chart.subscriptionPlan.total").exists)
        let spokes = identifiers(in: app, prefix: "native.chart.subscriptionPlan.spoke.")
        XCTAssertEqual(spokes.count, 12, "One spoke for each of the 12 months: \(spokes.sorted())")
        attach(app, "Subscription plan by month", hierarchy: true)
    }

    private func assertPlanBySubscription(in app: XCUIApplication) {
        app.segmentedControls["native.chart.subscriptionPlan.mode"].buttons["By subscription"].tap()
        let readout = app.shellElement("native.chart.subscriptionPlan.readout")
        waitUntil("The By subscription readout names the largest.") {
            readout.label.contains("Largest") && !readout.label.contains("Average a month")
        }
        let prefix = "native.chart.subscriptionPlan.spoke."
        waitUntil("One spoke for each subscription.") { self.identifiers(in: app, prefix: prefix).count == 3 }
        let spoke = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
        spoke.tap()
        waitUntil("A spoke selects its subscription.") { spoke.isSelected && readout.label.contains("Planned amount") }
        let open = app.shellElement("native.chart.subscriptionPlan.open")
        reveal(open, in: app)
        attach(app, "Subscription plan by subscription with a selected spoke", hierarchy: false)
        open.tap()
        XCTAssertTrue(app.shellElement("native.subscription.detail").waitForExistence(timeout: shellTimeout))
        let history = app.shellElement("native.chart.priceHistory.plot")
        XCTAssertFalse(history.exists, "One priced term has no price history.")
        app.navigationBars.buttons.firstMatch.tap()
        let clear = app.buttons["Clear selection"]
        reveal(clear, in: app)
        clear.tap()
        reveal(readout, in: app, upward: true)
        waitUntil("Clearing the selection restores the readout at rest.") { readout.label.contains("Largest") }
    }

    private func assertCalendarSelection(in app: XCUIApplication) {
        reveal(app.shellElement("native.chart.renewalCalendar"), in: app)
        let prefix = "native.chart.renewalCalendar.tile."
        let first = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
        XCTAssertTrue(first.exists, "The calendar needs month tiles.")
        let tile = app.buttons[first.identifier]
        XCTAssertTrue(tile.label.contains("Music"), "By subscription names the largest: \(tile.label)")
        XCTAssertTrue(tile.label.contains("1 charge"), "Tile label: \(tile.label)")
        attach(app, "Renewal calendar", hierarchy: false)
        tile.tap()
        reveal(tile, in: app)
        XCTAssertTrue(tile.isSelected, "A tile selects its month.")
        XCTAssertTrue(tile.label.contains("3 charges"), "Tile label: \(tile.label)")
        let largest = tile.value as? String ?? ""
        XCTAssertTrue(largest.contains("Largest charge: Music"), "Tile value: \(largest)")
        let readout = app.shellElement("native.chart.subscriptionPlan.readout")
        reveal(readout, in: app, upward: true)
        XCTAssertTrue(readout.label.contains("Planned amount"), "Readout label: \(readout.label)")
        XCTAssertTrue(app.segmentedControls["native.chart.subscriptionPlan.mode"].buttons["By month"].isSelected)
        attach(app, "Subscription plan with a selected month", hierarchy: false)
        reveal(tile, in: app)
        tile.tap()
        reveal(tile, in: app)
        XCTAssertFalse(tile.isSelected, "A second tap clears the month.")
    }

    private func assertChargeStream(in app: XCUIApplication) {
        reveal(app.shellElement("native.chart.chargeStream"), in: app)
        let rows = identifiers(in: app, prefix: "native.chart.chargeStream.row.")
        XCTAssertEqual(rows.count, 3, "One stream row for each subscription: \(rows.sorted())")
        attach(app, "Charge stream", hierarchy: false)
    }

    private func assertWhatIf(in app: XCUIApplication) {
        let whatIf = app.shellElement("native.chart.whatIf")
        reveal(whatIf, in: app)
        XCTAssertFalse(app.shellElement("native.chart.subscriptionShare").exists, "No recorded base, no share rows.")
        let prompt = "Turn a subscription off to see the plan without it."
        XCTAssertEqual(whatIf.value as? String, prompt, "Every switch is on at first.")
        let toggles = app.switches.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.chart.whatIf.toggle."))
        let toggle = toggles.firstMatch
        reveal(toggle, in: app)
        setShellSwitch(toggle, to: "0")
        let prefix = "native.chart.renewalCalendar.tile."
        let tile = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
        reveal(tile, in: app, upward: true)
        waitUntil("The calendar drops the charges of the subscription.") { tile.label.contains("2 charges") }
        reveal(whatIf, in: app)
        waitUntil("Switching a subscription off headlines the saving.") {
            let headline = whatIf.value as? String ?? ""
            return headline.hasPrefix("Save ") && headline.contains("in 12 months")
        }
        XCTAssertTrue(whatIf.label.contains("saving"), "What-if label: \(whatIf.label)")
        let bars = ["current", "remaining"].map { app.shellElement("native.chart.whatIf." + $0).exists }
        add(text: "Queryable what-if bars (current, remaining): \(bars)", named: "What-if bar identifiers")
        attach(app, "What-if with a subscription switched off", hierarchy: false)
        reveal(toggle, in: app)
        setShellSwitch(toggle, to: "1")
    }

    private func assertPlanRows(in app: XCUIApplication) {
        reveal(app.shellElement("native.chart.subscriptionPlan.rows"), in: app)
        let period = app.segmentedControls["native.chart.subscriptionRows.period"]
        reveal(period, in: app)
        period.buttons["A month"].tap()
        let prefix = "native.chart.subscriptionPlan.row."
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout), "The plan lists its rows.")
        waitUntil("A month shows the average of each row.") { rows.firstMatch.label.contains("Average a month") }
        attach(app, "Subscription plan rows", hierarchy: false)
    }
}

extension NativeChartTests {
    private func assertHiddenLead(in app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["Amounts are hidden"].firstMatch.waitForExistence(timeout: shellTimeout))
        let total = app.shellElement("native.chart.subscriptionPlan.total")
        XCTAssertEqual(total.label, "Amounts are hidden", "The total keeps its place and hides its value.")
        for part in ["plot", "readout", "mode"] {
            let id = "native.chart.subscriptionPlan." + part
            XCTAssertFalse(app.shellElement(id).exists, "\(id) hides with the amounts.")
        }
        attach(app, "Hidden subscription costs page top", hierarchy: true)
    }

    private func assertHiddenSections(in app: XCUIApplication) {
        let sections: [(name: String, charts: [String])] = [
            ("Renewal calendar", ["native.chart.renewalCalendar"]),
            ("What if", ["native.chart.whatIf"]),
            ("Charge stream", ["native.chart.chargeStream"]),
            ("Share of the month", []),
        ]
        for section in sections {
            let header = app.staticTexts[section.name].firstMatch
            reveal(header, in: app)
            XCTAssertTrue(header.exists, "The section name \(section.name) stays in hidden mode.")
            for chart in section.charts {
                let found = identifiers(in: app, prefix: chart)
                XCTAssertTrue(found.isEmpty, "\(chart) hides with the amounts: \(found.sorted())")
            }
        }
        attach(app, "Hidden subscription costs page sections", hierarchy: false)
    }

    private func assertHiddenRows(in app: XCUIApplication) {
        reveal(app.shellElement("native.chart.subscriptionPlan.rows"), in: app)
        XCTAssertFalse(app.segmentedControls["native.chart.subscriptionRows.period"].exists)
        let prefix = "native.chart.subscriptionPlan.row."
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "The rows stay in hidden mode.")
        XCTAssertTrue(row.label.hasPrefix("Subscription 1,"), "Hidden mode names no subscription: \(row.label)")
        XCTAssertFalse(row.label.contains("Hidden probe"), "Row label: \(row.label)")
        XCTAssertFalse(row.label.contains("€"), "Row label: \(row.label)")
        attach(app, "Hidden subscription costs page rows", hierarchy: false)
        let page = app.shellElement("native.chart.subscriptionPlan")
        XCTAssertFalse(page.debugDescription.contains("€"), "Hidden mode shows no amount on the costs page.")
    }
}

extension NativeChartTests {
    private func openStore(opening: String) async -> XCUIApplication {
        launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Chart source", opening: opening), ShellLaunch.english)
    }

    private func identifiers(in app: XCUIApplication, prefix: String) -> Set<String> {
        let query = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
        return Set(query.allElementsBoundByIndex.map(\.identifier))
    }

    private func isOnScreen(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        guard element.exists else { return false }
        let window = app.windows.firstMatch.frame
        return element.frame.midY > window.minY + 110 && element.frame.midY < window.maxY - 100
    }

    private func reveal(
        _ element: XCUIElement, in app: XCUIApplication, upward: Bool = false,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        for _ in 0..<12 {
            if isOnScreen(element, in: app) { return }
            let above = element.exists && element.frame.midY < app.windows.firstMatch.frame.midY
            if above || (!element.exists && upward) { app.swipeDown() } else { app.swipeUp() }
        }
        XCTAssertTrue(isOnScreen(element, in: app), "The element must scroll into view.", file: file, line: line)
    }

    private func becomes(_ condition: @escaping @MainActor () -> Bool) -> Bool {
        let predicate = NSPredicate { _, _ in MainActor.assumeIsolated { condition() } }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        return XCTWaiter.wait(for: [expectation], timeout: shellTimeout) == .completed
    }

    private func waitUntil(_ message: String, _ condition: @escaping @MainActor () -> Bool) {
        XCTAssertTrue(becomes(condition), message)
    }

    private func add(text: String, named name: String) {
        let note = XCTAttachment(string: text)
        note.name = name
        note.lifetime = .keepAlways
        add(note)
    }

    private func attach(_ app: XCUIApplication, _ name: String, hierarchy: Bool) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
        if hierarchy { add(text: app.debugDescription, named: name + " hierarchy") }
    }
}

extension NativeChartTests {
    func testBudgetDetailShowsItsLimitInLifeTime() async {
        let app = await openStoreInLifeTime()
        await createBudget(in: app)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
        XCTAssertTrue(revealLazyRow(row, in: app), "The saved budget must be a Planning row.")
        row.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        let limit = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Limit"))
            .firstMatch
        for _ in 0..<6 { guard !limit.exists || !limit.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        attach(app, "Budget detail limit, life time", hierarchy: true)
        XCTAssertFalse(limit.label.contains("€"), limit.label)
        XCTAssertTrue(limit.label.contains("hour"), limit.label)
        let spending = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Spent, "))
            .firstMatch
        for _ in 0..<8 { guard !spending.exists || !spending.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(spending.waitForExistence(timeout: shellTimeout))
        attach(app, "Budget detail period rows, life time", hierarchy: true)
        XCTAssertFalse(spending.label.contains("€"), spending.label)
        XCTAssertTrue(spending.label.contains("minute") || spending.label.contains("hour"), spending.label)
    }

    func testBudgetKeepsMoneyWithoutAnEarningBasis() async {
        let store = UUID().uuidString
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Chart source", opening: "500"), store: store,
            ShellLaunch.english + ["-dev.po4yka.veyrandi.display.lifeTimeUnit.\(store)", "YES"])
        let money = app.buttons["shell.unitSwitch.money"]
        XCTAssertTrue(money.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(money.isSelected, "With no earning basis the chosen time unit falls back to money.")
        await createBudget(in: app)
        selectShellRoot(.planning, in: app)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
        XCTAssertTrue(revealLazyRow(row, in: app), "The saved budget must be a Planning row.")
        row.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        let limit = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Limit"))
            .firstMatch
        for _ in 0..<6 { guard !limit.exists || !limit.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        attach(app, "Budget detail limit, no earning basis", hierarchy: false)
        XCTAssertTrue(limit.label.contains("€"), limit.label)
        XCTAssertFalse(limit.label.contains("hour") || limit.label.contains("day"), limit.label)
        app.terminate()
        app.launchArguments =
            ShellLaunch.english + [
                "-dev.po4yka.veyrandi.display.lifeTimeUnit.\(store)", "YES", "-native-test-store", store,
                "-native-test-pay-rate", "20", "EUR",
            ]
        app.launch()
        let time = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(time.isSelected, "The stored time unit applies once a basis exists.")
    }

    func testSubscriptionWhatIfStatesTheSavingInLifeTime() async {
        let app = await openStoreInLifeTime()
        await createSubscription("Time probe", amount: "10", in: app)
        openCostsPage(in: app)
        let total = app.shellElement("native.chart.subscriptionPlan.total")
        XCTAssertTrue(total.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(total.label.hasSuffix(" hours") && !total.label.contains("€"), total.label)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.chart.subscriptionPlan.row.")
        ).firstMatch
        reveal(row, in: app)
        XCTAssertTrue(row.label.contains(" hours") && !row.label.contains("€"), row.label)
        let whatIf = app.shellElement("native.chart.whatIf")
        reveal(whatIf, in: app, upward: true)
        let toggle = app.switches.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.chart.whatIf.toggle.")
        ).firstMatch
        reveal(toggle, in: app)
        XCTAssertTrue(toggle.label.contains("Planned ") && !toggle.label.contains("€"), toggle.label)
        setShellSwitch(toggle, to: "0")
        reveal(whatIf, in: app, upward: true)
        let saved = becomes { (whatIf.value as? String ?? "").hasPrefix("Save ") }
        let headline = whatIf.value as? String ?? ""
        XCTAssertTrue(saved, "Switching a subscription off headlines the saving. Value: \(headline)")
        XCTAssertNotNil(
            headline.range(
                of: "^Save [0-9.]+ hours in 12 months, about [0-9]+ minutes a month$", options: .regularExpression),
            headline)
        XCTAssertFalse(headline.contains("€"), headline)
        attach(app, "Subscription what-if, life time", hierarchy: true)
    }

    private func openStoreInLifeTime() async -> XCUIApplication {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Chart source", opening: "500"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        return app
    }
}
