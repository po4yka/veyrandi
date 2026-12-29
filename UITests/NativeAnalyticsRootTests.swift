import XCTest

@MainActor
final class NativeAnalyticsRootTests: XCTestCase {
    private func launchAnalytics() -> XCUIApplication {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(app.segmentedControls["native.analytics.range"].waitForExistence(timeout: shellTimeout))
        return app
    }

    private func open(_ identifier: String, in app: XCUIApplication) {
        let element = app.shellElement(identifier)
        XCTAssertTrue(reveal(element, in: app), "\(identifier) must be clear of the bars at the bottom")
        element.tap()
    }

    @discardableResult
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let bars = [app.tabBars.firstMatch]
        func clear() -> Bool {
            guard element.exists, element.isHittable else { return false }
            let window = app.windows.firstMatch.frame
            let top =
                bars.filter { $0.exists && !$0.frame.isEmpty && $0.frame.minY > window.midY }.map(\.frame.minY).min()
                ?? window.maxY
            return element.frame.maxY <= top
        }
        for _ in 0..<15 {
            guard !clear() else { return true }
            app.swipeUp()
            _ = element.waitForExistence(timeout: 1)
        }
        return clear()
    }

    private func back(in app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    func testLeadChangesScopeAndTheCurrentPeriodCommandIsDisabledAtTheCurrentPeriod() {
        let app = launchAnalytics()
        XCTAssertTrue(app.shellElement("native.analytics.expense").waitForExistence(timeout: shellTimeout))
        recordShellMenuOrigin(in: app)
        app.buttons["native.analytics.period"].tap()
        let currentPeriod = app.buttons["Current period"]
        XCTAssertTrue(currentPeriod.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(currentPeriod.isEnabled, "Current period is disabled while the current period is selected.")
        dismissShellMenu(currentPeriod, root: .analytics, in: app)
        let caption = app.shellElement("native.analytics.caption")
        XCTAssertTrue(caption.waitForExistence(timeout: shellTimeout))
        let month = caption.label
        let period = app.buttons["native.analytics.period"]
        let monthValue = period.value as? String ?? ""
        app.segmentedControls["native.analytics.range"].buttons["Week"].tap()
        expectation(for: NSPredicate(format: "label != %@", month), evaluatedWith: caption)
        waitForExpectations(timeout: shellTimeout)
        expectation(for: NSPredicate(format: "value != %@", monthValue), evaluatedWith: period)
        waitForExpectations(timeout: shellTimeout)
        let earlier = app.buttons["native.analytics.period.1"]
        XCTAssertTrue(earlier.waitForExistence(timeout: shellTimeout), "The Week range must show earlier periods.")
        XCTAssertFalse(earlier.label.isEmpty, "An earlier week must carry a label.")
        XCTAssertFalse(
            app.shellElement("native.analytics.weekOverWeek").exists, "The Week view has no week comparison.")
        app.segmentedControls["native.analytics.range"].buttons["Year"].tap()
        XCTAssertTrue(app.shellElement("native.analytics.expense").waitForExistence(timeout: shellTimeout))
    }

    func testFirstExpenseOpensItsRecordAndSingleCategoryWithoutAComparisonChart() {
        let book = NativeTestBook(currency: "EUR").account("Everyday", opening: "50")
            .category("Groceries").expense("4.50", account: "Everyday", category: "Groceries", note: "Market")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let record = app.buttons["native.overview.firstRecord"]
        XCTAssertTrue(record.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(record.label.contains("Market"))
        XCTAssertFalse(app.segmentedControls["native.overview.mode"].exists)
        record.tap()
        XCTAssertTrue(app.buttons["native.transaction.edit"].waitForExistence(timeout: shellTimeout))
        back(in: app)
        selectShellRoot(.analytics, in: app)
        let category = app.buttons["native.analytics.singleCategory"]
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(category.label, "Groceries")
        XCTAssertFalse(app.shellElement("native.analytics.subscriptions").exists)
        XCTAssertFalse(app.shellElement("native.analytics.missingRates").exists)
        XCTAssertFalse(app.shellElement("native.analytics.spectrum.caption").exists)
        XCTAssertFalse(app.shellElement("native.analytics.spectrum").exists)
        category.tap()
        XCTAssertTrue(app.shellElement("native.analytics.categorySummary").waitForExistence(timeout: shellTimeout))
        let source = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.overview.source."))
        XCTAssertTrue(source.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(source.count, 1)
        XCTAssertTrue(source.firstMatch.label.contains("Market"))
    }

    func testCategoryPageComparesTheSameDaysAndSelectsOneDay() throws {
        let month = try XCTUnwrap(Calendar.current.dateInterval(of: .month, for: .now)?.start)
        let previous = try XCTUnwrap(Calendar.current.date(byAdding: .month, value: -1, to: month))
        let daysAgo = try XCTUnwrap(Calendar.current.dateComponents([.day], from: previous, to: .now).day)
        let book = NativeTestBook(currency: "EUR").account("Everyday", opening: "50", openedDaysAgo: daysAgo)
            .category("Groceries").expense("20", category: "Groceries", daysAgo: daysAgo)
            .expense("4.50", category: "Groceries", note: "Market").expense("3", category: "Groceries")
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.analytics, in: app)
        open("native.analytics.singleCategory", in: app)
        XCTAssertTrue(app.navigationBars["Groceries"].waitForExistence(timeout: shellTimeout))
        let gather = app.shellElement("native.category.gather")
        XCTAssertTrue(gather.waitForExistence(timeout: shellTimeout))
        let summary = app.shellElement("native.analytics.categorySummary")
        XCTAssertTrue(summary.label.contains("12.50") && summary.label.contains("less than in"), summary.label)
        gather.tap()
        let clear = app.buttons["native.category.clear"]
        XCTAssertTrue(clear.waitForExistence(timeout: shellTimeout), "A tap on the mark must select a day.")
        XCTAssertFalse(summary.label.contains("less than in"), summary.label)
        XCTAssertTrue((gather.value as? String ?? "").contains("2 records"), "The mark must speak the day.")
        clear.tap()
        XCTAssertTrue(clear.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(summary.label.contains("less than in"), summary.label)
    }

    func testOneCategoryWithoutARateExplainsTheGapAndOpensTheRateEditor() {
        let book = NativeTestBook(currency: "EUR").account("Everyday", opening: "50")
            .account("Card", currency: "USD", opening: "200")
            .category("Groceries").expense("4.50", account: "Card", category: "Groceries")
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.analytics, in: app)
        let notice = app.shellElement("native.analytics.missingRates")
        let addRate = app.buttons["native.analytics.addRate"]
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(notice.label.contains("no current rate"), notice.label)
        XCTAssertTrue(notice.label.contains("USD"), notice.label)
        XCTAssertTrue(addRate.exists)
        XCTAssertFalse(app.shellElement("native.analytics.spectrum").exists)
        openShellMoreMenu(root: .analytics, in: app).tap()
        XCTAssertTrue(notice.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(addRate.exists)
        XCTAssertEqual(app.shellElement("native.analytics.expense").label, "Amounts are hidden")
        openShellMoreMenu(root: .analytics, in: app).tap()
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout))
        open("native.analytics.singleCategory", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.categorySummary").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(notice.label.contains("USD"), notice.label)
        open("native.analytics.addRate", in: app)
        let source = app.shellElement("native.settings.manualRate.source")
        let target = app.shellElement("native.settings.manualRate.destination")
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(source.label.contains("USD") || source.value as? String == "USD", source.label)
        XCTAssertTrue(target.label.contains("EUR") || target.value as? String == "EUR", target.label)
        XCTAssertFalse(app.buttons["native.settings.manualRate.save"].isEnabled)
    }

    func testAccessibilityTextKeepsEachRangeAvailable() {
        let book = NativeTestBook(currency: "EUR").account("Everyday", openedDaysAgo: 40).expense("8")
        let app = launchPreparedShell(book, ShellLaunch.english + ShellLaunch.largestText)
        selectShellRoot(.analytics, in: app)
        let range = app.shellElement("native.analytics.range")
        XCTAssertTrue(range.waitForExistence(timeout: shellTimeout))
        let period = app.buttons["native.analytics.period"]
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
        let current = period.value as? String ?? ""
        period.tap()
        let previous = app.buttons["native.analytics.period.1"]
        XCTAssertTrue(previous.waitForExistence(timeout: shellTimeout))
        previous.tap()
        expectation(for: NSPredicate(format: "value != %@", current), evaluatedWith: period)
        waitForExpectations(timeout: shellTimeout)
        let month = period.value as? String ?? ""
        range.tap()
        let year = app.buttons["Year"]
        XCTAssertTrue(year.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["Week"].exists)
        XCTAssertTrue(app.buttons["Month"].exists)
        year.tap()
        expectation(for: NSPredicate(format: "value != %@", month), evaluatedWith: period)
        waitForExpectations(timeout: shellTimeout)
    }

    func testSpectrumSpeaksEachShareAndOpensTheRecordsOfACategory() {
        let app = launchAnalytics()
        let first = app.buttons["lumen.spectrum.group.0"]
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout), "The lead must show the spectrum.")
        let value = first.value as? String ?? ""
        XCTAssertFalse(first.label.isEmpty, "A group must speak its category name.")
        XCTAssertTrue(value.contains("%"), "A group must speak its percent: \(value)")
        XCTAssertTrue(value.contains("euro"), "A group must speak its full currency name: \(value)")
        let percents = (0..<5).compactMap { index -> Int? in
            let group = app.buttons["lumen.spectrum.group.\(index)"]
            guard group.exists, let text = group.value as? String, let part = text.split(separator: ",").last
            else { return nil }
            return Int(part.filter(\.isNumber))
        }
        XCTAssertEqual(percents.reduce(0, +), 100, "The whole percents must add up to 100: \(percents)")
        first.tap()
        XCTAssertTrue(
            app.shellElement("native.category.page").waitForExistence(timeout: shellTimeout),
            "A tap on a group must open the page of its category.")
        back(in: app)
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout), "The spectrum keeps no selection after the tap.")
    }

    func testCategoryListOpensSourceRecordsWithOneTapAndKeepsTheCustomRange() {
        let app = launchAnalytics()
        let other = app.buttons["lumen.spectrum.group.4"]
        XCTAssertTrue(other.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(other.label, "Other")
        other.tap()
        let filters = app.buttons["native.analytics.filters"]
        XCTAssertTrue(filters.waitForExistence(timeout: shellTimeout))
        filters.tap()
        let custom = app.shellElement("native.analytics.filter.custom")
        XCTAssertTrue(custom.waitForExistence(timeout: shellTimeout))
        setShellSwitch(custom, to: "1")
        app.buttons["Done"].tap()
        let period = app.buttons["native.analytics.filter.period"]
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
        let applied = period.label
        open("native.categories.recordLink.0", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.categorySummary").waitForExistence(timeout: shellTimeout))
        let records = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.overview.source."))
        XCTAssertTrue(revealLazyRow(records.firstMatch, in: app))
        back(in: app)
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(period.label, applied)
        period.tap()
        XCTAssertTrue(period.waitForNonExistence(timeout: shellTimeout))
    }

    func testSwipeThatStartsOnTheSpectrumFanScrollsTheRootAndOpensNoPage() {
        let app = launchAnalytics()
        let mark = app.shellElement("native.analytics.spectrum")
        XCTAssertTrue(mark.waitForExistence(timeout: shellTimeout), "The lead must show the spectrum.")
        XCTAssertTrue(app.buttons["lumen.spectrum.group.0"].waitForExistence(timeout: shellTimeout))
        let before = mark.frame
        let start = mark.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -200)), withVelocity: .default,
            thenHoldForDuration: 0.2)
        XCTAssertFalse(
            app.shellElement("native.category.page").waitForExistence(timeout: 1.5),
            "A swipe that starts on the fan must open no page.")
        XCTAssertTrue(
            !mark.exists || mark.frame.minY < before.minY - 80,
            "A swipe that starts on the fan must scroll the root: before \(before), after \(mark.frame).")
    }

    func testCashFlowReportReusesTheOverviewComponentAndStaysInAnalytics() {
        let app = launchAnalytics()
        open("native.analytics.report.cashFlow", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.cashFlow").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let day = app.sliders["native.overview.daySelection"]
        reveal(day, in: app)
        day.adjust(toNormalizedSliderPosition: 1)
        XCTAssertTrue(app.buttons["native.overview.day.records"].waitForExistence(timeout: shellTimeout))
        open("native.overview.days", in: app)
        XCTAssertTrue(
            app.shellElement("native.analytics.cashFlow").waitForNonExistence(timeout: shellTimeout),
            "The days list must push over the report.")
        back(in: app)
        XCTAssertTrue(
            app.shellElement("native.analytics.cashFlow").waitForExistence(timeout: shellTimeout),
            "With a selected day, the days list must open one page, so Back returns to the report.")
        open("native.overview.day.records", in: app)
        XCTAssertTrue(
            app.navigationBars["Operations"].waitForExistence(timeout: shellTimeout),
            "The operations of the day must open with no other page on top.")
        back(in: app)
        XCTAssertTrue(app.shellElement("native.analytics.cashFlow").waitForExistence(timeout: shellTimeout))
        assertTheChartSelectsADayAndKeepsThePage(in: app)
        assertTheSmallerCategoriesOpenOnePage(in: app)
        back(in: app)
        XCTAssertTrue(
            app.shellElement("native.analytics.report.cashFlow").waitForExistence(timeout: shellTimeout),
            "Back from a report must return to the Analytics root, not Overview.")
    }

    private func assertTheChartSelectsADayAndKeepsThePage(in app: XCUIApplication) {
        let chart = app.shellElement("native.overview.dailyChart")
        lifeReveal(chart, in: app)
        centerChart(chart, in: app)
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)).tap()
        XCTAssertTrue(
            app.shellElement("native.overview.day.amount").waitForExistence(timeout: shellTimeout),
            "A tap on the chart selects a day.")
        let day = app.sliders["native.overview.daySelection"]
        let tapped = day.value as? String
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
            .press(forDuration: 0.5, thenDragTo: chart.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)))
        XCTAssertTrue(
            app.shellElement("native.analytics.cashFlow").exists, "A hold and a drag do not close the pushed page.")
        XCTAssertNotEqual(day.value as? String, tapped, "The drag moves the selection.")
    }

    private func assertTheSmallerCategoriesOpenOnePage(in app: XCUIApplication) {
        let flow = app.segmentedControls["native.overview.mode"].buttons["Flow"]
        for _ in 0..<5 where !flow.isHittable { app.swipeDown() }
        flow.tap()
        let other = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Other, ")).firstMatch
        reveal(other, in: app)
        other.tap()
        XCTAssertTrue(app.navigationBars["Other"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.overview.sources.total").label.contains("118.00"))
        back(in: app)
        XCTAssertTrue(app.shellElement("native.analytics.cashFlow").waitForExistence(timeout: shellTimeout))
    }

    func testStoryCashFlowLinkMovesTheScopeToTheStoryMonth() {
        let app = launchAnalytics()
        let caption = app.shellElement("native.analytics.caption")
        XCTAssertTrue(caption.waitForExistence(timeout: shellTimeout))
        let month = caption.label
        XCTAssertTrue(movePeriod("native.analytics.period", .earlier(fromIndex: 0), in: app))
        expectation(for: NSPredicate(format: "label != %@", month), evaluatedWith: caption)
        waitForExpectations(timeout: shellTimeout)
        open("native.analytics.story.current", in: app)
        XCTAssertTrue(app.shellElement("native.story.page").waitForExistence(timeout: shellTimeout))
        open("native.story.cashFlow", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.cashFlow").waitForExistence(timeout: shellTimeout))
        back(in: app)
        XCTAssertTrue(app.shellElement("native.story.page").waitForExistence(timeout: shellTimeout))
        back(in: app)
        for _ in 0..<15 {
            guard !(caption.exists && caption.isHittable) else { break }
            app.swipeDown()
        }
        XCTAssertEqual(caption.label, month, "The scope is the month of the story, not the month before it.")
    }

    func testCategoriesReportFiltersByAccountAndTheChipRemovesIt() {
        let app = launchAnalytics()
        open("native.analytics.report.categories", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.categories").waitForExistence(timeout: shellTimeout))
        let account = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analytics.account.")
        ).firstMatch
        reveal(account, in: app)
        XCTAssertTrue(account.isHittable, "The report must list its accounts.")
        account.tap()
        let chip = app.buttons["native.analytics.filter.account"]
        XCTAssertTrue(chip.waitForExistence(timeout: shellTimeout), "An account row applies the account as a filter.")
        reveal(chip, in: app)
        chip.tap()
        XCTAssertTrue(chip.waitForNonExistence(timeout: shellTimeout))
    }

    func testTheClothSelectsACategoryByItsBandAndByItsIcon() {
        let app = launchAnalytics()
        open("native.analytics.report.categories", in: app)
        let cloth = app.shellElement("native.analytics.categories.cloth")
        XCTAssertTrue(cloth.waitForExistence(timeout: shellTimeout))
        let total = app.shellElement("native.analytics.categories.total")
        let row = app.buttons["native.categories.recordLink.0"]
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        let name = row.label.components(separatedBy: ",")[0]
        XCTAssertFalse(total.label.contains(name), total.label)
        let whole = total.label
        let base = cloth.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.97))
        base.tap()
        XCTAssertTrue(
            row.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout), "The row of the band is selected.")
        XCTAssertTrue(total.label.contains(name), total.label)
        cloth.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.1)).tap()
        XCTAssertTrue(row.wait(for: \.isSelected, toEqual: false, timeout: shellTimeout))
        XCTAssertFalse(total.label.contains(name), total.label)
        XCTAssertNotEqual(total.label, whole, "The icon of another category selects it.")
        base.tap()
        XCTAssertTrue(total.wait(for: \.label, toEqual: whole, timeout: shellTimeout), total.label)
    }

    func testAHoldAndDragOnTheClothKeepsThePage() {
        let app = launchAnalytics()
        open("native.analytics.report.categories", in: app)
        let cloth = app.shellElement("native.analytics.categories.cloth")
        XCTAssertTrue(cloth.waitForExistence(timeout: shellTimeout))
        let total = app.shellElement("native.analytics.categories.total")
        let whole = total.label
        for _ in 0..<3 {
            cloth.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
                .press(forDuration: 0.5, thenDragTo: cloth.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
            XCTAssertTrue(cloth.exists, "A hold and a drag do not close the pushed page.")
        }
        XCTAssertTrue(
            total.wait(for: \.label, toEqual: whole, timeout: shellTimeout), "The end of the period returns to today.")
    }

    func testComparePeriodsOpensTheComparisonAndHiddenStateHidesItsFigures() {
        let app = launchAnalytics()
        _ = openShellMoreMenu(root: .analytics, in: app)
        let compare = app.shellElement("native.analytics.comparePeriods")
        XCTAssertTrue(compare.waitForExistence(timeout: shellTimeout))
        compare.tap()
        XCTAssertTrue(app.shellElement("native.analytics.comparison").waitForExistence(timeout: shellTimeout))
        back(in: app)

        openShellMoreMenu(root: .analytics, in: app).tap()
        XCTAssertEqual(
            app.shellElement("native.analytics.expense").label, "Amounts are hidden",
            "Hidden mode must hide the expense figure.")
        XCTAssertFalse(
            app.descendants(matching: .any).matching(
                NSPredicate(format: "label CONTAINS %@", "Spending rose")
            ).firstMatch.exists)
    }

    func testPurchaseEntriesOpenInsideTheAnalyticsStack() {
        let app = launchAnalytics()
        open("native.analytics.reviews", in: app)
        XCTAssertTrue(app.shellElement("native.purchases").waitForExistence(timeout: shellTimeout))
        back(in: app)
        open("native.analytics.patterns", in: app)
        XCTAssertTrue(app.navigationBars["Purchase patterns"].waitForExistence(timeout: shellTimeout))
        back(in: app)
        XCTAssertTrue(app.shellElement("native.analytics.patterns").waitForExistence(timeout: shellTimeout))
    }

    func testInsightsOpenTheirBasisPageInThePersonalSpace() {
        let app = launchAnalytics()
        open("native.analytics.subscriptions", in: app)
        XCTAssertTrue(app.navigationBars["Subscription costs"].waitForExistence(timeout: shellTimeout))
        back(in: app)
        XCTAssertTrue(app.shellElement("native.analytics.subscriptions").waitForExistence(timeout: shellTimeout))
    }
}
