import XCTest

/// Person-wide choices of task 5.1 stay after a restart, and About opens the shipped license text.
@MainActor
final class NativePreferenceRestartTests: XCTestCase {
    func testPersonChoicesSurviveRestartAndAboutOpensLicense() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-auth", "authenticated"])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Everyday")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("0")
        let saveAccount = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(saveAccount, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        saveAccount.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("interface", in: app)
        choose("Sunday", in: "native.settings.weekStart", app: app)
        returnToSettingsRoot(in: app)

        openSettingsPage("appearance", in: app)
        let haptics = reveal("native.settings.haptics", in: app)
        XCTAssertEqual(haptics.value as? String, "1")
        setShellSwitch(haptics, to: "0")
        returnToSettingsRoot(in: app)

        openSettingsPage("notifications", in: app)
        setShellSwitch(reveal("native.settings.upcomingReminders", in: app), to: "1")
        dismissPermissionAlert(in: app)
        choose("3 days before", in: "native.settings.reminderLead", app: app)
        setShellSwitch(reveal("native.settings.monthlyReview", in: app), to: "1")
        returnToSettingsRoot(in: app)

        openSettingsPage("privacy", in: app)
        setShellSwitch(reveal("native.settings.appSwitcher", in: app), to: "1")
        setShellSwitch(reveal("native.settings.lock", in: app), to: "1")
        choose("After 5 minutes", in: "native.settings.lockTiming", app: app)

        app.terminate(); app.launch()
        let unlock = app.shellElement("native.lock.unlock")
        XCTAssertTrue(unlock.waitForExistence(timeout: shellTimeout), "A delayed lock must still lock a restart.")
        unlock.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        XCTAssertEqual(reveal("native.settings.appSwitcher", in: app).value as? String, "1")
        XCTAssertTrue(
            waitForShell(
                reveal("native.settings.lockTiming", in: app), property: "value", equals: "After 5 minutes"))
        returnToSettingsRoot(in: app)

        openSettingsPage("interface", in: app)
        XCTAssertTrue(
            waitForShell(reveal("native.settings.weekStart", in: app), property: "value", equals: "Sunday"))
        returnToSettingsRoot(in: app)

        openSettingsPage("appearance", in: app)
        XCTAssertEqual(reveal("native.settings.haptics", in: app).value as? String, "0")
        returnToSettingsRoot(in: app)

        openSettingsPage("notifications", in: app)
        XCTAssertTrue(
            waitForShell(
                reveal("native.settings.reminderLead", in: app), property: "value", equals: "3 days before"))
        XCTAssertEqual(reveal("native.settings.monthlyReview", in: app).value as? String, "1")
        returnToSettingsRoot(in: app)

        openSettingsPage("about", in: app)
        XCTAssertFalse(reveal("native.settings.about.version", in: app).label.isEmpty)
        reveal("native.settings.about.license.geist", in: app).tap()
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "SIL OPEN FONT LICENSE"))
                .firstMatch.waitForExistence(timeout: shellTimeout))
    }

    private func reveal(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        let element = app.shellElement(identifier)
        // A lazy list builds a row below the screen only after a scroll brings it near.
        for _ in 0..<4 where !element.waitForExistence(timeout: 5) { app.swipeUp() }
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), identifier)
        for _ in 0..<4 where !element.isHittable { app.swipeUp() }
        return element
    }

    private func choose(_ option: String, in identifier: String, app: XCUIApplication) {
        reveal(identifier, in: app).tap()
        let button = app.buttons[option]
        XCTAssertTrue(button.waitForExistence(timeout: shellTimeout), option)
        button.tap()
    }

    /// The system permission request belongs to SpringBoard; either answer leaves the stored choice.
    private func dismissPermissionAlert(in app: XCUIApplication) {
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
    }
}
