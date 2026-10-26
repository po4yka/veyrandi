import XCTest

@MainActor
final class NativeEntryDefaultPrivacyTests: XCTestCase {
    func testHiddenSavedAccountRequiresDeliberateRevealWithoutChangingDefault() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Salary EUR900 more income")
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
        openSettingsPage("entryMode", in: app)
        let mode = app.shellElement("native.settings.entryMode")
        reveal(mode, in: app)
        mode.tap()
        app.buttons["Amount first"].tap()
        app.shellElement("native.settings.saveEntryDefaults").tap()
        XCTAssertTrue(app.shellElement("native.settings.entryDefaultsSaved").waitForExistence(timeout: shellTimeout))
        returnToSettingsRoot(in: app)
        openSettingsPage("account", in: app)
        let account = app.shellElement("native.settings.defaultAccount")
        account.tap()
        app.buttons["Salary EUR900 more income · EUR"].tap()
        app.shellElement("native.settings.saveEntryDefaults").tap()
        XCTAssertTrue(app.shellElement("native.settings.entryDefaultsSaved").waitForExistence(timeout: shellTimeout))
        returnToSettingsRoot(in: app)
        let hidden = app.shellElement("shell.settings.amounts")
        for _ in 0..<4 {
            if hidden.isHittable { break }
            app.swipeDown()
        }
        setShellSwitch(hidden, to: "1")
        XCTAssertTrue(waitForShell(hidden, property: "value", equals: "1"))
        openSettingsPage("account", in: app)
        reveal(account, in: app)
        XCTAssertFalse(account.isEnabled)
        let projected = account.label + " " + (account.value as? String ?? "")
        XCTAssertFalse(projected.contains("Salary"))
        XCTAssertFalse(projected.contains("900"))
        XCTAssertFalse(projected.contains("income"))
        keepDefaultCapture(in: app, name: "Hidden saved default account before deliberate reveal")
        let show = app.buttons["native.settings.showAccountDetails"]
        XCTAssertTrue(show.exists)
        show.tap()
        XCTAssertTrue(account.isEnabled)
        XCTAssertTrue((account.label + " " + (account.value as? String ?? "")).contains("Salary EUR900 more income"))
        returnToSettingsRoot(in: app)
        openSettingsPage("entryMode", in: app)
        XCTAssertTrue((mode.label + " " + (mode.value as? String ?? "")).contains("Amount first"))
        keepDefaultCapture(in: app, name: "Explicit account reveal preserves entry defaults")
        assertDefaultAfterRelaunch(app, arguments: args)
    }

    private func keepDefaultCapture(in app: XCUIApplication, name: String) {
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = name
        capture.lifetime = .keepAlways
        add(capture)
    }

    private func assertDefaultAfterRelaunch(_ app: XCUIApplication, arguments: [String]) {
        app.terminate()
        app.launchArguments = arguments
        app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.textFields["native.entry.amount"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Salary EUR900 more income"))
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 {
            if element.exists && element.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(element.isHittable)
    }
}
