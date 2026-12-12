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
        XCTAssertTrue(scope.label.contains("This month"), scope.label)
        XCTAssertTrue(app.shellRootControl(.analytics).isSelected, "Ask AI opens in Analytics.")
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn."))
                .firstMatch.exists, "Nothing is sent until the person asks.")
        attachCardScreen("Ask AI from the work card", app: app)
    }

    func testTheWeekCardAsksAboutItsWeeks() {
        let app = launch()
        selectShellRoot(.analytics, in: app)
        let ask = app.buttons["native.analytics.weekOverWeek.ask"]
        show(ask, in: app)
        ask.tap()
        let scope = askScope(app)
        XCTAssertTrue(scope.label.contains("From a chosen day"), "The week card keeps its weeks: \(scope.label)")
        app.navigationBars.buttons.firstMatch.tap()
        let yearly = app.shellElement("native.analytics.subscriptions")
        show(yearly, in: app)
        XCTAssertFalse(app.buttons["native.analytics.subscriptions.ask"].exists)
        yearly.tap()
        XCTAssertTrue(app.navigationBars["Subscription costs"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.analysis.scope").exists)
    }

    private func attachCardScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
