import XCTest

/// A refused unlock keeps the gate and the place of the person. The test replies come from the isolated DEBUG boundary.
@MainActor
extension NativeLockTests {
    func testCancelledAndFailedUnlockKeepTheUnsavedEntryBehindTheGate() async throws {
        let app = launchLock(result: "authenticated,cancelled,failed,authenticated", enabled: true)
        unlock(app)
        await createAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.account").tap()
        app.buttons["Safe account · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        amount.typeText("12.50")
        let form = app.shellElement("native.entry.form")

        XCUIDevice.shared.press(.home)
        app.activate()
        assertRefusedUnlock(app, status: "Authentication cancelled", hides: [form, amount], name: "Cancelled unlock")
        assertRefusedUnlock(
            app, status: "Authentication failed. Try again.", hides: [form, amount], name: "Failed unlock")
        unlock(app)
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "12.50")
    }

    func testCancelledUnlockKeepsTheRecordDetailBehindTheGate() async throws {
        let app = launchLock(result: "authenticated,cancelled,authenticated", enabled: true)
        unlock(app)
        await createAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.account").tap()
        app.buttons["Safe account · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        amount.typeText("20")
        let save = app.shellElement("native.entry.save")
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        selectShellRoot(.transactions, in: app)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", "native\\.transaction\\.[0-9A-F-]{36}")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        let detail = app.shellElement("native.transaction.detail")
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))

        XCUIDevice.shared.press(.home)
        app.activate()
        assertRefusedUnlock(app, status: "Authentication cancelled", hides: [detail], name: "Locked record detail")
        unlock(app)
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
    }

    func testUnlockControlNamesTheEnrolledBiometry() {
        let faceID = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-auth", "cancelled",
                "-native-test-lock-enabled", "-native-test-biometry", "faceID",
            ])
        let control = faceID.shellElement("native.lock.unlock")
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(control.label, "Unlock with Face ID")
        control.tap()
        XCTAssertTrue(faceID.shellElement("native.lock.status").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(control.label, "Unlock with Face ID")
        faceID.terminate()

        let touchID = launchShell(
            ShellLaunch.russian + [
                "-native-test-store", UUID().uuidString, "-native-test-auth", "cancelled",
                "-native-test-lock-enabled", "-native-test-biometry", "touchID",
            ])
        let russian = touchID.shellElement("native.lock.unlock")
        XCTAssertTrue(russian.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(russian.label, "Разблокировать с Touch ID")
    }

    private func assertRefusedUnlock(
        _ app: XCUIApplication, status: String, hides hidden: [XCUIElement], name: String,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let control = app.shellElement("native.lock.unlock")
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout), file: file, line: line)
        control.tap()
        let message = app.shellElement("native.lock.status")
        XCTAssertTrue(message.waitForExistence(timeout: shellTimeout), file: file, line: line)
        XCTAssertTrue(waitForShell(message, property: "label", equals: status), file: file, line: line)
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout), file: file, line: line)
        for element in hidden { XCTAssertFalse(element.exists, file: file, line: line) }
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
