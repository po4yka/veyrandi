import XCTest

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

        app.launchArguments.removeAll { $0 == "-native-test-record-action" }
        app.launchArguments.append("-native-test-lock-enabled")
        restartShell(app)
        XCTAssertTrue(app.shellElement("native.lock.title").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(form.exists)
        XCTAssertFalse(amount.exists)
        let unlock = app.shellElement("native.lock.unlock")
        unlock.tap()
        XCTAssertTrue(unlock.waitForNonExistence(timeout: shellTimeout))

        let add = app.shellElement("shell.toolbar.add")
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        add.tap()
        app.openEntryMethods()
        let draft = app.buttons.matching(draftRow).firstMatch
        showCoreControl(draft, in: app)
        draft.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "7.25")
    }

    func testSaveFromTheConfirmationRecordsTheExpenseWithNoDraft() async {
        let app = await launchAcceptedShell(
            ShellLaunch.english + ["-native-test-record-action-save", "-native-test-auth", "authenticated"])
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.form").exists, "Save opens no review.")
        selectShellRoot(.transactions, in: app)
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '7.25'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "The saved expense shows in Transactions.")
        let add = app.shellElement("shell.toolbar.add")
        add.tap()
        XCTAssertFalse(
            app.buttons.matching(draftRow).firstMatch.waitForExistence(timeout: 2), "Save leaves no draft.")
    }

    func testARequestSurvivesTheEndOfTheAppBeforeTheBookOpens() async {
        let app = await launchAcceptedShell(
            ShellLaunch.english + ["-native-test-auth", "authenticated", "-native-test-catalog-signal"])
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            app.shellElement("native.test.surfaces.catalog").waitForExistence(timeout: shellTimeout),
            "The open book must write its automation catalog before the app ends.")
        app.terminate()
        app.launchArguments.append("-native-test-record-action-then-end")
        app.launch()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: shellTimeout), "The app ends before any book opens.")

        app.launchArguments.removeAll { $0 == "-native-test-record-action-then-end" }
        restartShell(app)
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
