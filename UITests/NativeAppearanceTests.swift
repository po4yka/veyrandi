import XCTest

/// Uses real local preference writes and OS appearance changes on an isolated test store.
@MainActor
final class NativeAppearanceTests: XCTestCase {
    func testSystemDriverRestoresAvailableStateAfterDeviceRotation() throws {
        restoreShellPortrait()
        let original = try ShellSystemAppearance()
        defer {
            restoreShellPortrait()
            original.restore()
        }
        try original.set(.light)
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        let automatic = settings.switches["Automatic"].firstMatch
        if automatic.exists {
            try ShellSystemAppearance.setSwitch(automatic, value: "1", in: settings)
            XCTAssertTrue(waitForShell(automatic, property: "value", equals: "1"))
            do {
                let scheduled = try ShellSystemAppearance()
                defer { scheduled.restore() }
                XCUIDevice.shared.orientation = .landscapeLeft
                XCTAssertEqual(XCUIDevice.shared.orientation, .landscapeLeft)
                XCTAssertTrue(settings.windows.firstMatch.waitForExistence(timeout: shellTimeout))
                try scheduled.set(.dark)
                XCTAssertTrue(waitForShell(automatic, property: "value", equals: "0"))
                XCTAssertTrue(settings.buttons.containing(.staticText, identifier: "Dark").firstMatch.isSelected)
            }
            let restored = try ShellSystemAppearance()
            defer { restored.restore() }
            XCTAssertTrue(automatic.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(waitForShell(automatic, property: "value", equals: "1"))
        } else {
            let dark = settings.switches.matching(
                NSPredicate(format: "identifier == %@ OR label == %@", "UIAppearanceSettings", "Dark Appearance")
            ).firstMatch
            XCTAssertTrue(dark.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(waitForShell(dark, property: "value", equals: "0"))
            try original.set(.dark)
            XCTAssertTrue(waitForShell(dark, property: "value", equals: "1"))
            do {
                let selected = try ShellSystemAppearance()
                defer { selected.restore() }
                XCUIDevice.shared.orientation = .landscapeLeft
                XCTAssertEqual(XCUIDevice.shared.orientation, .landscapeLeft)
                XCTAssertTrue(settings.windows.firstMatch.waitForExistence(timeout: shellTimeout))
                try selected.set(.light)
                XCTAssertTrue(waitForShell(dark, property: "value", equals: "0"))
                XCTAssertFalse(automatic.exists, "The Developer route must not invent a schedule control.")
            }
            let restored = try ShellSystemAppearance()
            defer { restored.restore() }
            XCTAssertTrue(dark.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(waitForShell(dark, property: "value", equals: "1"))
            XCTAssertFalse(automatic.exists)
        }
    }

    func testSystemAppearanceFollowsRealSystemSettingsChanges() async throws {
        let appearanceDriver = try ShellSystemAppearance()
        defer { appearanceDriver.restore() }
        try appearanceDriver.set(.light)
        let app = await launchAcceptedShell(ShellLaunch.english)
        let canvas = app.shellElement("native.accounts")
        XCTAssertTrue(canvas.waitForExistence(timeout: shellTimeout))
        for appearance in [XCUIDevice.Appearance.light, .dark, .light] {
            try appearanceDriver.set(appearance, returningTo: app)
            let reached = try await waitForShellCanvas(in: canvas, appearance: appearance)
            let appCapture = XCTAttachment(screenshot: app.screenshot())
            appCapture.name = "System Settings return app canvas \(appearance)"
            appCapture.lifetime = .keepAlways; add(appCapture)
            let deviceCapture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            deviceCapture.name = "System Settings return full device \(appearance)"
            deviceCapture.lifetime = .keepAlways; add(deviceCapture)
            XCTAssertTrue(
                reached, "System mode must follow the actual system appearance after returning from Settings.")
            XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
            XCTAssertTrue(canvas.exists, "A System appearance change must keep the accepted page.")
        }
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        let mode = app.shellElement("native.settings.appearanceMode")
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(mode, property: "value", equals: "System setting"))
        closeShellSheet(in: app)
    }

    func testReturningToSystemKeepsSettingsAndCapital() async throws {
        let appearanceDriver = try ShellSystemAppearance()
        defer { appearanceDriver.restore() }
        try appearanceDriver.set(.light)
        let app = await launchAcceptedShell(ShellLaunch.english)
        selectShellRoot(.capital, in: app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        let mode = app.shellElement("native.settings.appearanceMode")
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        mode.tap()
        app.buttons["Dark"].firstMatch.tap()
        XCTAssertTrue(waitForShell(mode, property: "value", equals: "Dark"))
        let selectedDark = try await waitForShellCanvas(in: mode, appearance: .dark)
        XCTAssertTrue(selectedDark)
        mode.tap()
        app.buttons["System setting"].firstMatch.tap()
        XCTAssertTrue(waitForShell(mode, property: "value", equals: "System setting"))
        let systemLight = try await waitForShellCanvas(in: mode, appearance: .light)
        XCTAssertTrue(systemLight, "Returning to System must release Dark before leaving the Settings sheet.")
        for appearance in [XCUIDevice.Appearance.light, .dark, .light] {
            try appearanceDriver.set(appearance, returningTo: app)
            let reached = try await waitForShellCanvas(in: mode, appearance: appearance)
            let capture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            capture.name = "Retained Settings in System mode \(appearance)"
            capture.lifetime = .keepAlways; add(capture)
            XCTAssertTrue(reached, "Returning to System must release the explicit window override.")
            XCTAssertTrue(mode.exists, "Changing modes must keep the same native Settings sheet.")
            XCTAssertTrue(waitForShell(mode, property: "value", equals: "System setting"))
        }
        closeShellSheet(in: app)
        XCTAssertTrue(shellTabButton(.capital, in: app).isSelected)
        XCTAssertTrue(app.navigationBars["Capital"].exists)
        XCTAssertTrue(app.shellElement("native.accounts").exists)
    }

    func testSelectedAppearanceSurvivesRelaunchAndReachesLockWindow() async throws {
        let appearanceDriver = try ShellSystemAppearance()
        defer { appearanceDriver.restore() }
        try appearanceDriver.set(.light)
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-auth", "authenticated"])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.shellElement("native.setup.account")
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Appearance account")
        let amount = app.shellElement("native.setup.opening")
        amount.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        amount.typeText("0")
        let save = app.shellElement("native.setup.save")
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        let mode = app.shellElement("native.settings.appearanceMode")
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        mode.tap()
        app.buttons["Dark"].firstMatch.tap()
        let dark = try await waitForShellCanvas(in: mode, appearance: .dark)
        XCTAssertTrue(dark, "The accepted app override must render dark while the OS is light.")
        let palette = app.shellElement("native.settings.palette")
        palette.tap()
        app.buttons["Sage"].firstMatch.tap()
        XCTAssertTrue(waitForShell(palette, property: "value", equals: "Sage"))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(mode, property: "value", equals: "Dark"))
        XCTAssertTrue(waitForShell(palette, property: "value", equals: "Sage"))
        returnToSettingsRoot(in: app)
        openSettingsPage("privacy", in: app)
        setShellSwitch(app.shellElement("native.settings.lock"), to: "1")
        app.shellElement("native.settings.lockNow").tap()
        let title = app.shellText("native.lock.title")
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout))
        let gateDark = try await waitForShellCanvas(in: title, appearance: .dark)
        XCTAssertTrue(gateDark, "The separate privacy window must preserve the app override.")
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Accepted Sage dark lock while OS light"
        capture.lifetime = .keepAlways
        add(capture)
    }
}
