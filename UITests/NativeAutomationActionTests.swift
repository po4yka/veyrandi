import XCTest

/// The Record action path after iOS hands it to the app. Shortcuts and Siri themselves are not driven here.
@MainActor
final class NativeAutomationActionTests: XCTestCase {
    private let draftRow = NSPredicate(format: "identifier BEGINSWITH 'native.entry.draft.'")

    func testRecordActionOpensReviewAndSurvivesCloseBehindTheLock() async {
        let app = await launchAcceptedShell(
            ShellLaunch.english + ["-native-test-record-action", "-native-test-auth", "authenticated"])

        let form = app.shellElement("native.entry.form")
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "7.25")

        // The app closes before review. The next launch is behind the lock, and it shows no draft content.
        app.terminate()
        app.launchArguments.removeAll { $0 == "-native-test-record-action" }
        app.launchArguments.append("-native-test-lock-enabled")
        app.launch()
        XCTAssertTrue(app.shellElement("native.lock.title").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(form.exists)
        XCTAssertFalse(amount.exists)
        let unlock = app.shellElement("native.lock.unlock")
        unlock.tap()
        XCTAssertTrue(unlock.waitForNonExistence(timeout: shellTimeout))

        // Nothing was saved: the action is still a draft in Add.
        let add = app.shellElement("shell.toolbar.add")
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        add.tap()
        // Add opens at a partial height, so the row can start below the visible part of the list.
        let draft = app.buttons.matching(draftRow).firstMatch
        showCoreControl(draft, in: app)
        draft.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "7.25")
    }

    func testARequestSurvivesTheEndOfTheAppBeforeTheBookOpens() async {
        let app = await launchAcceptedShell(ShellLaunch.english + ["-native-test-auth", "authenticated"])
        // The first launch writes the action catalog of the open book.
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.terminate()
        app.launchArguments.append("-native-test-record-action-then-end")
        app.launch()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: shellTimeout), "The app ends before any book opens.")

        app.launchArguments.removeAll { $0 == "-native-test-record-action-then-end" }
        app.launch()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout), "The request opens for review after a relaunch.")
        XCTAssertEqual(amount.value as? String, "7.25")
    }

    func testSettingsHubListsTheRealActionsInBothLanguages() async {
        for (launch, title, action) in [
            (ShellLaunch.english, "Shortcuts and Siri", "Record transfer"),
            (ShellLaunch.russian, "Быстрые команды и Siri", "Записать перевод"),
        ] {
            let app = await launchAcceptedShell(launch)
            openShellSheet(from: "shell.toolbar.avatar", in: app)
            openSettingsPage("connections", in: app)
            let hub = app.buttons["native.settings.shortcuts"]
            XCTAssertTrue(hub.waitForExistence(timeout: shellTimeout))
            hub.tap()
            XCTAssertTrue(app.shellElement("native.settings.shortcuts.hub").waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(app.navigationBars[title].exists)
            XCTAssertTrue(app.staticTexts[action].exists)
            XCTAssertFalse(app.staticTexts["Installed"].exists)
            app.terminate()
        }
    }
}
