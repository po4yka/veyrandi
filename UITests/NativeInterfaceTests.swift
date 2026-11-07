import XCTest

/// Language/region changes use real preferences and retain the original parsing locale of a paused draft.
@MainActor
final class NativeInterfaceTests: XCTestCase {
    func testRussianRegionSurvivesRelaunchAndPreservesPausedEnglishInput() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-auth", "authenticated"])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Reserve exact name")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("0")
        let saveAccount = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(saveAccount, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        saveAccount.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.account").tap()
        app.buttons["Reserve exact name · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        app.buttons["native.entry.cancel"].tap()
        app.buttons["Save draft and close"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("interface", in: app)
        let language = app.shellElement("native.settings.language")
        XCTAssertTrue(language.waitForExistence(timeout: shellTimeout))
        guard language.exists else { return }
        if !language.isHittable { app.swipeUp() }
        language.tap()
        app.buttons["Русский"].tap()
        let chosen = XCTAttachment(string: app.debugDescription)
        chosen.name = "Full application after accepted Russian language selection"
        chosen.lifetime = .keepAlways
        add(chosen)
        let chosenScreen = XCTAttachment(screenshot: app.screenshot())
        chosenScreen.name = "Rendered application after accepted Russian language selection"
        chosenScreen.lifetime = .keepAlways
        add(chosenScreen)
        XCTAssertTrue(waitForShell(language, property: "value", equals: "Русский"))
        let region = app.shellElement("native.settings.region")
        if !region.isHittable { app.swipeUp() }
        region.tap()
        app.buttons["native.settings.region.RU"].tap()
        XCTAssertTrue(waitForShell(region, property: "value", equals: "Россия"))
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("interface", in: app)
        for _ in 0..<4 {
            if language.exists && language.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(waitForShell(language, property: "value", equals: "Русский"))
        if !region.isHittable { app.swipeUp() }
        XCTAssertTrue(waitForShell(region, property: "value", equals: "Россия"))
        returnToSettingsRoot(in: app)
        openSettingsPage("privacy", in: app)
        let lock = app.shellElement("native.settings.lock")
        for _ in 0..<4 {
            if lock.exists && lock.isHittable { break }
            app.swipeDown()
        }
        XCTAssertTrue(lock.isHittable)
        setShellSwitch(lock, to: "1")
        app.shellElement("native.settings.lockNow").tap()
        let unlock = app.shellElement("native.lock.unlock")
        XCTAssertTrue(unlock.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(unlock.label, "Разблокировать")
        let gate = XCTAttachment(screenshot: app.screenshot())
        gate.name = "Accepted Russian interface in separate lock window"
        gate.lifetime = .keepAlways
        add(gate)
        unlock.tap()
        XCTAssertTrue(app.shellElement("shell.sheet.close").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.sheet.close").tap()
        app.shellElement("shell.toolbar.add").tap()
        let draft = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
            .firstMatch
        // Add opens at a partial height, and its lazy list creates the row only when it scrolls into view.
        showCoreControl(draft, in: app)
        draft.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "12.50")
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Reserve exact name"))
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("EUR"))
        XCTAssertTrue(app.shellElement("native.entry.save").isEnabled)
        let retained = XCTAttachment(screenshot: app.screenshot())
        retained.name = "Russian display retains English draft input and exact account identity"
        retained.lifetime = .keepAlways
        add(retained)
    }
}
