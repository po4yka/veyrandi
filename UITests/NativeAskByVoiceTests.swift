import Foundation
import XCTest

/// A spoken question from the Ask AI composer, with the test voice source. It saves nothing and runs the same
/// request as a typed question.
extension NativeEntryTests {
    private func openAskByVoice(_ extra: [String]) async -> XCUIApplication {
        let app = launchShell(
            ShellLaunch.english
                + [
                    "-native-test-store", UUID().uuidString, "-native-test-analysis", "ready", "-native-test-voice",
                    "How much is left",
                ] + extra)
        await createFirstAccount(app)
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
        let microphone = app.buttons["native.analysis.voice.open"]
        XCTAssertTrue(microphone.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(microphone.label, "Ask by voice")
        microphone.tap()
        XCTAssertTrue(app.navigationBars["Ask by voice"].waitForExistence(timeout: shellTimeout))
        return app
    }

    func testASpokenQuestionRunsLikeATypedOne() async {
        let app = await openAskByVoice([])
        let start = app.buttons["native.analysis.voice.start"]
        XCTAssertTrue(start.waitForExistence(timeout: shellTimeout))
        start.tap()
        let stop = app.buttons["native.analysis.voice.stop"]
        XCTAssertTrue(stop.waitForExistence(timeout: shellTimeout))
        stop.tap()
        let question =
            app.textFields["native.analysis.voice.question"].exists
            ? app.textFields["native.analysis.voice.question"] : app.textViews["native.analysis.voice.question"]
        XCTAssertTrue(question.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(question.value as? String, "How much is left")
        XCTAssertFalse(app.buttons["native.capture.analyze"].exists, "Question mode has no draft review.")
        attachVoiceScreen("Ask by voice with the heard question", app: app)
        app.buttons["native.analysis.voice.ask"].tap()
        let sentence = app.staticTexts.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence.")
        ).firstMatch
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout), "The spoken question runs to the answer.")
        XCTAssertTrue(app.staticTexts["How much is left"].exists, "The question bubble holds the spoken text.")
    }

    func testWithTheMicrophoneOffTheQuestionCanBeTyped() async {
        let app = await openAskByVoice(["-native-test-voice-denied"])
        let start = app.buttons["native.analysis.voice.start"]
        XCTAssertTrue(start.waitForExistence(timeout: shellTimeout))
        start.tap()
        let type = app.buttons["native.analysis.voice.type"]
        XCTAssertTrue(type.waitForExistence(timeout: shellTimeout), "A denied microphone offers to type instead.")
        XCTAssertFalse(start.isEnabled, "Nothing records while the microphone is off.")
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Text card")).firstMatch.exists,
            "Question mode does not point to the Text card of Add.")
        attachVoiceScreen("Ask by voice with the microphone off", app: app)
        type.tap()
        XCTAssertFalse(app.navigationBars["Ask by voice"].waitForExistence(timeout: 2))
        askNativeQuestion("How much is left?", in: app)
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence."))
                .firstMatch.waitForExistence(timeout: shellTimeout))
    }

    private func attachVoiceScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
