import Foundation
import XCTest

/// Settings > AI analysis with a provider double: no request leaves the device and keys stay in memory.
extension NativeEntryTests {
    private func openAIPage(_ provider: String, in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        let route = app.buttons["native.ai.route.\(provider)"]
        XCTAssertTrue(route.waitForExistence(timeout: shellTimeout))
        route.tap()
        XCTAssertTrue(app.shellElement("native.ai.key.field").waitForExistence(timeout: shellTimeout))
    }

    private func enterKey(_ key: String, in app: XCUIApplication) {
        let field = app.secureTextFields["native.ai.key.field"]
        field.tap()
        field.typeText(key)
        app.buttons["native.ai.key.save"].tap()
    }

    func testOwnKeyAndModelMakeOpenAITheRouteForEntry() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-ai", "ready"])
        await createFirstAccount(app)
        openAIPage("openai", in: app)
        enterKey("sk-test-key-1234", in: app)
        let stored = app.shellElement("native.ai.key.stored")
        XCTAssertTrue(stored.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(stored.label.contains("1234"))
        XCTAssertTrue(app.staticTexts["gpt-6.1-terra"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.ai.use"].tap()
        XCTAssertTrue(app.shellElement("native.ai.inUse").waitForExistence(timeout: shellTimeout))
        capture(app, name: "Native AI OpenAI route EN")
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["shell.sheet.close"].firstMatch.tap()
        app.shellElement("shell.toolbar.add").tap()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        let path = app.shellElement("native.capture.path.cloud")
        XCTAssertTrue(path.waitForExistence(timeout: shellTimeout))
        let named = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "goes to OpenAI")).firstMatch
        XCTAssertTrue(named.waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.example"].tap()
        app.buttons["native.capture.analyze"].tap()
        let sentence = app.shellElement("native.capture.send.sentence")
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(sentence.label.contains("OpenAI"), "Send review sentence: \(sentence.label)")
        let retention = app.shellElement("native.capture.send.retention")
        for _ in 0..<3 where !retention.exists { app.swipeUp() }
        XCTAssertTrue(retention.exists)
        // The count runs only on request; the provider double counts 321 input tokens.
        app.buttons["native.capture.send.count"].tap()
        let counted = app.shellElement("native.ai.counted")
        XCTAssertTrue(counted.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(counted.label.contains("321"), "Counted: \(counted.label)")
        capture(app, name: "Native AI OpenAI data review EN")
        app.buttons["native.capture.send"].tap()
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
        // OpenAI reports no charge, so the charge of the reported tokens is calculated at table prices.
        let usage = app.shellElement("native.ai.usage")
        XCTAssertTrue(usage.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(usage.label.contains("Calculated charge"), "Usage: \(usage.label)")
    }

    func testRejectedKeyIsNotStored() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-ai", "keyRejected"])
        await createFirstAccount(app)
        openAIPage("anthropic", in: app)
        enterKey("sk-ant-wrong-0000", in: app)
        let failure = app.shellElement("native.ai.failure")
        XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.ai.key.stored").exists)
        XCTAssertFalse(app.buttons["native.ai.use"].isEnabled)
    }
}
