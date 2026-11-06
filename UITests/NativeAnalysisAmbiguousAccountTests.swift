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
