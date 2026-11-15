import XCTest

/// The Settings rows of the 2026-11-11 native gaps: spaces, Help, Connections, and the setup reason.
@MainActor
final class NativeSettingsGapsTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testNewSpaceOpensAndRenameChangesItsName() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let new = app.buttons["native.settings.space.new"]
        XCTAssertTrue(new.waitForExistence(timeout: shellTimeout))
        new.tap()
        let name = app.textFields["native.space.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.space.save"].isEnabled, "An empty name cannot create a space.")
        name.typeText("Synthetic home")
        app.buttons["native.space.save"].tap()
        // The new space opens empty, so its setup asks for the first account.
        await setUpNewSpace(in: app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        XCTAssertTrue(app.staticTexts["Synthetic home"].waitForExistence(timeout: shellTimeout))
        let rename = app.buttons["native.settings.space.rename"]
        showCoreControl(rename, in: app)
        rename.tap()
        let field = app.textFields["native.space.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "Synthetic home".count + 2))
        field.typeText("Synthetic flat")
        app.buttons["native.space.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout * 2))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        XCTAssertTrue(app.staticTexts["Synthetic flat"].waitForExistence(timeout: shellTimeout))
    }

    func testHelpAndConnectionsShowTheirPages() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("connections", in: app)
        for row in [
            "native.connections.wallet", "native.connections.messages", "native.connections.share",
            "native.settings.shortcuts", "native.connections.api", "native.connections.sheets",
        ] {
            XCTAssertTrue(app.shellElement(row).waitForExistence(timeout: shellTimeout), "\(row) shows.")
        }
        app.buttons["native.connections.api"].tap()
        app.buttons["native.api.new"].tap()
        let name = app.textFields["native.api.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Synthetic script")
        app.buttons["native.api.create"].tap()
        let token = app.staticTexts["native.api.token"]
        XCTAssertTrue(token.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue((token.label).hasPrefix("vyr_"))
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.api.grant").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.connections").waitForExistence(timeout: shellTimeout))
        returnToSettingsRoot(in: app)
        openSettingsPage("diagnostics", in: app)
        let toggle = app.switches["native.settings.diagnostics.toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(toggle.value as? String, "0", "Diagnostics are off by default.")
        returnToSettingsRoot(in: app)
        openSettingsPage("about", in: app)
        let policy = app.buttons["native.settings.about.privacyPolicy"]
        XCTAssertTrue(policy.waitForExistence(timeout: shellTimeout))
        policy.tap()
        let text = app.shellElement("native.settings.about.privacyPolicyText")
        XCTAssertTrue(text.waitForExistence(timeout: shellTimeout))
    }

    private func setUpNewSpace(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout * 2))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let field = app.textFields["native.setup.account"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout)); field.tap(); field.typeText("Home cash")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("10")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
    }
}
