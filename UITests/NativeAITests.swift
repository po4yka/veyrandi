import Foundation
import XCTest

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

    func testOpenAIKeyFormIdentifiesItsHostAndRejectsAnAnthropicKey() {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-ai", "ready",
            ])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openAIPage("openai", in: app)
        let destination = app.shellElement("native.ai.key.destination")
        XCTAssertTrue(destination.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(destination.label.contains("api.openai.com"))
        enterKey("sk-ant-api03-test-only", in: app)
        let failure = app.shellElement("native.ai.failure")
        XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(failure.label.contains("This key belongs to another provider."))
        XCTAssertFalse(app.shellElement("native.ai.key.stored").exists)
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
        let useProvider = app.buttons["native.ai.use"]
        for _ in 0..<4 { guard !useProvider.isHittable else { break }; app.swipeUp() }
        useProvider.tap()
        XCTAssertTrue(app.shellElement("native.ai.inUse").waitForExistence(timeout: shellTimeout))
        capture(app, name: "Native AI OpenAI route EN")
        app.navigationBars.buttons.firstMatch.tap()
        let map = app.shellElement("native.ai.map")
        XCTAssertTrue(map.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(map.label.contains("OpenAI"), "Drawn route: \(map.label)")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["shell.sheet.close"].firstMatch.tap()
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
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
        for _ in 0..<3 { guard !retention.exists else { break }; app.swipeUp() }
        XCTAssertTrue(retention.exists)
        app.buttons["native.capture.send.count"].tap()
        let counted = app.shellElement("native.ai.counted")
        XCTAssertTrue(counted.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(counted.label.contains("321"), "Counted: \(counted.label)")
        capture(app, name: "Native AI OpenAI data review EN")
        app.buttons["native.capture.send"].tap()
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
        let usage = app.shellElement("native.ai.usage")
        XCTAssertTrue(usage.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(usage.label.contains("Calculated charge"), "Usage: \(usage.label)")
    }

    func testModelDetailAndCreditFailureOfferARouteChoiceOnAskAI() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-ai", "credit"])
        await createFirstAccount(app)
        openAIPage("openai", in: app)
        enterKey("sk-test-key-1234", in: app)
        XCTAssertTrue(app.shellElement("native.ai.key.checked").waitForExistence(timeout: shellTimeout))
        app.buttons["native.ai.model"].tap()
        let row = app.buttons["native.ai.model.gpt-6-astra"]
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        XCTAssertTrue(app.shellElement("native.ai.modelDetail.context").waitForExistence(timeout: shellTimeout))
        capture(app, name: "Native AI model detail EN")
        let use = app.buttons["native.ai.modelDetail.use"]
        for _ in 0..<4 { guard !use.isHittable else { break }; app.swipeUp() }
        use.tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["gpt-6-astra"].waitForExistence(timeout: shellTimeout))
        let useRoute = app.buttons["native.ai.use"]
        for _ in 0..<4 { guard !useRoute.isHittable else { break }; app.swipeUp() }
        useRoute.tap()
        XCTAssertTrue(app.shellElement("native.ai.inUse").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["shell.sheet.close"].firstMatch.tap()

        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.buttons["native.analysis.cloudRoute"].waitForExistence(timeout: shellTimeout))
        askNativeQuestion("How much is left?", in: app)
        let send = app.buttons["native.analysis.review.send"]
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        send.tap()
        let choose = app.buttons["native.analysis.recovery.chooseRoute"]
        XCTAssertTrue(choose.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.analysis.recovery.tryAgain"].exists)
        let failure = app.shellElement("native.analysis.cloudFailure")
        XCTAssertTrue(failure.label.contains("Veyrandi did not switch routes."), "Failure: \(failure.label)")
        capture(app, name: "Native Ask AI credit failure EN")
        choose.tap()
        let off = app.buttons["native.ai.route.off"]
        XCTAssertTrue(off.waitForExistence(timeout: shellTimeout))
        off.tap()
        app.buttons["shell.sheet.close"].firstMatch.tap()
        let chooseRoute = app.buttons["native.analysis.recovery.chooseRoute"]
        XCTAssertTrue(app.shellElement("native.analysis.readiness").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(chooseRoute.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.analysis.send"].exists)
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
        let use = app.buttons["native.ai.use"]
        for _ in 0..<4 { guard !use.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(use.isHittable)
        XCTAssertFalse(use.isEnabled)
    }
}
