import Foundation
import XCTest

/// The Data scope of Ask AI: Records are always on, and another domain joins only when the person turns it on. The
/// cloud review then names each item that the request sends.
extension NativeEntryTests {
    func testTheDataScopeAddsSubscriptionsAndTheReviewNamesThem() async {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-ai", "ready",
            ])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        app.buttons["native.ai.route.openai"].tap()
        let key = app.secureTextFields["native.ai.key.field"]
        XCTAssertTrue(key.waitForExistence(timeout: shellTimeout))
        key.tap(); key.typeText("sk-test-key-1234")
        app.buttons["native.ai.key.save"].tap()
        XCTAssertTrue(app.shellElement("native.ai.key.stored").waitForExistence(timeout: shellTimeout))
        let use = app.buttons["native.ai.use"]
        for _ in 0..<4 where !use.isHittable { app.swipeUp() }
        use.tap()
        XCTAssertTrue(app.shellElement("native.ai.inUse").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["shell.sheet.close"].firstMatch.tap()

        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        let scope = app.buttons["native.analysis.scope"]
        XCTAssertTrue(scope.waitForExistence(timeout: shellTimeout))
        scope.tap()
        let space = app.switches["native.analysis.space.open"]
        XCTAssertTrue(space.waitForExistence(timeout: shellTimeout), "The open space is in the scope.")
        XCTAssertEqual(space.value as? String, "1")
        XCTAssertFalse(space.isEnabled, "Only the open space is read.")
        XCTAssertTrue(app.staticTexts["Other spaces are not read."].exists)
        let subscriptions = app.switches["native.analysis.domain.subscriptions"]
        for _ in 0..<6 where !subscriptions.isHittable { app.swipeUp() }
        XCTAssertTrue(subscriptions.waitForExistence(timeout: shellTimeout))
        let records = app.switches["native.analysis.domain.records"]
        XCTAssertEqual(records.value as? String, "1", "Records are always read.")
        XCTAssertFalse(records.isEnabled, "Records cannot be turned off.")
        XCTAssertEqual(subscriptions.value as? String, "0", "A domain is off until the person turns it on.")
        XCTAssertFalse(subscriptions.label.contains("0 subscriptions"), subscriptions.label)
        subscriptions.switches.firstMatch.tap()
        XCTAssertEqual(subscriptions.value as? String, "1")
        attachDataScopeScreen("Data scope with Subscriptions on", app: app)
        app.buttons["native.analysis.scope.done"].tap()

        askNativeQuestion("What do my subscriptions cost next?", in: app)
        let send = app.buttons["native.analysis.review.send"]
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        let named = app.shellElement("native.analysis.review.subscriptions")
        for _ in 0..<6 where !named.exists { app.swipeUp() }
        XCTAssertTrue(named.exists, "The review names each subscription that the request sends.")
        XCTAssertTrue(named.label.hasPrefix("Subscriptions: next charge"), named.label)
        XCTAssertFalse(app.shellElement("native.analysis.review.budgets").exists, "A domain that is off sends nothing.")
        attachDataScopeScreen("Review request with subscriptions", app: app)
        send.tap()
        let answer = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence.")).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: shellTimeout), "The checked answer shows.")
    }

    private func attachDataScopeScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
