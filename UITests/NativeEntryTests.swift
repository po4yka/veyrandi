import XCTest

/// Real local ledger and draft stores. Each journey owns a fresh store identity across app relaunches.
@MainActor
final class NativeEntryTests: XCTestCase {
    func testManualDraftSurvivesPauseAndRelaunch() async {
        let identity = UUID().uuidString
        let args = ShellLaunch.english + ["-native-test-store", identity]
        let app = launchShell(args)
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.chooser").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        chooseAccount(app)
        XCTAssertTrue(app.shellElement("native.entry.amount").waitForExistence(timeout: shellTimeout))
        let amount = app.textFields["native.entry.amount"]
        amount.tap(); amount.typeText("12.")
        app.shellElement("native.entry.cancel").tap()
        app.buttons["Save draft and close"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        app.terminate()
        app.launchArguments = args; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        let draft = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
            .firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: shellTimeout))
        guard draft.exists else { return }
        draft.tap()
        XCTAssertTrue(app.textFields["native.entry.amount"].waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.textFields["native.entry.amount"].value as? String, "12.")
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
    }

    func testManualExpenseReachesSavedAndAddAnother() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.chooser").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["shell.sheet.close"].exists)
        capture(app, name: "Native Entry chooser EN")
        app.shellElement("native.entry.manual").tap()
        chooseAccount(app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        let save = app.shellElement("native.entry.save")
        XCTAssertTrue(save.isEnabled)
        capture(app, name: "Native Entry form EN")
        finishAmountInput(in: app)
        save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.entry.done"].exists)
        XCTAssertFalse(app.buttons["native.entry.cancel"].exists)
        XCTAssertFalse(app.buttons["Choose method"].exists)
        capture(app, name: "Native Entry Saved EN")
        app.shellElement("native.entry.another").tap()
        XCTAssertTrue(app.textFields["native.entry.amount"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
    }

    func testRepeatRecentRequiresConfirmationBeforeCreatingAnotherRecord() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        chooseAccount(app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        finishAmountInput(in: app)
        app.shellElement("native.entry.save").tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        app.shellElement("shell.toolbar.add").tap()
        let recent = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.recent."))
            .firstMatch
        XCTAssertTrue(recent.waitForExistence(timeout: shellTimeout))
        recent.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "12.50")
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Entry source"))
        let currency = app.shellElement("native.entry.originalCurrency")
        XCTAssertTrue(currency.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(currency.label.contains("EUR"))
        capture(app, name: "Native Repeat recent original values EN")
        app.buttons["native.entry.cancel"].tap()
        app.buttons["Discard draft"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        let transactions = app.shellRootControl(.transactions)
        let tabReady = await waitForNativeAction(transactions, in: app)
        XCTAssertTrue(tabReady)
        transactions.tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertEqual(rows.count, 1)
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(recent.waitForExistence(timeout: shellTimeout))
        recent.tap()
        let save = app.shellElement("native.entry.save")
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(rows.element(boundBy: 1).waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 2)
    }

    private func finishAmountInput(in app: XCUIApplication) {
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
    }

    private func chooseAccount(_ app: XCUIApplication) {
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        app.buttons["Entry source · EUR"].tap()
    }

    func testHiddenEditDoesNotExposePrefilledAmountOrOriginalDirection() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        chooseAccount(app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        finishAmountInput(in: app)
        let save = app.shellElement("native.entry.save")
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hidden = app.switches["shell.settings.amounts"]
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout))
        setShellSwitch(hidden, to: "1")
        XCTAssertEqual(hidden.value as? String, "1")
        app.buttons["shell.sheet.close"].tap()
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction.")).firstMatch.tap()
        XCTAssertTrue(app.buttons["native.transaction.edit"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.transaction.edit"].tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        capture(app, name: "Hidden Edit masked retained amount and kind EN")
        XCTAssertFalse((amount.value as? String ?? "").contains("12.50"))
        XCTAssertFalse(app.shellElement("native.entry.kind").label.contains("Expense"))
        amount.tap()
        XCTAssertFalse((amount.value as? String ?? "").contains("12.50"))
        XCTAssertTrue(save.isEnabled, "Masking retained input must not erase its exact raw amount.")
        amount.typeText("20.00")
        XCTAssertEqual(amount.value as? String, "20.00", "Only the active newly typed replacement is visible.")
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        guard inputDone.exists else { return }
        inputDone.tap()
        XCTAssertFalse((amount.value as? String ?? "").contains("20.00"))
        XCTAssertTrue(save.isEnabled, "Remasking must retain the replacement for explicit Save.")
        let correctedReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(correctedReady); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.staticTexts["€20.00"].exists)
        capture(app, name: "Hidden Edit explicit replacement Saved EN")
    }

    func testFilledTransferKeepsLabelsAndPersistsBothBalancesAndFeeOnce() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        let addAccount = app.buttons["native.accounts.add"]
        revealNativeOverview(addAccount, in: app)
        addAccount.tap()
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Transfer destination")
        app.textFields["native.setup.opening"].tap(); app.textFields["native.setup.opening"].typeText("100")
        let setupSave = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(setupSave, in: app)
        XCTAssertTrue(setupReady); setupSave.tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.kind").tap(); app.buttons["Transfer"].tap()
        chooseAccount(app)
        app.shellElement("native.entry.destination").tap(); app.buttons["Transfer destination · EUR"].tap()
        app.textFields["native.entry.amount"].tap(); app.textFields["native.entry.amount"].typeText("100")
        app.textFields["native.entry.fee"].tap(); app.textFields["native.entry.fee"].typeText("2")
        XCTAssertTrue(app.staticTexts["Amount"].exists)
        XCTAssertTrue(app.staticTexts["Fee"].exists)
        capture(app, name: "Native filled Transfer amount and fee labels EN")
        let save = app.shellElement("native.entry.save")
        if !save.isHittable { app.swipeUp() }
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        let accountRows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        revealNativeOverview(accountRows.firstMatch, in: app)
        let labels = accountRows.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(labels.contains { $0.contains("Entry source") && $0.contains("€398.00") })
        XCTAssertTrue(labels.contains { $0.contains("Transfer destination") && $0.contains("€200.00") })
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction.")).count, 1)
    }

    func testFullFormAndChooserPreferencesSurviveRelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createFirstAccount(app)
        await setEntryMode("Full form", in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.textFields["native.entry.amount"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.chooser").exists)
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Choose account"))
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
        capture(app, name: "Native full form unassigned default EN")
        app.buttons["native.entry.cancel"].tap()
        app.buttons["Discard draft"].tap()
        await setEntryMode("Choose method", in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.chooser").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["shell.sheet.close"].exists)
        XCTAssertFalse(app.textFields["native.entry.amount"].exists)
    }

    private func setEntryMode(_ value: String, in app: XCUIApplication) async {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let mode = app.shellElement("native.settings.entryMode")
        for _ in 0..<4 {
            if mode.exists && mode.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(mode.isHittable)
        mode.tap(); app.buttons[value].tap()
        let save = app.shellElement("native.settings.saveEntryDefaults")
        for _ in 0..<4 {
            if save.exists && save.isHittable { break }
            app.swipeUp()
        }
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.settings.entryDefaultsSaved").waitForExistence(timeout: shellTimeout))
        app.buttons["shell.sheet.close"].tap()
    }

    private func capture(_ app: XCUIApplication, name: String) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    private func createFirstAccount(_ app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Entry source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap(); opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }
}

extension NativeEntryTests {
    func testUnreadableDraftsCannotOpenConfiguredFormOrRepeatRecent() async {
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(base)
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        app.buttons["native.entry.manual"].tap()
        chooseAccount(app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        finishAmountInput(in: app)
        let save = app.buttons["native.entry.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        await setEntryMode("Full form", in: app)
        app.terminate()
        app.launchArguments = base + ["-native-test-draft-read-failure"]
        app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        let warning = app.staticTexts["Your drafts could not be opened. Retry before starting another record."]
        XCTAssertTrue(warning.waitForExistence(timeout: shellTimeout))
        assertDraftRecoveryVisible(in: app, warning: warning)
        XCTAssertTrue(app.shellElement("native.entry.chooser").exists)
        XCTAssertFalse(app.shellElement("native.entry.form").exists)
        XCTAssertFalse(app.buttons["native.entry.manual"].isEnabled)
        let recent = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.recent."))
            .firstMatch
        let chooser = app.shellElement("native.entry.chooser")
        for _ in 0..<4 where !recent.exists { chooser.swipeUp() }
        if !recent.exists {
            let hierarchy = XCTAttachment(string: app.debugDescription)
            hierarchy.name = "Unreadable drafts chooser after bounded Recent positioning"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            capture(app, name: "Unreadable drafts Recent positioning failure")
        }
        XCTAssertTrue(recent.exists)
        XCTAssertFalse(recent.isEnabled)
        capture(app, name: "Unreadable draft family blocks automatic and recent entry")
        app.terminate(); app.launchArguments = base; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.entry.save"].isEnabled)
        XCTAssertFalse(warning.exists)
    }

    private func assertDraftRecoveryVisible(in app: XCUIApplication, warning: XCUIElement) {
        let chooser = app.shellElement("native.entry.chooser")
        let viewport = chooser.frame.intersection(app.windows.firstMatch.frame)
        let retry = app.buttons["Retry"]
        XCTAssertFalse(viewport.isEmpty)
        XCTAssertFalse(warning.frame.isEmpty)
        XCTAssertTrue(viewport.contains(warning.frame), "Full warning must fit inside chooser viewport: \(viewport).")
        XCTAssertTrue(retry.exists)
        XCTAssertFalse(retry.frame.isEmpty)
        XCTAssertTrue(viewport.contains(retry.frame), "Full Retry must fit inside chooser viewport: \(viewport).")
        XCTAssertTrue(retry.isHittable, "Recovery is usable immediately without scrolling.")
    }

    func testKnownFailedPreparedSaveCanBeExplicitlyDiscardedAndStaysDiscarded() async {
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(base + ["-native-test-review-save-failure"])
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        app.buttons["native.entry.manual"].tap()
        chooseAccount(app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        finishAmountInput(in: app)
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.entry.failure").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        app.buttons["native.entry.cancel"].tap()
        let discard = app.buttons["Discard draft"]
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
        let reviews = app.buttons["native.settings.reviews"]
        for _ in 0..<5 where !reviews.isHittable { app.swipeUp() }
        XCTAssertTrue(reviews.waitForExistence(timeout: shellTimeout)); reviews.tap()
        XCTAssertTrue(app.staticTexts["No unfinished changes"].waitForExistence(timeout: shellTimeout))
        app.navigationBars["Unfinished changes"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(
                forDuration: 0.1,
                thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)))
        XCTAssertTrue(app.shellElement("native.reviews").waitForNonExistence(timeout: shellTimeout))
        let settingsClose = app.buttons["shell.sheet.close"]
        let closeReady = await waitForNativeAction(settingsClose, in: app)
        XCTAssertTrue(closeReady); guard closeReady else { return }; settingsClose.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForNonExistence(timeout: shellTimeout))
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("500.00"))
        capture(app, name: "Confirmed prepared Entry discard preserves original cash")
    }
}
