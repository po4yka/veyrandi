import XCTest

@MainActor
final class NativeEntrySettingsTests: XCTestCase {
    func testEntryModeAndScopedDefaultAreSavedBeforeUse() async {
        let store = UUID().uuidString
        let app = launchShell(ShellLaunch.english + ["-native-test-store", store])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Default source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("0")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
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
