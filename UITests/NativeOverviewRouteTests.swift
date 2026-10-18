import XCTest

/// Overview drill-downs are typed routes: a recalculation of the same month refreshes a pushed page instead of
/// popping it or changing its subject.
@MainActor
final class NativeOverviewRouteTests: XCTestCase {
    func testDayRecordsPageSurvivesBackgroundAndForeground() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let slider = app.sliders["native.overview.daySelection"]
        reveal(slider, in: app)
        slider.adjust(toNormalizedSliderPosition: 1)
        let records = app.buttons["native.overview.day.records"]
        XCTAssertTrue(records.waitForExistence(timeout: shellTimeout))
        reveal(records, in: app)
        records.tap()
        let sources = app.shellElement("native.overview.sources")
        XCTAssertTrue(sources.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["Operations"].exists, "The day records page must show its title.")

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: shellTimeout), "The app must enter the background.")
        app.activate()
        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: shellTimeout), "The app must return to the foreground.")

        XCTAssertTrue(
            app.navigationBars["Operations"].waitForExistence(timeout: shellTimeout),
            "Returning to the foreground must keep the day records page on top.")
        XCTAssertTrue(sources.exists, "The day records list must still be shown.")
        XCTAssertFalse(app.segmentedControls["native.overview.mode"].isHittable, "The Overview root must stay below.")
    }

    func testTripDetailStaysOnTheSameTripAfterClosingIt() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let card = app.buttons["native.overview.trip.card"]
        reveal(card, in: app)
        card.tap()
        let detail = app.shellElement("native.overview.trip.detail")
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["Tbilisi trip"].exists, "The detail must show the demo trip.")
        let close = app.buttons["Close trip or event"]
        reveal(close, in: app)
        close.tap()

        XCTAssertTrue(
            app.buttons["Reopen trip or event"].waitForExistence(timeout: shellTimeout),
            "Closing the trip must keep its detail open and offer to reopen it.")
        XCTAssertTrue(detail.exists, "The detail of the same trip must stay on top.")
        XCTAssertTrue(app.navigationBars["Tbilisi trip"].exists)
        XCTAssertFalse(card.isHittable, "The Overview root must stay below the detail.")
    }

    func testHistoryRunPushDoesNotCancelARunningGeneration() async {
        let app = await launchAcceptedShell(ShellLaunch.english + ["-native-test-analysis", "slow"])
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.context").waitForExistence(timeout: shellTimeout))
        await generateSummary(in: app)
        XCTAssertTrue(app.shellElement("native.analysis.completed").waitForExistence(timeout: shellTimeout))
        let history = app.buttons
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.history.run.")).firstMatch
        XCTAssertTrue(history.waitForExistence(timeout: shellTimeout), "The first run must be in the history.")

        let newRequest = app.buttons["native.analysis.newRequest"]
        reveal(newRequest, in: app)
        newRequest.tap()
        await generateSummary(in: app)
        let cancel = app.buttons["native.analysis.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: shellTimeout), "The second run must be running.")
        reveal(history, in: app)
        history.tap()
        XCTAssertTrue(app.navigationBars["Analysis history"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch.tap()

        XCTAssertTrue(
            app.shellElement("native.analysis.completed").waitForExistence(timeout: 40),
            "Opening a history run must not cancel the running generation.")
    }

    private func generateSummary(in app: XCUIApplication) async {
        let review = app.buttons["native.analysis.review"]
        let unit = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.unit."))
            .firstMatch
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        // A new request keeps the chosen account, so only a switch that is off is tapped.
        if unit.value as? String != "1" { setShellSwitch(unit, to: "1") }
        let consent = app.switches["native.analysis.consent"]
        if consent.value as? String != "1" { setShellSwitch(consent, to: "1") }
        for _ in 0..<4 where !review.isHittable { app.swipeUp() }
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready)
        review.tap()
        let generate = app.buttons["native.analysis.generate"]
        XCTAssertTrue(generate.waitForExistence(timeout: shellTimeout))
        for _ in 0..<4 where !generate.isHittable { app.swipeUp() }
        generate.tap()
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<16 {
            if element.exists && element.isHittable { return }
            if element.exists && element.frame.maxY < app.frame.midY { app.swipeDown() } else { app.swipeUp() }
        }
        XCTAssertTrue(element.exists && element.isHittable)
    }
}
