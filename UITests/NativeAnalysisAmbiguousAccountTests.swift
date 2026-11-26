import XCTest

@MainActor
final class NativeAnalysisAmbiguousAccountTests: XCTestCase {
    func testTwoEURAccountsRequireExplicitRevealBeforeContextSelection() async {
        let book = NativeTestBook(currency: "EUR").account("Synthetic Alpha", opening: "100.25")
            .account("Synthetic Beta", opening: "200.50")
        let app = launchPreparedShell(book, ShellLaunch.english + ["-native-test-analysis", "ready"])
        XCTAssertTrue(app.buttons["native.accounts.add"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.staticTexts["Synthetic Alpha"].exists)
        XCTAssertFalse(app.staticTexts["Synthetic Beta"].exists)
        let send = app.buttons["native.analysis.send"]
        XCTAssertFalse(send.isEnabled, "A hidden ambiguous account stops the question.")
        let reveal = app.buttons["native.analysis.revealAccounts"]
        show(reveal, in: app)
        XCTAssertTrue(reveal.waitForExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(reveal, in: app)
        XCTAssertTrue(ready)
        reveal.tap()
        askNativeQuestion("How much is left?", in: app)
        let sentence = app.staticTexts.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence.")
        ).firstMatch
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout))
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
}
