import XCTest

/// The isolated App test composition fails its initial Settings preference read, then uses the real store.
@MainActor
final class NativeNotificationRetryTests: XCTestCase {
    func testInitialLoadFailureRetryInitializesAcceptedEditorAndAllowsExplicitSave() async {
        let args =
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-notification-read-fails", "1",
            ]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Notification backing")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("notifications", in: app)
        let retry = app.buttons["native.settings.notificationRetry"]
        reveal(retry, in: app)
        XCTAssertTrue(app.staticTexts["Notification settings could not be opened."].exists)
        retry.tap()
        let daily = app.shellElement("native.settings.dailyLogging")
        XCTAssertTrue(daily.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(daily.isEnabled)
        XCTAssertEqual(daily.value as? String, "0")
        let zone = app.shellElement("native.settings.dailyLoggingZone")
        XCTAssertTrue(zone.isEnabled)
        // A new book takes the zone of the device, and a field without an edit follows the accepted settings.
        let zoneText = zone.label + " " + (zone.value as? String ?? "")
        XCTAssertTrue(zoneText.contains(TimeZone.current.identifier), zoneText)
        let time = app.shellElement("native.settings.dailyLoggingTime")
        XCTAssertTrue(time.isEnabled)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Notification retry accepted fields are enabled and remain off"
        screen.lifetime = .keepAlways
        add(screen)
        let save = app.buttons["native.settings.saveDailyLogging"]
        reveal(save, in: app)
        save.tap()
        let schedule = app.shellElement("native.settings.notificationSchedule")
        XCTAssertTrue(schedule.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(schedule.label.contains("Daily logging is off."))
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<6 {
            if element.exists && element.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(element.isHittable)
    }
}
