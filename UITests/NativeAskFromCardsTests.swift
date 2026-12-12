import XCTest

@MainActor
final class NativeAskFromCardsTests: XCTestCase {
    private func launch() -> XCUIApplication {
        launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-analysis", "ready",
            ])
    }

    private func askScope(_ app: XCUIApplication) -> XCUIElement {
        let scope = app.shellElement("native.analysis.scope")
        XCTAssertTrue(scope.waitForExistence(timeout: shellTimeout), "Ask about this must open Ask AI.")
        XCTAssertFalse(app.buttons["native.analysis.send"].isEnabled)
        XCTAssertFalse(app.shellElement("native.analysis.prepared").exists)
        return scope
    }

    private func show(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            guard !(element.exists && element.isHittable) else { break }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element)")
    }

    func testTheWorkCardOnOverviewAsksInAnalyticsWithNothingSent() {
        let app = launch()
        let ask = app.buttons["native.overview.insight.ask"]
        show(ask, in: app)
        XCTAssertEqual(ask.label, "Ask about this")
        ask.tap()
        let scope = askScope(app)
        XCTAssertTrue(scope.label.contains("Work equivalent"), scope.label)
        XCTAssertTrue(scope.label.contains("Net pay"), scope.label)
        XCTAssertTrue(scope.label.contains("Sep") && scope.label.contains("2026"), scope.label)
        XCTAssertFalse(scope.label.contains("Accounts:"), scope.label)
        XCTAssertTrue(app.shellRootControl(.analytics).isSelected, "Ask AI opens in Analytics.")
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn."))
                .firstMatch.exists, "Nothing is sent until the person asks.")
        attachCardScreen("Ask AI from the work card", app: app)
        askNativeQuestion("How many hours?", in: app)
        let confirm = app.buttons["native.analysis.review.send"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Cost"].firstMatch.exists)
        XCTAssertTrue(app.staticTexts["Work hours"].firstMatch.exists)
        attachCardScreen("Confirm work cost and hours", app: app)
        app.buttons["native.analysis.review.cancel"].tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn."))
                .firstMatch.exists, "Cancelling the work comparison must leave the conversation empty.")
    }

    func testTheWeekCardAsksAboutItsWeeks() {
        let app = launch()
        selectShellRoot(.analytics, in: app)
        let ask = app.buttons["native.analytics.weekOverWeek.ask"]
        show(ask, in: app)
        ask.tap()
        let scope = askScope(app)
        XCTAssertTrue(scope.label.contains("Week over week"), "The week card keeps its weeks: \(scope.label)")
        XCTAssertEqual(scope.label.components(separatedBy: "2026").count, 3, scope.label)
        XCTAssertTrue(scope.label.contains("Accounts:"), scope.label)
        app.navigationBars.buttons.firstMatch.tap()
        let yearly = app.buttons["native.analytics.subscriptions.ask"]
        show(yearly, in: app)
        yearly.tap()
        let forecast = askScope(app).label
        XCTAssertTrue(forecast.contains("Next 12 months"), forecast)
        XCTAssertTrue(forecast.contains("2026") && forecast.contains("2027"), forecast)
        XCTAssertFalse(forecast.contains("Accounts:"), forecast)
    }

    private func attachCardScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
