import XCTest

/// Task 5.1 scope: person choices follow the person into every space; the default account stays in its space.
extension NativeBackupTests {
    func testPersonChoicesFollowEverySpaceAndDefaultAccountStaysInItsSpace() async throws {
        let identity = UUID().uuidString
        let app = launchShell(ShellLaunch.english + ["-native-test-store", identity])
        let secondName = "Second space"
        await createVerifiedLocalBackup(in: app)
        let restore = app.buttons["native.data.restore.open"]
        for _ in 0..<8 where !restore.isHittable { app.swipeDown() }
        let restoreReady = await waitForNativeAction(restore, in: app)
        XCTAssertTrue(restoreReady); guard restoreReady else { return }; restore.tap()
        guard await prepareOriginalRestore(in: app, name: secondName) else { return }
        let confirm = app.buttons["native.data.restore.confirm"]
        for _ in 0..<8 where !confirm.isHittable { app.swipeUp() }
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady); guard confirmReady else { return }; confirm.tap()
        XCTAssertTrue(app.shellElement("native.data.restore.saved").waitForExistence(timeout: shellTimeout))
        let open = app.buttons["native.data.restore.openAccepted"]
        let openReady = await waitForNativeAction(open, in: app)
        XCTAssertTrue(openReady); guard openReady else { return }; open.tap()
        let avatar = app.buttons["shell.toolbar.avatar"]
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(avatar.label.contains(secondName), "The restored space must be open: \(avatar.label)")

        // Change one choice of each person-wide group and the default account in the second space.
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        scopeChoose("Sage", in: "native.settings.palette", app: app)
        returnToSettingsRoot(in: app)
        openSettingsPage("interface", in: app)
        scopeChoose("Sunday", in: "native.settings.weekStart", app: app)
        returnToSettingsRoot(in: app)
        openSettingsPage("entryMode", in: app)
        scopeChoose("Amount first", in: "native.settings.entryMode", app: app)
        saveEntryDefaults(in: app)
        returnToSettingsRoot(in: app)
        openSettingsPage("account", in: app)
        scopeChoose("Backup source · EUR", in: "native.settings.defaultAccount", app: app)
        saveEntryDefaults(in: app)
        returnToSettingsRoot(in: app)
        closeShellSheet(in: app)

        // Open the first space; its space identifier is the test store identity.
        app.open(try SurfaceLink.url("overview", space: identity))
        // With more than one space, the avatar is the space menu and its label names the space.
        let first = NSPredicate(format: "label BEGINSWITH %@ AND NOT (label CONTAINS %@)", "Space:", secondName)
        let switched = await XCTWaiter.fulfillment(
            of: [XCTNSPredicateExpectation(predicate: first, object: avatar)], timeout: shellTimeout)
        XCTAssertEqual(switched, .completed, "The link must open the first space: \(avatar.label)")
        assertScope(in: app, phase: "first space")

        app.terminate(); app.launch()
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(avatar.label.contains(secondName), "A restart must reopen the last space: \(avatar.label)")
        assertScope(in: app, phase: "first space after a restart")
    }

    /// The person choices show in this space, and the default account of the other space does not.
    private func assertScope(in app: XCUIApplication, phase: String) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let checks = [
            ("appearance", "native.settings.palette", "Sage"),
            ("interface", "native.settings.weekStart", "Sunday"),
            ("entryMode", "native.settings.entryMode", "Amount first"),
            ("account", "native.settings.defaultAccount", "No default account"),
        ]
        for (page, control, value) in checks {
            openSettingsPage(page, in: app)
            let element = scopeReveal(control, in: app)
            XCTAssertTrue(shows(element, value), "\(control) must be \(value) in the \(phase): \(element.label)")
            returnToSettingsRoot(in: app)
        }
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Settings in the \(phase)"
        screen.lifetime = .keepAlways
        add(screen)
        closeShellSheet(in: app)
    }

    private func saveEntryDefaults(in app: XCUIApplication) {
        app.shellElement("native.settings.saveEntryDefaults").tap()
        XCTAssertTrue(app.shellElement("native.settings.entryDefaultsSaved").waitForExistence(timeout: shellTimeout))
    }

    private func scopeReveal(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        let element = app.shellElement(identifier)
        for _ in 0..<4 where !element.waitForExistence(timeout: 5) { app.swipeUp() }
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), identifier)
        for _ in 0..<4 where !element.isHittable { app.swipeUp() }
        return element
    }

    private func scopeChoose(_ option: String, in identifier: String, app: XCUIApplication) {
        scopeReveal(identifier, in: app).tap()
        let button = app.buttons[option].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: shellTimeout), option)
        button.tap()
        XCTAssertTrue(shows(app.shellElement(identifier), option), option)
    }

    /// A menu picker states its choice in its value, or after its title in its label.
    private func shows(_ element: XCUIElement, _ option: String) -> Bool {
        let predicate = NSPredicate(format: "value == %@ OR label ENDSWITH %@", option, ", " + option)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: shellTimeout) == .completed
    }
}
