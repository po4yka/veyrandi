import Foundation
import XCTest

/// Voice entry with a test voice source: the Simulator has no reliable microphone or speech model, so the source
/// gives the words. The route from the transcript to the saved records is the real one.
extension NativeEntryTests {
    private func openVoice(_ extra: [String], state: Bool = false) async -> XCUIApplication {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-voice", "Coffee 4.50"]
                + extra)
        await createAccountFixture(named: "Entry source", balance: "500", in: app)
        app.shellElement("shell.toolbar.add").tap()
        let method = app.shellElement("native.entry.capture.voice")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        if state {
            let deadline = Date().addingTimeInterval(shellTimeout)
            while !method.label.contains("Microphone off"), Date() < deadline {
                try? await Task.sleep(for: .milliseconds(300))
            }
            XCTAssertTrue(
                method.label.contains("Microphone off"), "The chooser marks the method first: \(method.label)")
        }
        method.tap()
        return app
    }

    private func record(_ app: XCUIApplication) {
        let start = app.buttons["native.capture.voice.start"]
        XCTAssertTrue(start.waitForExistence(timeout: shellTimeout))
        start.tap()
        let stop = app.buttons["native.capture.voice.stop"]
        XCTAssertTrue(stop.waitForExistence(timeout: shellTimeout), "Recording shows Stop.")
        stop.tap()
    }

    func testVoiceTranscriptGoesToReviewAndSaves() async {
        let app = await openVoice([])
        record(app)
        let transcript = app.shellElement("native.capture.voice.transcript")
        XCTAssertTrue(transcript.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(transcript.value as? String, "Coffee 4.50", "The final text stays for editing.")
        capture(app, name: "Native Voice transcript EN")
        app.buttons["native.capture.analyze"].tap()
        let summary = app.shellElement("native.capture.summary")
        XCTAssertTrue(summary.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.shellElement("native.capture.selected").label, "Selected 1 of 1")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 1 record"].waitForExistence(timeout: shellTimeout))
    }

    func testVoiceWithTheMicrophoneOffShowsTheCauseAndOtherWays() async {
        let app = await openVoice(["-native-test-voice-denied"], state: true)
        let cause = app.shellElement("native.capture.method.cause")
        XCTAssertTrue(cause.waitForExistence(timeout: shellTimeout), "The method explains why it cannot start.")
        XCTAssertTrue(app.buttons["native.capture.method.settings"].exists, "The fix is in Settings.")
        XCTAssertFalse(app.buttons["native.capture.voice.start"].exists, "Nothing records.")
        capture(app, name: "Native Voice microphone off EN")
        app.buttons["native.capture.method.text"].tap()
        XCTAssertTrue(app.buttons["native.capture.example"].waitForExistence(timeout: shellTimeout))
    }

    func testAnInterruptedRecordingKeepsItsTextAndRecordsAgain() async {
        let app = await openVoice(["-native-test-voice-interrupt"])
        let start = app.buttons["native.capture.voice.start"]
        XCTAssertTrue(start.waitForExistence(timeout: shellTimeout))
        start.tap()
        let failure = app.shellElement("native.capture.failure")
        XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(failure.label, "Recording stopped. Your text so far is kept.")
        let transcript = app.shellElement("native.capture.voice.transcript")
        XCTAssertEqual(transcript.value as? String, "Coffee 4.50", "The text so far is kept.")
        capture(app, name: "Native Voice interrupted EN")
        app.buttons["native.capture.voice.again"].tap()
        let stop = app.buttons["native.capture.voice.stop"]
        XCTAssertTrue(stop.waitForExistence(timeout: shellTimeout), "Record again starts a new recording.")
        stop.tap()
        XCTAssertTrue(app.buttons["native.capture.analyze"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(failure.exists, "A new recording clears the failure.")
    }

    func testAMissingSpeechModelDownloadsBeforeRecording() async {
        let app = await openVoice(["-native-test-voice-download"])
        let download = app.buttons["native.capture.voice.download"]
        XCTAssertTrue(download.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.capture.voice.start"].isEnabled, "Start waits for the model.")
        download.tap()
        XCTAssertTrue(download.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.capture.voice.start"].isEnabled)
    }
}
