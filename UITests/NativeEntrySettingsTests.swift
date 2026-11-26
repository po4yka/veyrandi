import XCTest

@MainActor
final class NativeEntrySettingsTests: XCTestCase {
    func testEntryModeAndScopedDefaultAreSavedBeforeUse() async {
        let app = launchPreparedShell(NativeTestBook(currency: "EUR").account("Default source"), ShellLaunch.english)
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("entryMode", in: app)
        let mode = app.shellElement("native.settings.entryMode")
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        guard mode.exists else { return }
        if !mode.isHittable { app.swipeUp() }
        mode.tap()
        app.buttons["Amount first"].tap()
        app.shellElement("native.settings.saveEntryDefaults").tap()
        XCTAssertTrue(app.shellElement("native.settings.entryDefaultsSaved").waitForExistence(timeout: shellTimeout))
        returnToSettingsRoot(in: app)
        openSettingsPage("account", in: app)
        let account = app.shellElement("native.settings.defaultAccount")
        if !account.isHittable { app.swipeUp() }
        account.tap()
        app.buttons["Default source · EUR"].tap()
        app.shellElement("native.settings.saveEntryDefaults").tap()
        XCTAssertTrue(app.shellElement("native.settings.entryDefaultsSaved").waitForExistence(timeout: shellTimeout))
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.textFields["native.entry.amount"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.chooser").exists)
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Default source"))
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
    }
}
