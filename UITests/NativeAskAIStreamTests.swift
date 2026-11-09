import Foundation
import XCTest

/// A streamed cloud answer: a complete sentence shows as provisional text with a placeholder for its amount, and
/// the checked answer replaces it.
extension NativeEntryTests {
    func testAStreamedAnswerShowsProvisionalTextUntilTheCheck() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-ai", "slowStream"])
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
        app.buttons["shell.sheet.close"].firstMatch.tap()

        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
        askNativeQuestion("What is my balance?", in: app)
        let send = app.buttons["native.analysis.review.send"]
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        send.tap()

        let provisional = app.staticTexts["native.analysis.provisional.0"]
        XCTAssertTrue(provisional.waitForExistence(timeout: shellTimeout), "A complete sentence shows before the end.")
        XCTAssertEqual(provisional.label, "The first value is ….", "The amount waits for the check.")
        XCTAssertTrue(app.shellElement("native.analysis.provisional.note").exists)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Provisional streamed sentence"
        screen.lifetime = .keepAlways
        add(screen)

        let checked = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence.")).firstMatch
        XCTAssertTrue(checked.waitForExistence(timeout: shellTimeout), "The checked answer replaces it.")
        XCTAssertFalse(checked.label.contains("…"), checked.label)
        XCTAssertTrue(provisional.waitForNonExistence(timeout: shellTimeout))
    }
}
