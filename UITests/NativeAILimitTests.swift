import Foundation
import XCTest

extension NativeEntryTests {
    func testHiddenMonthlyLimitStaysPrivateOnFocus() {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-ai", "ready",
            ])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        let limit = app.buttons["native.ai.limit"]
        for _ in 0..<6 where !limit.isHittable { app.swipeUp() }
        limit.tap()
        let field = app.textFields["native.ai.limit.field"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText("37.42")
        app.buttons["native.ai.limit.save"].tap()
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(limit.label.contains("37.42"))
        app.navigationBars.buttons.firstMatch.tap()
        let hide = app.shellElement("shell.settings.amounts")
        for _ in 0..<6 where !hide.isHittable { app.swipeDown() }
        setShellSwitch(hide, to: "1")
        XCTAssertTrue(waitForShell(hide, property: "value", equals: "1"))
        openSettingsPage("aiAnalysis", in: app)
        for _ in 0..<6 where !limit.isHittable { app.swipeUp() }
        limit.tap()
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse((field.value as? String ?? "").contains("37"))
        field.tap()
        XCTAssertFalse((field.value as? String ?? "").contains("37"))
        field.typeText("9")
        XCTAssertTrue(waitForShell(field, property: "value", equals: "9"))
    }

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
        for _ in 0..<4 { guard !use.isHittable else { break }; app.swipeUp() }
        use.tap()
        XCTAssertTrue(app.shellElement("native.ai.inUse").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()

        let limit = app.buttons["native.ai.limit"]
        for _ in 0..<6 { guard !limit.isHittable else { break }; app.swipeUp() }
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

    func testACloudRunShowsItsEstimateAndTheReportedUseApart() async {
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
        for _ in 0..<4 { guard !use.isHittable else { break }; app.swipeUp() }
        use.tap()
        XCTAssertTrue(app.shellElement("native.ai.inUse").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["shell.sheet.close"].firstMatch.tap()

        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
        askNativeQuestion("How much is left?", in: app)
        let send = app.buttons["native.analysis.review.send"]
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        send.tap()
        let sentence = app.staticTexts.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence.")
        ).firstMatch
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout))
        let estimate = app.shellElement("native.analysis.turn.estimate")
        for _ in 0..<4 { guard !estimate.exists else { break }; app.swipeUp() }
        XCTAssertTrue(estimate.exists, "A cloud run must keep the estimate made before the send.")
        XCTAssertTrue(estimate.label.contains("Estimate before sending: at most $"), estimate.label)
        let usage = app.shellElement("native.ai.usage")
        XCTAssertTrue(usage.exists)
        XCTAssertTrue(usage.label.contains("Reported use: 321 input and 40 output tokens"), usage.label)
        attachLimitScreen("Cloud run with estimate and reported use", app: app)
    }

    func testUnknownAnthropicPriceBlocksModelSelectionWithAMonthlyLimit() {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-ai", "ready",
            ])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)

        let limit = app.buttons["native.ai.limit"]
        for _ in 0..<6 where !limit.isHittable { app.swipeUp() }
        limit.tap()
        let field = app.textFields["native.ai.limit.field"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText("1.00")
        app.buttons["native.ai.limit.save"].tap()
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))

        let route = app.buttons["native.ai.route.anthropic"]
        for _ in 0..<6 where !route.isHittable { app.swipeDown() }
        route.tap()
        let key = app.secureTextFields["native.ai.key.field"]
        XCTAssertTrue(key.waitForExistence(timeout: shellTimeout))
        key.tap()
        key.typeText("demo1234")
        app.buttons["native.ai.key.save"].tap()
        let stored = app.shellElement("native.ai.key.stored")
        XCTAssertTrue(stored.waitForExistence(timeout: shellTimeout))
        app.buttons["native.ai.model"].tap()
        app.buttons["native.ai.model.claude-test-unpriced"].tap()

        let reason = app.staticTexts["Choose a model with a known price to use your monthly limit."]
        for _ in 0..<4 where !reason.isHittable { app.swipeUp() }
        XCTAssertTrue(reason.isHittable)
        XCTAssertFalse(app.buttons["native.ai.modelDetail.use"].exists)
    }

    private func attachLimitScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }

    func testHiddenMonthlyLimitStaysPrivateInTheEditor() async {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        let limit = app.buttons["native.ai.limit"]
        lifeReveal(limit, in: app)
        limit.tap()
        let field = app.textFields["native.ai.limit.field"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText("47")
        app.buttons["native.ai.limit.save"].tap()
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(limit.label.contains("47"))
        returnToSettingsRoot(in: app)
        let hidden = app.shellElement("shell.settings.amounts")
        showCoreControl(hidden, in: app, searchUpward: true)
        setShellSwitch(hidden, to: "1")
        openSettingsPage("aiAnalysis", in: app)
        lifeReveal(limit, in: app)
        XCTAssertFalse(limit.label.contains("47"))
        limit.tap()
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse((field.value as? String ?? "").contains("47"))
        field.tap()
        XCTAssertFalse((field.value as? String ?? "").contains("47"))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        limit.tap()
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText("28")
        XCTAssertTrue(waitForValue("28", of: field))
        app.navigationBars.buttons.firstMatch.tap()
        returnToSettingsRoot(in: app)
        showCoreControl(hidden, in: app, searchUpward: true)
        setShellSwitch(hidden, to: "0")
        openSettingsPage("aiAnalysis", in: app)
        lifeReveal(limit, in: app)
        XCTAssertTrue(limit.label.contains("47"), "Leaving without saving must preserve the stored value.")
    }
}
