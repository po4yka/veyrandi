import XCTest

@MainActor
final class NativeAnalysisPrivacyTests: XCTestCase {
    func testHiddenAccountNamesAreMaskedInContextReviewResultAndHistory() async {
        let storeID = UUID().uuidString
        let arguments = ShellLaunch.english + ["-native-test-store", storeID, "-native-test-analysis", "ready"]
        let app = launchShell(arguments)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Private 500 expense")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("100.25")
        let save = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        hideAmounts(in: app)
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.context").waitForExistence(timeout: shellTimeout))
        guard app.shellElement("native.analysis.context").exists else { return }
        let review = app.buttons["native.analysis.review"]
        XCTAssertFalse(review.isEnabled, "No selected account or consent may be inferred")
        let unit = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.unit."))
            .firstMatch
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(unit.label.contains("Private 500 expense"))
        setShellSwitch(unit, to: "1")
        let consent = app.switches["native.analysis.consent"]
        setShellSwitch(consent, to: "1")
        for _ in 0..<4 { if review.isHittable { break }; app.swipeUp() }
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready)
        review.tap()
        XCTAssertTrue(app.shellElement("native.analysis.prepared").waitForExistence(timeout: shellTimeout))
        let reviewHierarchy = app.debugDescription
        let reviewAX = XCTAttachment(string: reviewHierarchy)
        reviewAX.name = "Prepared account review accessibility"
        reviewAX.lifetime = .keepAlways
        add(reviewAX)
        let reviewImage = XCTAttachment(screenshot: app.screenshot())
        reviewImage.name = "Prepared account review rendered amount"
        reviewImage.lifetime = .keepAlways
        add(reviewImage)
        assertHiddenIdentity(in: app)
        let generate = app.buttons["native.analysis.generate"]
        for _ in 0..<4 { if generate.isHittable { break }; app.swipeUp() }
        generate.tap()
        XCTAssertTrue(app.shellElement("native.analysis.completed").waitForExistence(timeout: shellTimeout))
        assertHiddenIdentity(in: app)
        let completed = XCTAttachment(screenshot: app.screenshot())
        completed.name = "Controlled native analysis completed account summary"
        completed.lifetime = .keepAlways
        add(completed)
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        hideAmounts(in: app)
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        let history = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.history.run.")
        ).firstMatch
        for _ in 0..<4 { if history.exists && history.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(history.waitForExistence(timeout: shellTimeout))
        history.tap()
        XCTAssertTrue(app.shellElement("native.analysis.history.detail").waitForExistence(timeout: shellTimeout))
        assertHiddenIdentity(in: app)
    }
    private func hideAmounts(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
    }

    private func assertHiddenIdentity(in app: XCUIApplication) {
        XCTAssertFalse(app.staticTexts["Private 500 expense"].exists)
        XCTAssertFalse(app.staticTexts["€100.25"].exists)
        XCTAssertTrue(app.staticTexts["Account"].firstMatch.exists)
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Hidden synthetic analysis account identity"
        capture.lifetime = .keepAlways
        add(capture)
    }

}
