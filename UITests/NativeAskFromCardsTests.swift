import XCTest

@MainActor
final class NativeAskFromCardsTests: XCTestCase {
    private func launch(_ language: [String] = ShellLaunch.english) -> XCUIApplication {
        launchShell(
            language + [
                "-native-test-overview-blocks", "insights",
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

    func testTheArabicReviewCountsWithTheDigitsOfItsLocale() {
        let app = launch(ShellLaunch.arabic)
        let ask = app.buttons["native.overview.insight.ask"]
        show(ask, in: app)
        ask.tap()
        _ = askScope(app)
        askNativeQuestion("How many hours?", in: app)
        XCTAssertTrue(app.buttons["native.analysis.review.send"].waitForExistence(timeout: shellTimeout))
        let turns = app.descendants(matching: .any).matching(identifier: "native.analysis.review.thread")
        show(turns.firstMatch, in: app)
        let shown = turns.allElementsBoundByIndex.map { "\($0.label) \($0.value ?? "")" }.joined(separator: " ")
        XCTAssertTrue(shown.contains("٠"), shown)
        XCTAssertFalse(shown.contains("0"), shown)
        attachCardScreen("Arabic review with its counts", app: app)
    }

    func testRepeatingAWorkQuestionRestoresItsReviewAfterChoosingAnotherPeriod() {
        let app = launch()
        let ask = app.buttons["native.overview.insight.ask"]
        show(ask, in: app)
        ask.tap()
        let scope = askScope(app)
        let original = scope.label
        askNativeQuestion("How many hours?", in: app)
        let send = app.buttons["native.analysis.review.send"]
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        send.tap()
        let answer = app.staticTexts.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence.")
        ).firstMatch
        XCTAssertTrue(send.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(answer.waitForExistence(timeout: shellTimeout))
        let navigation = app.navigationBars.firstMatch
        for _ in 0..<6 {
            app.swipeDown()
            if scope.exists && scope.isHittable && scope.frame.minY >= navigation.frame.maxY { break }
        }
        XCTAssertTrue(scope.isEnabled && scope.isHittable)
        XCTAssertGreaterThanOrEqual(scope.frame.minY, navigation.frame.maxY)
        scope.tap()
        let choose = app.buttons["Choose period"]
        XCTAssertTrue(choose.waitForExistence(timeout: shellTimeout))
        choose.tap()
        let done = app.buttons["native.analysis.scope.done"]
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(scope.label.contains("Work equivalent"))
        let again = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.askAgain.")
        ).firstMatch
        show(again, in: app)
        again.tap()
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["How many hours?"].exists)
        XCTAssertTrue(app.staticTexts["Work hours"].exists)
        XCTAssertTrue(app.staticTexts["Cost"].exists)
        app.buttons["native.analysis.review.cancel"].tap()
        XCTAssertTrue(send.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(scope.label, original)
        XCTAssertFalse(app.buttons["native.analysis.send"].isEnabled)
    }

    private func openFromRoot(_ identifier: String, in app: XCUIApplication) {
        let card = app.buttons[identifier]
        show(card, in: app)
        XCTAssertFalse(app.buttons["Ask about this"].exists, "The toolbar has the only Ask action of the root.")
        XCTAssertTrue(shellContextItem(.analytics, in: app).exists)
        card.tap()
    }

    func testAnalyticsReportsAskAboutTheirPeriods() {
        let app = launch()
        selectShellRoot(.analytics, in: app)
        openFromRoot("native.analytics.weekOverWeek", in: app)
        let ask = app.buttons["native.analytics.weekOverWeek.ask"]
        show(ask, in: app)
        attachCardScreen("Week comparison", app: app)
        ask.tap()
        let scope = askScope(app)
        XCTAssertTrue(scope.label.contains("Week over week"), "The week card keeps its weeks: \(scope.label)")
        XCTAssertEqual(scope.label.components(separatedBy: "2026").count, 3, scope.label)
        XCTAssertTrue(scope.label.contains("Accounts:"), scope.label)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(ask.waitForExistence(timeout: shellTimeout), "Back returns to the report.")
        app.navigationBars.buttons.firstMatch.tap()

        openFromRoot("native.overview.insight.open", in: app)
        let work = app.buttons["native.analytics.insight.ask"]
        show(work, in: app)
        attachCardScreen("Work equivalent", app: app)
        work.tap()
        let comparison = askScope(app).label
        XCTAssertTrue(comparison.contains("Work equivalent"), comparison)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(work.waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()

        openFromRoot("native.analytics.subscriptions", in: app)
        let yearly = app.buttons["native.analytics.subscriptions.ask"]
        show(yearly, in: app)
        attachCardScreen("Subscription costs", app: app)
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
