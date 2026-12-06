import XCTest

@MainActor
final class NativePreferenceRestartTests: XCTestCase {
    func testPersonChoicesSurviveRestartAndAboutOpensLicense() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Everyday"),
            ShellLaunch.english + ["-native-test-auth", "authenticated"])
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
        XCTAssertTrue(
            waitForShell(
                reveal("native.settings.lockTiming", in: app), property: "value", equals: "After 5 minutes"))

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

    func testTiltAndTouchEffectsSwitchIsBelowHapticsAndChanges() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Everyday"),
            ShellLaunch.english + ["-native-test-auth", "authenticated"])
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        let haptics = reveal("native.settings.haptics", in: app)
        let effects = reveal("native.settings.tiltAndTouch", in: app)
        XCTAssertEqual(effects.label, "Tilt and touch effects")
        XCTAssertGreaterThanOrEqual(effects.frame.minY, haptics.frame.maxY - 1, "The switch is below Haptics.")
        if effects.value as? String == "0" { setShellSwitch(effects, to: "1") }
        setShellSwitch(effects, to: "0")
        setShellSwitch(effects, to: "1")
    }

    func testAppIconChoiceChangesTheIconAndSurvivesRestart() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Everyday"),
            ShellLaunch.english + ["-native-test-auth", "authenticated"])
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        if !reveal("native.settings.appIcon.dollarSign", in: app).isSelected {
            chooseIcon("dollarSign", in: app)
        }
        XCTAssertFalse(reveal("native.settings.appIcon.noSign", in: app).isSelected)

        chooseIcon("noSign", in: app)
        XCTAssertFalse(reveal("native.settings.appIcon.dollarSign", in: app).isSelected)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Appearance settings with the icon with no sign selected"
        screen.lifetime = .keepAlways; add(screen)

        chooseIcon("spindle", in: app)
        XCTAssertFalse(reveal("native.settings.appIcon.noSign", in: app).isSelected)
        let spindle = XCTAttachment(screenshot: app.screenshot())
        spindle.name = "Appearance settings with the spindle selected"
        spindle.lifetime = .keepAlways; add(spindle)

        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        XCTAssertTrue(
            reveal("native.settings.appIcon.spindle", in: app).isSelected,
            "Settings must mark the icon that the system shows after a restart.")

        chooseIcon("dollarSign", in: app)
        XCTAssertFalse(reveal("native.settings.appIcon.spindle", in: app).isSelected)
    }

    private func chooseIcon(_ icon: String, in app: XCUIApplication) {
        let row = reveal("native.settings.appIcon.\(icon)", in: app)
        row.tap()
        let own = app.alerts.buttons.firstMatch
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.firstMatch
        XCTAssertEqual(
            pollUntil { own.exists || system.exists }, .completed, "The system must confirm the change of the icon.")
        (own.exists ? own : system).tap()
        XCTAssertEqual(pollUntil { row.isSelected }, .completed, "\(icon) must have the selected mark.")
    }

    private func reveal(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        let element = app.shellElement(identifier)
        for _ in 0..<4 { guard !element.waitForExistence(timeout: 5) else { break }; app.swipeUp() }
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), identifier)
        for _ in 0..<4 { guard !element.isHittable else { break }; app.swipeUp() }
        return element
    }

    private func choose(_ option: String, in identifier: String, app: XCUIApplication) {
        reveal(identifier, in: app).tap()
        let button = app.buttons[option]
        XCTAssertTrue(button.waitForExistence(timeout: shellTimeout), option)
        button.tap()
    }

    private func dismissPermissionAlert(in app: XCUIApplication) {
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
    }
}
