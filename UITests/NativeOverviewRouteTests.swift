import XCTest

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
        XCTAssertTrue(waitForBackground(app), "The app must enter the background.")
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
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
        askNativeQuestion("First question", in: app)
        let sentences = app.staticTexts.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence."))
        XCTAssertTrue(sentences.firstMatch.waitForExistence(timeout: shellTimeout))
        let history = app.buttons["native.analysis.runs"]
        XCTAssertTrue(history.waitForExistence(timeout: shellTimeout), "The first run must open from the lead.")

        askNativeQuestion("Second question", in: app)
        let progress = app.shellElement("native.analysis.progress")
        XCTAssertTrue(progress.waitForExistence(timeout: shellTimeout), "The second run must be running.")
        reveal(history, in: app)
        history.tap()
        let run = app.buttons
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.history.run.")).firstMatch
        XCTAssertTrue(run.waitForExistence(timeout: shellTimeout), "The first run must be in Analysis runs.")
        run.tap()
        XCTAssertTrue(app.navigationBars["Analysis run"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Analysis runs"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch.tap()

        let finished = NSPredicate(format: "count == 2")
        await fulfillment(of: [expectation(for: finished, evaluatedWith: sentences)], timeout: 40)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        let composer = app.textFields["native.analysis.composer"]
        for _ in 0..<16 {
            let isClear = !composer.exists || element.frame.maxY <= composer.frame.minY
            if element.exists && element.isHittable && isClear { return }
            if element.exists && element.frame.maxY < app.frame.midY { app.swipeDown() } else { app.swipeUp() }
        }
        XCTAssertTrue(element.exists && element.isHittable)
    }

    func testPlanningTripCardOpensTheTripOnPlanning() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        app.shellRootControl(.planning).tap()
        XCTAssertTrue(app.shellElement("shell.root.planning").waitForExistence(timeout: shellTimeout))
        let card = app.buttons["native.planning.trip.card"]
        reveal(card, in: app)
        card.tap()
        XCTAssertTrue(
            app.shellElement("native.overview.trip.detail").waitForExistence(timeout: shellTimeout),
            "The trip card on Planning must open the trip.")
        XCTAssertTrue(app.navigationBars["Tbilisi trip"].exists, "The detail must show the demo trip.")
        XCTAssertFalse(card.isHittable, "The Planning root must stay below the trip.")
    }
}
