import XCTest

/// Actual local record effects survive relaunch and grouped recovery without duplicate fees.
@MainActor
final class NativeRecordRecoveryTests: XCTestCase {
    func testReviewedTrashAndRestoreSurviveRelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createExpense(app)
        app.shellRootControl(.transactions).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        let trash = app.buttons["native.transaction.trash"]
        XCTAssertTrue(trash.waitForExistence(timeout: shellTimeout))
        guard trash.exists else { return }
        trash.tap()
        let confirmTrash = app.buttons["native.records.confirm"]
        XCTAssertTrue(confirmTrash.waitForExistence(timeout: shellTimeout))
        confirmTrash.tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(row.exists)
        app.terminate()
        _ = launchShell(args)
        app.shellRootControl(.transactions).tap()
        chooseRootMoreItem("shell.more.trash", in: app)
        let removed = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.trash.group."))
            .firstMatch
        XCTAssertTrue(removed.waitForExistence(timeout: shellTimeout))
        removed.tap()
        app.buttons["native.trash.restore"].tap()
        let confirmRestore = app.buttons["native.records.confirm"]
        XCTAssertTrue(confirmRestore.waitForExistence(timeout: shellTimeout))
        confirmRestore.tap()
        XCTAssertTrue(removed.waitForNonExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        app.terminate()
        _ = launchShell(args)
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
                .count, 1)
    }

    private func createExpense(_ app: XCUIApplication) async {
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Recovery source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("100")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.buttons["native.entry.manual"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.manual"].tap()
        app.shellElement("native.entry.account").tap()
        app.buttons["Recovery source · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        XCTAssertEqual(amount.value as? String, "12.50")
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let entrySave = app.shellElement("native.entry.save")
        let entryReady = await waitForNativeAction(entrySave, in: app)
        XCTAssertTrue(entryReady)
        entrySave.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
    }
}

extension NativeEntryTests {
    func testKnownFailedPreparedSaveCanBeExplicitlyDiscardedAndStaysDiscarded() async throws {
        try await assertFailedPreparedSaveCanBeDiscarded(arguments: ShellLaunch.english)
    }

    func testLargestFailedPreparedSaveIsVisibleAndCanBeDiscarded() async throws {
        try await assertFailedPreparedSaveCanBeDiscarded(arguments: ShellLaunch.english + ShellLaunch.largestText)
    }

    func testRussianLargestFailedPreparedSaveIsVisibleAndCanBeDiscarded() async throws {
        try await assertFailedPreparedSaveCanBeDiscarded(arguments: ShellLaunch.russian + ShellLaunch.largestText)
    }

    /// A failed save keeps the prepared draft. After a relaunch the draft reopens and saves the same
    /// record once, and the cash changes once.
    func testFailedManualSaveRecoversFromItsDraftAfterRelaunchAndSavesOnce() async throws {
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(base + ["-native-test-review-save-failure"])
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        app.buttons["native.entry.manual"].tap()
        chooseAccount(app)
        let amount = app.textFields["native.entry.amount"]
        showCoreControl(amount, in: app, completeFrame: true)
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        await finishAmountInput(in: app)
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        save.tap()
        try await assertEntryFailureFeedback(in: app, retryLabel: "Retry")
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)

        app.terminate(); app.launchArguments = base; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        assertCash("500.00", in: app)
        app.shellElement("shell.toolbar.add").tap()
        let drafts = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
        showCoreControl(drafts.firstMatch, in: app)
        XCTAssertEqual(drafts.count, 1, "The failed save keeps one draft.")
        drafts.firstMatch.tap()
        XCTAssertTrue(app.textFields["native.entry.amount"].waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.textFields["native.entry.amount"].value as? String, "12.50")
        capture(app, name: "Recovered failed manual save draft")
        let retry = app.buttons["native.entry.save"]
        let retryReady = await waitForNativeAction(retry, in: app)
        XCTAssertTrue(retryReady); guard retryReady else { return }
        retry.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))

        app.terminate(); app.launchArguments = base; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        assertCash("487.50", in: app)
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.chooser").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(drafts.count, 0, "A saved draft is removed.")
        app.buttons["shell.sheet.close"].tap()
        shellTabButton(.transactions, in: app).tap()
        let records = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.transaction.", "12.50"))
        XCTAssertTrue(records.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(records.count, 1, "The recovered draft saves one record.")
        capture(app, name: "One recovered manual record after relaunch")
    }

    private func assertCash(_ amount: String, in app: XCUIApplication) {
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains(amount), "Cash: " + account.label)
    }

    private func assertFailedPreparedSaveCanBeDiscarded(arguments: [String]) async throws {
        let russian = arguments.contains("ru_RU")
        let base = arguments + ["-native-test-store", UUID().uuidString]
        let app = launchShell(base + ["-native-test-review-save-failure"])
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        app.buttons["native.entry.manual"].tap()
        chooseAccount(app)
        let amount = app.textFields["native.entry.amount"]
        showCoreControl(amount, in: app, completeFrame: true)
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText(russian ? "12,50" : "12.50")
        await finishAmountInput(in: app)
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        save.tap()
        try await assertEntryFailureFeedback(in: app, retryLabel: russian ? "Повторить" : "Retry")
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        app.buttons["native.entry.cancel"].tap()
        let discard = app.buttons[russian ? "Удалить черновик" : "Discard draft"]
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(discard.isEnabled)
        guard discard.isEnabled else { return }
        discard.tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("shell.toolbar.add").isHittable)
        app.terminate(); app.launchArguments = base; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        let drafts = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
        XCTAssertEqual(drafts.count, 0)
        app.buttons["shell.sheet.close"].tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("reviews", in: app)
        XCTAssertTrue(
            app.staticTexts[russian ? "Незавершённых изменений нет" : "No unfinished changes"].waitForExistence(
                timeout: shellTimeout))
        app.navigationBars[russian ? "Незавершённые изменения" : "Unfinished changes"].coordinate(
            withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)
        )
        .press(
            forDuration: 0.1,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)))
        XCTAssertTrue(app.shellElement("native.reviews").waitForNonExistence(timeout: shellTimeout))
        let settingsClose = app.buttons["shell.sheet.close"]
        let closeReady = await waitForNativeAction(settingsClose, in: app)
        XCTAssertTrue(closeReady); guard closeReady else { return }; settingsClose.tap()
        XCTAssertTrue(app.navigationBars[russian ? "Настройки" : "Settings"].waitForNonExistence(timeout: shellTimeout))
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains(russian ? "500,00" : "500.00"))
        capture(app, name: "Confirmed prepared Entry discard preserves original cash")
    }
}
