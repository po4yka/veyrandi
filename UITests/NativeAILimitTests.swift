import Foundation
import XCTest

/// The monthly AI limit refuses a cloud send whose upper estimate goes over it; nothing is sent.
extension NativeEntryTests {
    func testASendOverTheMonthlyLimitIsRefusedWithAClearMessage() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-ai", "ready"])
        await createFirstAccount(app)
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

        // One cent is below the highest possible charge of any request.
        let limit = app.buttons["native.ai.limit"]
        for _ in 0..<6 where !limit.isHittable { app.swipeUp() }
        XCTAssertTrue(limit.label.contains("No limit"), limit.label)
        limit.tap()
        let field = app.textFields["native.ai.limit.field"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText("0.01")
        XCTAssertTrue(app.shellElement("native.ai.limit.spent").label.contains("$0"))
        attachLimitScreen("Monthly limit page", app: app)
        app.buttons["native.ai.limit.save"].tap()
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(limit.label.contains("$0.01"), limit.label)
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["shell.sheet.close"].firstMatch.tap()

        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
        askNativeQuestion("How much is left?", in: app)
        let send = app.buttons["native.analysis.review.send"]
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        send.tap()
        let refused = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "could go over your monthly AI limit. Nothing was sent.")
        ).firstMatch
        XCTAssertTrue(refused.waitForExistence(timeout: shellTimeout), "A send over the limit must say so.")
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence."))
                .firstMatch.exists, "No answer may arrive for a refused send.")
        attachLimitScreen("Send refused over the monthly limit", app: app)
    }

    private func attachLimitScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
