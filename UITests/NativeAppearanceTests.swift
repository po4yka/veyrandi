import XCTest

/// Uses real local preference writes and OS appearance changes on an isolated test store.
@MainActor
final class NativeAppearanceTests: XCTestCase {
    func testSelectedAppearanceSurvivesRelaunchAndReachesLockWindow() async throws {
        let device = XCUIDevice.shared
        let original = device.appearance
        defer { device.appearance = original }
        device.appearance = .light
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
        amount.typeText("0")
        let save = app.shellElement("native.setup.save")
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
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
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(mode, property: "value", equals: "Dark"))
        XCTAssertTrue(waitForShell(palette, property: "value", equals: "Sage"))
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
