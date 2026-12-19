import XCTest

@MainActor
final class NativeEntrySettingsTests: XCTestCase {
    func testScopedDefaultIsSavedBeforeUse() async {
        let app = launchPreparedShell(NativeTestBook(currency: "EUR").account("Default source"), ShellLaunch.english)
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("account", in: app)
        let account = app.shellElement("native.settings.defaultAccount")
        if !account.isHittable { app.swipeUp() }
        account.tap()
        app.buttons["Default source · EUR"].tap()
        waitForAppliedSettingsChoice("native.settings.defaultAccount", in: app)
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.textFields["native.entry.amount"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.chooser").isHittable)
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Default source"))
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
    }
}
