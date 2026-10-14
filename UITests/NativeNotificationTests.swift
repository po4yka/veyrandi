import XCTest

/// Real local notification controls, with synthetic isolated app data.
@MainActor
final class NativeNotificationTests: XCTestCase {
    func testDailyLoggingSettingsStartOffWithoutPermissionPrompt() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Synthetic notification account")
        app.textFields["native.setup.opening"].tap()
        app.textFields["native.setup.opening"].typeText("0")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let optIn = app.switches["native.settings.dailyLogging"]
        reveal(optIn, in: app)
        XCTAssertTrue(optIn.waitForExistence(timeout: shellTimeout))
        guard optIn.exists else { return }
        XCTAssertTrue(waitForShell(optIn, property: "value", equals: "0"))
        XCTAssertTrue(app.buttons["native.settings.notificationPermission"].exists)
        XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch.exists)
        let permission = app.buttons["native.settings.notificationPermission"]
        for _ in 0..<4 { if permission.isHittable { break }; app.swipeUp() }
        let permissionReady = await waitForNativeAction(permission, in: app)
        XCTAssertTrue(permissionReady)
        permission.tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
        XCTAssertTrue(
            waitForShell(
                app.shellElement("native.settings.notificationAuthorization"), property: "label",
                equals: "Notification permission is allowed."))
        for _ in 0..<4 { if optIn.isHittable { break }; app.swipeDown() }
        setShellSwitch(optIn, to: "1")
        let pending = app.shellElement("native.settings.notificationSchedule")
        for _ in 0..<4 { if pending.exists && pending.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(waitForShell(pending, property: "label", equals: "Daily logging is pending on this device."))
        let queued = XCTAttachment(screenshot: app.screenshot())
        queued.name = "Actual local daily logging pending readback"
        queued.lifetime = .keepAlways
        add(queued)
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        for _ in 0..<8 { if optIn.exists && optIn.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(waitForShell(optIn, property: "value", equals: "1"))
        XCTAssertTrue(waitForShell(pending, property: "label", equals: "Daily logging is pending on this device."))
        setShellSwitch(optIn, to: "0")
        XCTAssertTrue(waitForShell(pending, property: "label", equals: "Daily logging is off."))
    }
    private func reveal(_ element: XCUIElement, in app: XCUIApplication, upward: Bool = true) {
        for _ in 0..<8 {
            if element.exists && element.isHittable { break }
            if upward { app.swipeUp() } else { app.swipeDown() }
        }
    }

}
