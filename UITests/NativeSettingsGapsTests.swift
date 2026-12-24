import XCTest

@MainActor
final class NativeSettingsGapsTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testRussianAnalysisRoutesNameTheRecipientAndPayer() async {
        let app = launchPreparedShell(NativeTestBook(currency: "EUR").account("Local"), ShellLaunch.russian)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        let device = app.buttons["native.ai.route.device"]
        XCTAssertTrue(device.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(device.label.contains("На этом устройстве"), device.label)
        XCTAssertFalse(device.label.contains("iPhone"))
        for provider in ["openai", "chatgpt-plan", "anthropic", "openrouter"] {
            let route = app.buttons["native.ai.route." + provider]
            showCoreControl(route, in: app)
            XCTAssertTrue(route.label.contains("Получатель"), route.label)
            XCTAssertTrue(route.label.contains("Оплачивает"), route.label)
        }
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Analysis routes in Russian"
        screen.lifetime = .keepAlways
        add(screen)
    }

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
        await setUpNewSpace(in: app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let created = app.buttons["Synthetic home"]
        XCTAssertTrue(created.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(created.isSelected, "The head marks the open space.")
        XCTAssertFalse(app.buttons["Personal"].isSelected)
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
        XCTAssertTrue(app.buttons["Synthetic flat"].waitForExistence(timeout: shellTimeout))
        app.buttons["Personal"].tap()
        XCTAssertTrue(app.shellElement("native.settings.form").waitForNonExistence(timeout: shellTimeout * 2))
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout * 2))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        XCTAssertTrue(app.buttons["Personal"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["Personal"].isSelected, "A tap on a mark opens its space.")
    }

    func testNewSpaceSheetKeepsItsTextsApartAtTheLargestTextSize() async {
        let app = await launchAcceptedShell(ShellLaunch.english + ShellLaunch.largestText)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let new = app.buttons["native.settings.space.new"]
        showCoreControl(new, in: app)
        new.tap()
        let name = app.textFields["native.space.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        let explanation = app.staticTexts["A new space starts empty. Your other spaces stay as they are."]
        let hint = app.staticTexts["Enter a name."]
        let save = app.buttons["native.space.save"]
        captureCore(app, "New space sheet AX5")
        assertApart([save, name, hint, explanation])
        XCTAssertFalse(save.isEnabled, "An empty name cannot create a space.")
        name.typeText("Synthetic home")
        XCTAssertTrue(hint.waitForNonExistence(timeout: shellTimeout))
        captureCore(app, "New space sheet AX5 with a name")
        assertApart([save, name, explanation])
        XCTAssertTrue(app.keyboards.firstMatch.exists && save.isHittable, "Create stays above the keyboard.")
        save.tap()
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout * 2))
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

    private func assertApart(_ elements: [XCUIElement]) {
        for element in elements { XCTAssertTrue(element.exists, "\(element) is not in the accessibility tree.") }
        let shown = elements.map { (label: $0.label, frame: $0.frame) }
        for (upper, lower) in zip(shown, shown.dropFirst()) {
            XCTAssertLessThanOrEqual(
                upper.frame.maxY, lower.frame.minY + 0.5, "\(lower.label) covers \(upper.label).")
        }
    }

    private func setUpNewSpace(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout * 2))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let field = app.textFields["native.setup.account"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout)); field.tap(); field.typeText("Home cash")
        guard await typeSetupOpening("10", in: app) else { return }
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
    }
}
