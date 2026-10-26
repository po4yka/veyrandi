import XCTest

@MainActor
final class NativeAnalysisAmbiguousAccountTests: XCTestCase {
    func testTwoEURAccountsRequireExplicitRevealBeforeContextSelection() async {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-analysis", "ready",
            ])
        await createAccount(app, name: "Synthetic Alpha", opening: "100.25")
        let addAccount = app.buttons["native.accounts.add"]
        XCTAssertTrue(addAccount.waitForExistence(timeout: shellTimeout))
        addAccount.tap()
        await createAccount(app, name: "Synthetic Beta", opening: "200.50")
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.context").waitForExistence(timeout: shellTimeout))
        let choices = app.switches.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@", "native.analysis.unit."))
        XCTAssertEqual(choices.count, 2)
        XCTAssertTrue(choices.allElementsBoundByIndex.allSatisfy { !$0.isEnabled && $0.value as? String == "0" })
        let hiddenReview = app.buttons["native.analysis.review"]
        show(hiddenReview, in: app)
        XCTAssertFalse(hiddenReview.isEnabled)
        XCTAssertFalse(app.shellElement("native.analysis.completed").exists)
        XCTAssertFalse(app.staticTexts["Synthetic Alpha"].exists)
        XCTAssertFalse(app.staticTexts["Synthetic Beta"].exists)
        let reveal = app.buttons["native.analysis.revealAccounts"]
        show(reveal, in: app)
        XCTAssertTrue(reveal.waitForExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(reveal, in: app)
        XCTAssertTrue(ready)
        let masked = XCTAttachment(screenshot: app.screenshot())
        masked.name = "Ambiguous hidden EUR choices require explicit reveal"
        masked.lifetime = .keepAlways; add(masked)
        reveal.tap()
        let beta = choices.matching(NSPredicate(format: "label CONTAINS %@", "Synthetic Beta")).firstMatch
        XCTAssertTrue(beta.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(beta.isEnabled)
        let originalUnit = beta.identifier
        setShellSwitch(beta, to: "1")
        XCTAssertEqual(beta.identifier, originalUnit)
        setShellSwitch(app.switches["native.analysis.consent"], to: "1")
        let review = app.buttons["native.analysis.review"]
        for _ in 0..<4 { if review.isHittable { break }; app.swipeUp() }
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady)
        review.tap()
        XCTAssertTrue(app.shellElement("native.analysis.prepared").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Synthetic Beta")).firstMatch.exists)
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Synthetic Alpha")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["€200.50"].firstMatch.exists)
        let reviewed = XCTAttachment(screenshot: app.screenshot())
        reviewed.name = "Explicitly revealed second EUR account review"
        reviewed.lifetime = .keepAlways; add(reviewed)
        let generate = app.buttons["native.analysis.generate"]
        let generateReady = await waitForNativeAction(generate, in: app)
        XCTAssertTrue(generateReady)
        generate.tap()
        XCTAssertTrue(app.shellElement("native.analysis.completed").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["€200.50"].firstMatch.exists)
    }

    private func show(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 {
            let visible = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100)
            if element.exists && visible.contains(element.frame) { break }
            if element.exists && element.frame.minY < visible.minY { app.swipeDown() } else { app.swipeUp() }
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100).contains(element.frame))
    }

    private func createAccount(_ app: XCUIApplication, name: String, opening: String) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText(name)
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText(opening)
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
    }
}
