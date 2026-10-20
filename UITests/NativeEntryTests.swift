import Foundation
import XCTest

/// Real local ledger and draft stores. Each journey owns a fresh store identity across app relaunches.
@MainActor
final class NativeEntryTests: XCTestCase {
    func testManualCancelKeepsIncompleteRawInputUntilExplicitDiscard() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        manual.tap()
        chooseAccount(app)
        let form = app.shellElement("native.entry.form")
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        amount.typeText("12.")
        await finishAmountInput(in: app)
        app.buttons["native.entry.cancel"].tap()
        let keepEditing = app.buttons["Keep editing"]
        XCTAssertTrue(keepEditing.waitForExistence(timeout: shellTimeout))
        keepEditing.tap()
        XCTAssertTrue(keepEditing.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "12.")
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
        capture(app, name: "Native Entry Keep editing retains incomplete raw input EN")
        app.buttons["native.entry.cancel"].tap()
        let discard = app.buttons["Discard draft"]
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        discard.tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
    }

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
        await finishAmountInput(in: app)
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
        await finishAmountInput(in: app)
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

    private func finishAmountInput(in app: XCUIApplication) async {
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(inputDone, in: app)
        let screen = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screen.name = "Manual entry original full screen before input Done"
        screen.lifetime = .keepAlways
        add(screen)
        let hierarchy = XCTAttachment(string: "Done ready: \(ready)\n" + app.debugDescription)
        hierarchy.name = "Manual entry full hierarchy before input Done"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        XCTAssertTrue(ready, "The native input Done action must have a ready activation frame.")
        guard ready else { return }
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
        await finishAmountInput(in: app)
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
        let image = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    private func createFirstAccount(_ app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        let currency = app.buttons["EUR"].firstMatch
        guard await prepareNativeSetupControl(currency, before: "native.setup.continue", in: app) else { return }
        currency.tap()
        let next = app.buttons["native.setup.continue"]
        let nextReady = await waitForNativeAction(next, in: app)
        XCTAssertTrue(nextReady, "The selected currency must enable a reachable native Continue action.")
        guard nextReady else { return }
        next.tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Entry source")
        let opening = app.textFields["native.setup.opening"]
        guard await prepareNativeSetupControl(opening, before: "native.setup.save", in: app) else { return }
        opening.tap(); opening.typeText("500")
        XCTAssertEqual(opening.value as? String, "500")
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
        await finishAmountInput(in: app)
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
        await finishAmountInput(in: app)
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

extension NativeEntryTests {
    func testRussianCrossCurrencyTransferRetainsCommaInputAndExactBalances() async throws {
        let args = ShellLaunch.russian + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createFirstAccount(app)
        await createRussianTransferDestination(in: app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        manual.tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.kind").tap()
        let transfer = app.buttons["Перевод"]
        XCTAssertTrue(transfer.waitForExistence(timeout: shellTimeout))
        transfer.tap()
        chooseAccount(app)
        app.shellElement("native.entry.destination").tap()
        let destination = app.buttons["Transfer destination · USD"]
        XCTAssertTrue(destination.waitForExistence(timeout: shellTimeout))
        destination.tap()
        let inputs = [
            ("native.entry.amount", "100,24"), ("native.entry.received", "125,30"),
            ("native.entry.rate", "1,2500"), ("native.entry.fee", "2,26"),
        ]
        for (identifier, raw) in inputs {
            let field = revealRussianTransferField(identifier, in: app)
            field.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
            field.typeText(raw)
            XCTAssertEqual(field.value as? String, raw)
            XCTAssertEqual(app.buttons["native.entry.inputDone"].label, "Готово")
            await finishAmountInput(in: app)
            XCTAssertEqual(field.value as? String, raw, "Done must retain the exact localized input.")
            XCTAssertTrue(app.shellElement("native.entry.form").exists)
            XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        }
        XCTAssertTrue(app.buttons["native.entry.save"].isEnabled)
        capture(app, name: "Russian transfer exact comma amount received rate and fee after native Done")
        app.buttons["native.entry.cancel"].tap()
        let pause = app.buttons["Сохранить черновик и закрыть"]
        XCTAssertTrue(pause.waitForExistence(timeout: shellTimeout))
        pause.tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = args; app.launch()
        openShellSheet(from: "shell.toolbar.add", in: app)
        let drafts = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
        XCTAssertTrue(drafts.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(drafts.count, 1)
        drafts.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForExistence(timeout: shellTimeout))
        for (identifier, raw) in inputs {
            let field = revealRussianTransferField(identifier, in: app)
            XCTAssertEqual(field.value as? String, raw, "The real draft must retain all four original raw inputs.")
        }
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        try assertRussianTransferBalances(in: app)
        shellTabButton(.transactions, in: app).tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction.")).count, 1)
        capture(app, name: "Russian cross-currency transfer accepted once after exact raw draft restoration")
    }

    private func createRussianTransferDestination(in app: XCUIApplication) async {
        let create = app.buttons["native.accounts.add"]
        revealNativeOverview(create, in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        create.tap()
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        let currency = app.buttons["USD"].firstMatch
        XCTAssertTrue(currency.waitForExistence(timeout: shellTimeout))
        currency.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Transfer destination")
        let opening = app.textFields["native.setup.opening"]
        opening.tap(); opening.typeText("100")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    private func revealRussianTransferField(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        let field = app.textFields[identifier]
        let list = app.collectionViews.firstMatch
        for _ in 0..<8 {
            let window = app.windows.firstMatch.frame
            let top = app.navigationBars.firstMatch.frame.maxY
            let bottom = app.buttons["native.entry.save"].frame.minY
            let viewport = CGRect(x: window.minX, y: top, width: window.width, height: bottom - top)
            if field.exists, field.isHittable, !field.frame.isEmpty, viewport.contains(field.frame) { return field }
            if field.exists, field.frame.minY < top { list.swipeDown() } else { list.swipeUp() }
        }
        XCTFail("The complete transfer field must be reachable within eight native scroll movements: \(identifier)")
        return field
    }

    private func assertRussianTransferBalances(in app: XCUIApplication) throws {
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        revealNativeOverview(rows.firstMatch, in: app)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 2)
        let labels = rows.allElementsBoundByIndex.map(\.label)
        let locale = Locale(identifier: "ru_RU")
        for (name, currency, raw) in [("Entry source", "EUR", "397.50"), ("Transfer destination", "USD", "225.30")] {
            let amount = try XCTUnwrap(Decimal(string: raw, locale: Locale(identifier: "en_US_POSIX")))
            let expected = amount.formatted(.currency(code: currency).locale(locale).precision(.fractionLength(2)))
            XCTAssertTrue(labels.contains { $0.contains(name) && $0.contains(expected) })
        }
        capture(app, name: "Russian transfer exact EUR397.50 and USD225.30 account balances after relaunch")
    }
}

extension NativeEntryTests {
    func testRussianLargestEntryNativeBarBeforeFocusAndAfterDone() async {
        let app = launchShell(
            ShellLaunch.russian + ShellLaunch.largestText + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        manual.tap()
        chooseAccount(app)
        let amount = revealRussianTransferField("native.entry.amount", in: app)
        func retainBarState(_ phase: String) {
            let geometry = XCTAttachment(
                string: "phase: \(phase); window: \(app.windows.firstMatch.frame); "
                    + "Cancel count: \(app.buttons.matching(identifier: "native.entry.cancel").count); "
                    + "raw Amount: \(String(describing: amount.value)); "
                    + "navigation: \(app.navigationBars.allElementsBoundByIndex.map(\.frame)); "
                    + "toolbars: \(app.toolbars.allElementsBoundByIndex.map(\.frame))\n" + app.debugDescription)
            geometry.name = "Native Entry bar \(phase) AX"; geometry.lifetime = .keepAlways; add(geometry)
            let pixels = XCTAttachment(screenshot: app.screenshot())
            pixels.name = "Native Entry bar \(phase) pixels"; pixels.lifetime = .keepAlways; add(pixels)
        }
        retainBarState("before focus after reveal")
        amount.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        amount.typeText("12,")
        XCTAssertEqual(amount.value as? String, "12,")
        retainBarState("focused raw comma")
        let doneMatches = app.buttons.matching(identifier: "native.entry.inputDone")
        XCTAssertEqual(doneMatches.count, 1)
        let done = doneMatches.firstMatch
        let ready = await waitForNativeAction(done, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "12,")
        retainBarState("after one Done")
        XCTAssertTrue(app.buttons["native.entry.cancel"].waitForExistence(timeout: shellTimeout))
    }

    func testRussianLargestFocusedEntryActionsAcrossRotation() async throws {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let app = launchShell(
            ShellLaunch.russian + ShellLaunch.largestText + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        manual.tap()
        chooseAccount(app)
        let amount = revealRussianTransferField("native.entry.amount", in: app)
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        for landscape in [false, true] {
            _ = revealRussianTransferField("native.entry.amount", in: app)
            let amountReady = await waitForNativeAction(amount, in: app)
            _ = try XCTUnwrap(amountReady ? amount : nil, "The native Amount field must be actionable.")
            amount.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
            if !landscape { amount.typeText("12,") }
            XCTAssertEqual(amount.value as? String, "12,")
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
            XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape))
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(amount.value as? String, "12,", "Rotation must retain the focused raw input.")
            let done = try await assertRussianLargestEntryActions(in: app, landscape: landscape)
            done.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
            XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
            XCTAssertTrue(app.shellElement("native.entry.form").exists)
            XCTAssertEqual(amount.value as? String, "12,")
            XCTAssertFalse(app.shellElement("native.entry.saved").exists)
            XCTAssertEqual(app.buttons.matching(identifier: "native.entry.save").count, 1)
            XCTAssertFalse(app.buttons["native.entry.save"].isEnabled)
            capture(app, name: "Russian largest Entry raw comma after Done · \(landscape ? "landscape" : "portrait")")
        }
    }

    private func assertRussianLargestEntryActions(
        in app: XCUIApplication, landscape: Bool
    ) async throws -> XCUIElement {
        let doneMatches = app.buttons.matching(identifier: "native.entry.inputDone")
        let saveMatches = app.buttons.matching(identifier: "native.entry.save")
        let appeared = doneMatches.firstMatch.waitForExistence(timeout: shellTimeout)
        var ready = false
        if appeared, doneMatches.count == 1 { ready = await waitForNativeAction(doneMatches.firstMatch, in: app) }
        let nativeWindow = app.windows.firstMatch
        let capture = nativeWindow.screenshot()
        let window = nativeWindow.frame
        let keyboard = app.keyboards.firstMatch.frame
        let bars = app.navigationBars.containing(.button, identifier: "native.entry.cancel")
        let navigationFrames = bars.allElementsBoundByIndex.map(\.frame)
        let commandFrames = bars.allElementsBoundByIndex.flatMap { $0.buttons.allElementsBoundByIndex.map(\.frame) }
        let doneFrames = doneMatches.allElementsBoundByIndex.map(\.frame)
        let saveFrames = saveMatches.allElementsBoundByIndex.map(\.frame)
        let predictions = app.otherElements.matching(
            NSPredicate(
                format: "identifier == %@ OR label == %@ OR label == %@",
                "SystemInputAssistantView", "Typing Predictions", "Варианты ввода"))
        let rawPredictions = predictions.allElementsBoundByIndex.map(\.frame)
        let amountMatches = app.textFields.matching(identifier: "native.entry.amount")
        let amountFrames = amountMatches.allElementsBoundByIndex.map(\.frame)
        let amountCells = app.cells.containing(.textField, identifier: "native.entry.amount")
        let captions = amountCells.firstMatch.staticTexts.matching(NSPredicate(format: "label == %@", "Сумма"))
        let captionFrames = captions.allElementsBoundByIndex.map(\.frame)
        let amountValues = amountMatches.allElementsBoundByIndex.map { $0.value as? String }
        let amountReady =
            amountMatches.count == 1 && amountMatches.firstMatch.isEnabled && amountMatches.firstMatch.isHittable
        let scale = capture.image.scale
        let geometry = XCTAttachment(
            string: "pose: \(landscape ? "landscape" : "portrait"); window: \(window); keyboard: \(keyboard); "
                + "predictions: \(rawPredictions); Done frames: \(doneFrames); Save frames: \(saveFrames); "
                + "navigation: \(navigationFrames); native commands: \(commandFrames); "
                + "Amount frames: \(amountFrames); raw Amount: \(amountValues); "
                + "Amount cell count: \(amountCells.count); caption frames: \(captionFrames); "
                + "Amount enabled/hittable: \(amountReady); Done ready: \(ready); scale: \(scale)\n"
                + app.debugDescription)
        geometry.name = "Russian largest Entry focused actions full AX · \(landscape ? "landscape" : "portrait")"
        geometry.lifetime = .keepAlways
        add(geometry)
        let pixels = XCTAttachment(screenshot: capture)
        pixels.name = "Russian largest Entry focused actions original window · \(landscape ? "landscape" : "portrait")"
        pixels.lifetime = .keepAlways
        add(pixels)
        XCTAssertEqual(doneMatches.count, 1)
        XCTAssertEqual(saveMatches.count, 1)
        let done = try XCTUnwrap(doneMatches.count == 1 ? doneMatches.firstMatch : nil)
        let save = try XCTUnwrap(saveMatches.count == 1 ? saveMatches.firstMatch : nil)
        XCTAssertEqual(bars.count, 1)
        let navigation = try XCTUnwrap(bars.count == 1 ? bars.firstMatch : nil).frame
        XCTAssertEqual(amountMatches.count, 1)
        let amount = try XCTUnwrap(amountMatches.count == 1 ? amountMatches.firstMatch : nil)
        XCTAssertEqual(amount.value as? String, "12,")
        XCTAssertEqual(window.width > window.height, landscape)
        XCTAssertEqual(done.label, "Готово")
        XCTAssertEqual(save.label, "Сохранить")
        XCTAssertFalse(save.isEnabled, "Incomplete raw input must not become saveable.")
        _ = try XCTUnwrap(scale.isFinite && scale > 0 ? done : nil, "The actual capture scale must be valid.")
        let (doneFrame, saveFrame, amountFrame) = (done.frame, save.frame, amount.frame)
        let frames = [window, keyboard, navigation, doneFrame, saveFrame, amountFrame] + rawPredictions + captionFrames
        let finite = frames.allSatisfy { [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite) }
        _ = try XCTUnwrap(finite ? done : nil, "Native geometry must be finite.")
        XCTAssertFalse(keyboard.isEmpty)
        let visiblePredictions = rawPredictions.filter { !$0.isEmpty && $0.intersects(window) }
            .map { $0.intersection(window) }
        let keyboardTop = visiblePredictions.reduce(keyboard.minY) { min($0, $1.minY) }
        let top = max(window.minY, navigation.maxY)
        let viewport = CGRect(x: window.minX, y: top, width: window.width, height: max(0, keyboardTop - top))
        let windowPixels = ShellTextReading.pixelFrame(window, scale: scale)
        let viewportPixels = ShellTextReading.pixelFrame(viewport, scale: scale)
        let navigationPixels = ShellTextReading.pixelFrame(navigation, scale: scale)
        let amountFits = entryAmountFitsViewport(
            amountFrame, ready: amountReady, window: windowPixels, viewport: viewportPixels,
            actions: [doneFrame, saveFrame], scale: scale, captions: captionFrames, cellCount: amountCells.count)
        var actionsFit = true
        for frame in [doneFrame, saveFrame] {
            XCTAssertGreaterThanOrEqual(frame.width, 44)
            XCTAssertGreaterThanOrEqual(frame.height, 44)
            let target = ShellTextReading.pixelFrame(frame, scale: scale)
            XCTAssertTrue(windowPixels.contains(target))
            let placementFits = navigationPixels.contains(target) || viewportPixels.contains(target)
            XCTAssertTrue(placementFits, "The complete action must be inside the native bar or the clear viewport.")
            actionsFit =
                actionsFit && frame.width >= 44 && frame.height >= 44
                && windowPixels.contains(target) && placementFits
        }
        let donePixels = ShellTextReading.pixelFrame(doneFrame, scale: scale)
        let savePixels = ShellTextReading.pixelFrame(saveFrame, scale: scale)
        let commandsClear = entryNavigationCommandsAreClear(
            in: bars.firstMatch, of: [doneFrame, saveFrame], scale: scale)
        let separate = !donePixels.intersects(savePixels)
        XCTAssertTrue(separate, "Done and Save must not overlap.")
        XCTAssertTrue(ready)
        XCTAssertTrue(done.isEnabled)
        XCTAssertTrue(done.isHittable)
        let valid =
            actionsFit && amountFits && separate && commandsClear && ready && !keyboard.isEmpty
            && done.isEnabled && done.isHittable
            && done.label == "Готово" && save.label == "Сохранить" && !save.isEnabled
        return try XCTUnwrap(valid ? done : nil, "Failed geometry or readiness must stop before the one ordinary tap.")
    }

    private func entryAmountFitsViewport(
        _ frame: CGRect, ready: Bool, window: CGRect, viewport: CGRect, actions: [CGRect], scale: CGFloat,
        captions: [CGRect], cellCount: Int
    ) -> Bool {
        XCTAssertEqual(cellCount, 1)
        let captionFits = entryCaptionFitsViewport(
            captions, window: window, viewport: viewport, occupied: [frame] + actions, scale: scale)
        let target = ShellTextReading.pixelFrame(frame, scale: scale)
        let clear = actions.allSatisfy { !target.intersects(ShellTextReading.pixelFrame($0, scale: scale)) }
        XCTAssertGreaterThanOrEqual(frame.width, 44)
        XCTAssertGreaterThanOrEqual(frame.height, 44)
        XCTAssertTrue(ready)
        XCTAssertTrue(
            window.contains(target) && viewport.contains(target),
            "The complete active Amount must remain in the clear viewport.")
        XCTAssertTrue(clear, "The complete active Amount must not be hidden by either action.")
        return cellCount == 1 && captionFits && ready && frame.width >= 44 && frame.height >= 44
            && window.contains(target) && viewport.contains(target) && clear
    }

    private func entryCaptionFitsViewport(
        _ frames: [CGRect], window: CGRect, viewport: CGRect, occupied: [CGRect], scale: CGFloat
    ) -> Bool {
        XCTAssertEqual(frames.count, 1, "The active Amount cell must contain one separate native Сумма caption.")
        guard frames.count == 1, let frame = frames.first else { return false }
        let target = ShellTextReading.pixelFrame(frame, scale: scale)
        let clear = occupied.allSatisfy { !target.intersects(ShellTextReading.pixelFrame($0, scale: scale)) }
        let contained = !frame.isEmpty && window.contains(target) && viewport.contains(target)
        XCTAssertTrue(contained, "The complete active Amount caption must remain in the clear viewport.")
        XCTAssertTrue(clear, "The Amount caption must not overlap its value or either action.")
        return contained && clear
    }

    private func entryNavigationCommandsAreClear(
        in bar: XCUIElement, of actionFrames: [CGRect], scale: CGFloat
    ) -> Bool {
        let queries = [
            bar.buttons.matching(identifier: "native.entry.cancel"),
            bar.buttons.matching(NSPredicate(format: "label == %@", "Выбрать способ")),
        ]
        let barPixels = ShellTextReading.pixelFrame(bar.frame, scale: scale)
        var valid = true
        for query in queries {
            XCTAssertEqual(query.count, 1)
            guard query.count == 1 else { return false }
            let command = query.firstMatch
            let frame = command.frame
            let finite = [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite)
            XCTAssertTrue(finite, "Existing native command geometry must be finite.")
            guard finite else { return false }
            let target = ShellTextReading.pixelFrame(frame, scale: scale)
            let clear = actionFrames.allSatisfy { !target.intersects(ShellTextReading.pixelFrame($0, scale: scale)) }
            let ready = command.isEnabled && command.isHittable && finite && !frame.isEmpty
            XCTAssertTrue(ready, "Existing native Cancel and Choose method must remain actionable.")
            XCTAssertTrue(barPixels.contains(target), "Existing native commands must remain wholly inside their bar.")
            XCTAssertTrue(clear, "Done and Save must not overlap existing native commands.")
            valid = valid && ready && barPixels.contains(target) && clear
        }
        return valid
    }

}
