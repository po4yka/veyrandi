import Foundation
import XCTest

extension NativeEntryTests {
    func testALostOpenRouterChargeShowsTheKeyUsageChangeAsApproximate() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-ai", "lostCharge"])
        await createFirstAccount(app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        app.buttons["native.ai.route.openrouter"].tap()
        let key = app.secureTextFields["native.ai.key.field"]
        XCTAssertTrue(key.waitForExistence(timeout: shellTimeout))
        key.tap(); key.typeText("sk-or-test-key-1234")
        app.buttons["native.ai.key.save"].tap()
        XCTAssertTrue(app.shellElement("native.ai.key.stored").waitForExistence(timeout: shellTimeout))
        app.buttons["native.ai.model"].tap()
        let model = app.buttons["native.ai.model.anthropic/claude-haiku-5-5"]
        XCTAssertTrue(model.waitForExistence(timeout: shellTimeout))
        model.tap()
        let choose = app.buttons["native.ai.modelDetail.use"]
        XCTAssertTrue(choose.waitForExistence(timeout: shellTimeout))
        choose.tap()
        app.navigationBars.buttons.firstMatch.tap()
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
        let forwarding = app.staticTexts["OpenRouter forwards each request to the provider of the model."]
        app.shellElement("native.analysis.cloudRoute").tap()
        XCTAssertTrue(forwarding.waitForExistence(timeout: shellTimeout), "The details must name the forwarding.")
        attachLostChargeScreen("OpenRouter in the details of Ask AI", app: app)
        app.buttons["native.analysis.route.done"].tap()
        XCTAssertTrue(forwarding.waitForNonExistence(timeout: shellTimeout))
        askNativeQuestion("How much is left?", in: app)
        let send = app.buttons["native.analysis.review.send"]
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        for _ in 0..<4 { guard !forwarding.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(forwarding.isHittable, "The review must name the forwarding before the person agrees.")
        attachLostChargeScreen("OpenRouter in the review of the request", app: app)
        send.tap()
        let approximate = app.shellElement("native.analysis.mayCharge.approximate")
        XCTAssertTrue(approximate.waitForExistence(timeout: shellTimeout), "The run points to the approximate charge.")
        attachLostChargeScreen("Timed-out OpenRouter run", app: app)

        app.navigationBars.buttons.firstMatch.tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        app.buttons["native.ai.route.openrouter"].tap()
        let total = app.shellElement("native.ai.total")
        for _ in 0..<4 { guard !total.exists else { break }; app.swipeUp() }
        XCTAssertTrue(total.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(total.label.contains("Requests with an unknown charge: 1"), total.label)
        XCTAssertTrue(total.label.contains("About $0.0375 by the key's usage"), total.label)
        attachLostChargeScreen("OpenRouter month with an approximate unknown charge", app: app)
    }

    private func attachLostChargeScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
