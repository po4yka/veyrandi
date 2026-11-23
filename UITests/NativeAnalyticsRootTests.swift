import XCTest

/// The Analytics root is the entry to its reports. Each report stays in the Analytics stack and reads the chosen scope.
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
        reveal(element, in: app)
        XCTAssertTrue(element.isHittable, "\(identifier) must exist")
        element.tap()
    }

    /// A `List` loads a row only near the visible area, so a lower row exists only after the list scrolls to it.
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<15 where !(element.exists && element.isHittable) {
            app.swipeUp()
            _ = element.waitForExistence(timeout: 1)
        }
    }

    private func back(in app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    func testLeadChangesScopeAndTheCurrentPeriodCommandIsDisabledAtTheCurrentPeriod() {
        let app = launchAnalytics()
        XCTAssertTrue(app.shellElement("native.analytics.expense").waitForExistence(timeout: shellTimeout))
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
        // The Week range names its period by week, and its earlier periods keep a label.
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

    func testCashFlowReportReusesTheOverviewComponentAndStaysInAnalytics() {
        let app = launchAnalytics()
        open("native.analytics.report.cashFlow", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.cashFlow").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        open("native.overview.days", in: app)
        XCTAssertTrue(
            app.shellElement("native.analytics.cashFlow").waitForNonExistence(timeout: shellTimeout),
            "The days list must push over the report.")
        back(in: app)
        XCTAssertTrue(app.shellElement("native.analytics.cashFlow").waitForExistence(timeout: shellTimeout))
        back(in: app)
        XCTAssertTrue(
            app.shellElement("native.analytics.report.cashFlow").waitForExistence(timeout: shellTimeout),
            "Back from a report must return to the Analytics root, not Overview.")
    }

    /// The story month can differ from the Analytics scope. The Cash flow link of a story moves the scope first.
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
        for _ in 0..<15 where !(caption.exists && caption.isHittable) { app.swipeDown() }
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
                NSPredicate(format: "label CONTAINS %@", "Expense rose")
            ).firstMatch.exists)
    }

    func testPurchaseEntriesOpenInsideTheAnalyticsStack() {
        let app = launchAnalytics()
        open("native.analytics.reviews", in: app)
        XCTAssertTrue(app.shellElement("native.purchases").waitForExistence(timeout: shellTimeout))
        back(in: app)
        open("native.analytics.patterns", in: app)
        XCTAssertTrue(app.navigationBars["Spending patterns"].waitForExistence(timeout: shellTimeout))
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
