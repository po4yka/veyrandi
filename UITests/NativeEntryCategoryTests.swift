import XCTest

@MainActor
final class NativeEntryCategoryTests: XCTestCase {
    func testSwitchingToIncomeRequiresResolvingTheExpenseCategory() async {
        let book = NativeTestBook(currency: "EUR").account("Cash").category("Food").expense("30.80", category: "Food")
        let app = launchPreparedShell(book, ShellLaunch.english)
        app.shellElement("shell.toolbar.add").tap(); app.openEntryMethods()
        let recent = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.recent."))
            .firstMatch
        showCoreControl(recent, in: app)
        recent.tap()
        let direction = app.shellElement("native.entry.direction")
        let save = app.buttons["native.entry.save"]
        let clear = app.buttons["native.entry.category.clear"]
        XCTAssertTrue(direction.waitForExistence(timeout: shellTimeout))
        direction.buttons["Income"].tap()
        XCTAssertTrue(clear.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(save.isEnabled)
        let conflict = app.shellElement("native.entry.category.conflict")
        XCTAssertEqual(conflict.label, "“Food” isn’t available for income.")
        XCTAssertTrue(app.shellElement("native.entry.category").isHittable)
        let reason = app.shellElement("native.entry.saveReason")
        XCTAssertTrue(
            reason.waitForNonExistence(timeout: shellTimeout), "The conflict is in view, so Save repeats no reason.")
        let template = app.shellElement("native.entry.saveTemplate")
        XCTAssertTrue(app.shellElement("native.entry.payee").label.contains("Payer"))
        showCoreControl(template, in: app)
        XCTAssertTrue(template.exists)
        XCTAssertFalse(template.isEnabled)
        let more = app.shellElement("native.entry.moreDetails")
        showCoreControl(more, in: app)
        if !app.shellElement("native.entry.tags").exists { more.tap() }
        let form = app.shellElement("native.entry.form")
        for _ in 0..<4 where !reason.exists { form.swipeUp() }
        XCTAssertTrue(reason.exists, "The conflict is out of view, so Save names the reason.")
        captureCore(app, "Entry form end with a category conflict")
        showCoreControl(direction, in: app, searchUpward: true)
        direction.buttons["Expense"].tap()
        XCTAssertTrue(clear.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.entry.categoryChip.Food"].isSelected)
        XCTAssertTrue(save.isEnabled)
        showCoreControl(template, in: app)
        XCTAssertTrue(template.isEnabled)
        showCoreControl(direction, in: app, searchUpward: true)
        direction.buttons["Income"].tap()
        clear.tap()
        XCTAssertTrue(save.isEnabled)
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Cash"))
        XCTAssertEqual(app.textFields["native.entry.amount"].value as? String, "30.80")
        save.tap()
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
    }

    func testQuickEntryCanReplaceAnIncompatibleCategoryInPlace() async {
        let book = NativeTestBook(currency: "EUR").account("Cash").category("Food")
        let app = launchPreparedShell(book, ShellLaunch.english)
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        app.buttons["native.entry.manual"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "—")
        amount.typeText("48.25")
        let account = app.shellElement("native.entry.account")
        account.tap(); app.buttons["Cash · EUR"].tap()
        let food = app.buttons["native.entry.categoryChip.Food"]
        XCTAssertTrue(food.isHittable)
        food.tap()
        let kind = app.segmentedControls["native.entry.direction"]
        XCTAssertTrue(kind.buttons["Expense"].isSelected)
        kind.buttons["Income"].tap()
        let conflict = app.shellElement("native.entry.category.conflict")
        XCTAssertTrue(conflict.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.entry.inputDone"].exists)
        let category = app.shellElement("native.entry.category")
        XCTAssertEqual(category.label, "Replace category")
        category.tap()
        await createCoreCatalogItem("Wages", button: "native.entry.category.new", in: app)
        XCTAssertTrue(conflict.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(category.label.contains("Wages"))
        kind.buttons["Expense"].tap()
        XCTAssertTrue(conflict.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(conflict.label, "“Wages” isn’t available for expenses.")
        let save = app.buttons["native.entry.save"]
        XCTAssertFalse(save.isEnabled)
        XCTAssertTrue(food.isHittable)
        food.tap()
        XCTAssertTrue(conflict.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(food.isSelected)
        XCTAssertEqual(amount.value as? String, "48.25")
        XCTAssertTrue(account.label.contains("Cash"))
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Food"].exists)
    }

    func testReturnFromCategoriesKeepsSaveAboveTheKeypad() async {
        for language in [ShellLaunch.english, ShellLaunch.russian] {
            let book = NativeTestBook(currency: "EUR").account("Cash").category("Food")
            let app = launchPreparedShell(book, language)
            app.shellElement("shell.toolbar.add").tap()
            app.openEntryMethods()
            app.buttons["native.entry.manual"].tap()
            let amount = app.textFields["native.entry.amount"]
            XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
            amount.typeText("12")
            app.shellElement("native.entry.account").tap()
            app.buttons["Cash · EUR"].tap()
            let keyboard = app.keyboards.firstMatch
            XCTAssertTrue(keyboard.waitForExistence(timeout: shellTimeout), "The test needs the software keypad.")
            let category = app.shellElement("native.entry.category")
            let form = app.shellElement("native.entry.form")
            form.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.4)).press(
                forDuration: 0.1, thenDragTo: form.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.28)))
            XCTAssertLessThan(category.frame.maxY, app.buttons["native.entry.save"].frame.minY)
            XCTAssertTrue(keyboard.exists)
            category.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()
            let food = app.buttons["Food"].firstMatch
            XCTAssertTrue(food.waitForExistence(timeout: shellTimeout))
            app.navigationBars.buttons.firstMatch.tap()
            XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(amount.value as? String, "12")
            _ = keyboard.waitForExistence(timeout: 3)
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = "Quick entry after the return from All categories"
            image.lifetime = .keepAlways
            add(image)
            let save = app.buttons["native.entry.save"]
            XCTAssertTrue(
                !keyboard.exists || save.frame.maxY <= keyboard.frame.minY,
                "Save \(save.frame) must not be under the keypad \(keyboard.exists ? keyboard.frame : .zero).")
            XCTAssertTrue(save.isEnabled)
            save.tap()
            XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
            app.terminate()
        }
    }

    func testCleanEditClosesAndChangedEditNeedsConfirmation() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Cash").income("120"), ShellLaunch.english)
        shellTabButton(.transactions, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        let edit = app.buttons["native.transaction.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.buttons["native.transaction.metadata"].label, "Payer and note")
        edit.tap()
        let cancel = app.buttons["native.entry.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["Edit income"].exists)
        XCTAssertFalse(app.buttons["native.entry.method"].exists)
        XCTAssertEqual(app.buttons["native.entry.save"].label, "Save changes")
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: shellTimeout))
        edit.tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("1")
        app.buttons["native.entry.inputDone"].tap()
        let restore = app.buttons["native.entry.undo.amount"]
        XCTAssertTrue(restore.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["native.entry.previous.amount"].label.contains("120.00"))
        restore.tap()
        XCTAssertTrue(restore.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "120.00")
        amount.tap(); amount.typeText("1")
        cancel.tap()
        let discard = app.buttons["Discard changes"]
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        discard.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(edit.exists)
    }

    func testExplicitCategorySurvivesDraftAndExpenseCorrection() async {
        let store = UUID().uuidString
        let args = ShellLaunch.english + ["-native-test-store", store]
        let book = NativeTestBook(currency: "EUR").account("Cash backing", opening: "500")
            .cashBudget("Food envelope", category: "Groceries")
        let app = launchPreparedShell(book, store: store, ShellLaunch.english)
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        let accountPicker = app.shellElement("native.entry.account")
        XCTAssertTrue(accountPicker.waitForExistence(timeout: shellTimeout)); accountPicker.tap()
        app.buttons["Cash backing · EUR"].tap()
        let picker = app.shellElement("native.entry.category")
        XCTAssertTrue(picker.waitForExistence(timeout: shellTimeout))
        guard picker.exists else { return }
        app.buttons["native.entry.categoryChip.Groceries"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap(); amount.typeText("30")
        app.shellElement("native.entry.cancel").tap(); app.buttons["Save draft and close"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        restartShell(app, args)
        app.shellElement("shell.toolbar.add").tap(); app.openEntryMethods()
        let retainedDraft = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
            .firstMatch
        showCoreControl(retainedDraft, in: app); retainedDraft.tap()
        XCTAssertTrue(picker.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue((picker.label + " " + (picker.value as? String ?? "")).contains("Groceries"))
        XCTAssertEqual(app.textFields["native.entry.amount"].value as? String, "30")
        let entryReady = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(entryReady); guard entryReady else { return }
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
        shellTabButton(.transactions, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        XCTAssertTrue(app.buttons["native.transaction.edit"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.transaction.edit"].tap()
        XCTAssertTrue(picker.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue((picker.label + " " + (picker.value as? String ?? "")).contains("Groceries"))
        let groceries = app.buttons["native.entry.categoryChip.Groceries"]
        groceries.tap()
        let undo = app.buttons["native.entry.undo.category"]
        XCTAssertTrue(undo.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["native.entry.previous.category"].label.contains("Groceries"))
        undo.tap()
        XCTAssertTrue(undo.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(groceries.isSelected)
        let corrected = app.textFields["native.entry.amount"]
        corrected.tap(); corrected.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); corrected.typeText("40")
        let correctionReady = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(correctionReady); guard correctionReady else { return }
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.entry.another"].exists)
        restartShell(app, args)
        shellTabButton(.overview, in: app).tap()
        let retainedAccount = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retainedAccount, in: app)
        XCTAssertTrue(retainedAccount.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retainedAccount.label.contains("460.00"))
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Retained explicit category expense corrected40 account460 EN"
        screen.lifetime = .keepAlways; add(screen)
    }
}

extension NativeEntryCategoryTests {
    func testQuickIncomeCanCreateAPayerAndCategoryWithoutLosingInput() async {
        let app = launchPreparedShell(NativeTestBook(currency: "EUR").account("Cash"), ShellLaunch.english)
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        app.buttons["native.entry.manual"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.typeText("125.50")
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.isHittable)
        account.tap(); app.buttons["Cash · EUR"].tap()
        app.segmentedControls["native.entry.direction"].buttons["Income"].tap()
        let party = app.shellElement("native.entry.payee")
        XCTAssertTrue(party.label.contains("Payer"))
        party.tap()
        XCTAssertFalse(app.searchFields.firstMatch.exists)
        await createCoreCatalogItem("Mira", button: "native.entry.payee.new", in: app)
        XCTAssertTrue(party.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(party.label.contains("Mira"))
        let category = app.shellElement("native.entry.category")
        showCoreControl(category, in: app); category.tap()
        XCTAssertFalse(app.searchFields.firstMatch.exists)
        await createCoreCatalogItem("Wages", button: "native.entry.category.new", in: app)
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(category.label.contains("Wages"))
        XCTAssertTrue(app.shellElement("native.entry.date").exists)
        XCTAssertEqual(amount.value as? String, "125.50")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.entry.save"].isHittable)
        XCTAssertTrue(app.buttons["native.entry.save"].isEnabled)
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.record.notice").label.contains("€125.50"))
    }

    func testLargeAmountShowsAllFractionDigitsBeforeSave() async throws {
        let options = [
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL",
        ]
        let app = launchPreparedShell(NativeTestBook(currency: "EUR").account("Cash"), options)
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        app.buttons["native.entry.manual"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.typeText("123456789.12")
        app.buttons["native.entry.inputDone"].tap()
        let account = app.shellElement("native.entry.account")
        showCoreControl(account, in: app)
        account.tap(); app.buttons["Cash · EUR"].tap()
        showCoreControl(amount, in: app, searchUpward: true, completeFrame: true)
        XCTAssertEqual(amount.value as? String, "123456789.12")
        XCTAssertEqual(app.buttons["native.entry.currency"].value as? String, "EUR")
        XCTAssertTrue(app.buttons["native.entry.save"].isEnabled)
        captureCore(app, "Large grouped amount before Save")
        let image = try XCTUnwrap(app.screenshot().image.cgImage)
        _ = try NativeExactValuePixels.exactValue("123,456,789.12", in: image)
    }
}

extension NativeEntryCategoryTests {
    func testSaveDraftAndChooseMethodRestoresAmountAndCategory() async {
        let app = launchPreparedShell(NativeTestBook.entrySource.category("Food"), ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.add", in: app)
        app.openEntryMethods()
        app.buttons["native.entry.manual"].tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); app.buttons["Entry source · EUR"].tap()
        let category = app.buttons["native.entry.categoryChip.Food"]
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        category.tap()
        let amount = app.textFields["native.entry.amount"]
        amount.tap(); amount.typeText("38.25")
        app.buttons["native.entry.inputDone"].tap()
        app.buttons["native.entry.method"].tap()
        let pause = app.buttons["Save draft and choose method"]
        XCTAssertTrue(pause.waitForExistence(timeout: shellTimeout))
        pause.tap()
        XCTAssertTrue(app.shellElement("native.entry.chooser").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.entry.manual"].isHittable)
        let drafts = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
        showCoreControl(drafts.firstMatch, in: app)
        XCTAssertEqual(drafts.count, 1)
        drafts.firstMatch.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "38.25")
        XCTAssertTrue(category.isSelected)
        XCTAssertTrue(account.label.contains("Entry source"))
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
    }

    func testAReceivedAmountThatGivesNoRateShowsTheReason() {
        let cases = [
            (
                ShellLaunch.english, "Transfer", "0.0", "Enter an amount greater than zero.",
                "No rate fits these two amounts. Check them."
            ),
            (
                ShellLaunch.russian, "Перевод", "0,0", "Введите сумму больше нуля.",
                "Не удаётся рассчитать курс по этим двум суммам. Проверьте их."
            ),
        ]
        for (language, transfer, nothing, zero, noRate) in cases {
            let app = launchPreparedShell(.entrySource.account("Dollars", currency: "USD"), language)
            openShellSheet(from: "shell.toolbar.add", in: app)
            app.openEntryMethods()
            app.buttons["native.entry.manual"].tap()
            app.shellElement("native.entry.kind").tap(); app.buttons[transfer].tap()
            app.shellElement("native.entry.account").tap(); app.buttons["Entry source · EUR"].tap()
            app.shellElement("native.entry.destination").tap(); app.buttons["Dollars · USD"].tap()
            let amount = app.textFields["native.entry.amount"]
            amount.tap(); amount.typeText("3" + String(repeating: "0", count: 29))
            app.buttons["native.entry.inputDone"].tap()
            let received = app.textFields["native.entry.received"]
            let reason = app.staticTexts["native.entry.received.error"]
            XCTAssertFalse(reason.exists)
            showCoreControl(received, in: app)
            received.tap(); received.typeText(nothing)
            XCTAssertTrue(waitForShell(reason, property: "label", equals: zero), reason.label)
            received.typeText("1")
            app.buttons["native.entry.inputDone"].tap()
            XCTAssertTrue(waitForShell(reason, property: "label", equals: noRate), reason.label)
            XCTAssertFalse(app.buttons["native.entry.save"].isEnabled)
            captureCore(app, "Transfer amounts that give no rate")
            app.terminate()
        }
    }

    func testTransferFeeUndoPreservesOtherEdits() async {
        let book = NativeTestBook.entrySource.account("Savings")
        let app = launchPreparedShell(book, ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.add", in: app)
        app.openEntryMethods()
        app.buttons["native.entry.manual"].tap()
        app.shellElement("native.entry.kind").tap(); app.buttons["Transfer"].tap()
        app.shellElement("native.entry.account").tap(); app.buttons["Entry source · EUR"].tap()
        app.shellElement("native.entry.destination").tap(); app.buttons["Savings · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        amount.tap(); amount.typeText("100")
        app.buttons["native.entry.inputDone"].tap()
        let save = app.buttons["native.entry.save"]
        let saved = app.shellElement("native.record.notice")
        let fee = app.textFields["native.entry.fee"]
        let undo = app.buttons["native.entry.undo.fee"]
        let previous = app.staticTexts["native.entry.previous.fee"]
        save.tap()
        XCTAssertTrue(saved.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(saved.label.contains("€100.00"))
        let edit = editFirstTransaction(in: app)
        showCoreControl(fee, in: app)
        fee.tap(); fee.typeText("2")
        app.buttons["native.entry.inputDone"].tap()
        showCoreControl(undo, in: app)
        XCTAssertEqual(previous.label, "No previous fee")
        undo.tap()
        XCTAssertTrue(undo.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(fee.value as? String, "—")
        fee.tap(); fee.typeText("2")
        app.buttons["native.entry.inputDone"].tap()
        save.tap()
        XCTAssertTrue(saved.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        edit.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout))
        selectAll.tap(); amount.typeText("105")
        app.buttons["native.entry.inputDone"].tap()
        showCoreControl(fee, in: app)
        fee.tap(); fee.typeText("3")
        app.buttons["native.entry.inputDone"].tap()
        showCoreControl(undo, in: app)
        XCTAssertEqual(previous.label, "Was €2.00")
        undo.tap()
        XCTAssertTrue(undo.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(fee.value as? String, "2.00")
        XCTAssertEqual(amount.value as? String, "105")
        save.tap()
        XCTAssertTrue(saved.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        edit.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "105.00")
        showCoreControl(fee, in: app)
        XCTAssertEqual(fee.value as? String, "2.00")
    }
}

extension NativeEntryCategoryTests {
    func testUndoTagAndReportChangesKeepsTheNewAmount() async {
        let app = launchPreparedShell(NativeTestBook.entrySource.tag("Trip").expense("50"), ShellLaunch.english)
        let edit = editFirstTransaction(in: app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout))
        selectAll.tap(); amount.typeText("51")
        app.buttons["native.entry.inputDone"].tap()
        let group = app.shellElement("native.entry.moreDetails")
        let tags = app.shellElement("native.entry.tags")
        showCoreControl(group, in: app)
        group.tap()
        showCoreControl(tags, in: app)
        tags.tap()
        let tag = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.tag."))
            .firstMatch
        let exclude = app.switches.matching(identifier: "Exclude from reports").firstMatch
        showCoreControl(tag, in: app)
        setShellSwitch(tag, to: "1")
        showCoreControl(exclude, in: app)
        setShellSwitch(exclude, to: "1")
        let undoTag = app.buttons["native.entry.undo.tags"]
        let undoReports = app.buttons["native.entry.undo.reports"]
        showCoreControl(undoTag, in: app)
        undoTag.tap()
        XCTAssertTrue(undoTag.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(tag.value as? String, "0")
        XCTAssertEqual(exclude.value as? String, "1")
        showCoreControl(undoReports, in: app)
        undoReports.tap()
        XCTAssertTrue(undoReports.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(exclude.value as? String, "0")
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        edit.tap()
        showCoreControl(group, in: app)
        group.tap()
        showCoreControl(tags, in: app)
        tags.tap()
        showCoreControl(tag, in: app)
        XCTAssertEqual(tag.value as? String, "0")
        XCTAssertEqual(exclude.value as? String, "0")
    }

    func testUndoPayeeDateAndLocationKeepsTheEditedNote() async {
        let app = launchPreparedShell(NativeTestBook.entrySource.expense("50"), ShellLaunch.english)
        let edit = editFirstTransaction(in: app)
        let payee = app.shellElement("native.entry.payee")
        showCoreControl(payee, in: app)
        payee.tap()
        await createCoreCatalogItem("Corner shop", button: "native.entry.payee.new", in: app)
        XCTAssertTrue(payee.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(payee.label.contains("Corner shop"))
        undoChange("payee", in: app)
        XCTAssertTrue(payee.label.contains("Optional"))

        let date = app.datePickers["native.entry.date"]
        showCoreControl(date.buttons.firstMatch, in: app)
        let original = date.buttons.firstMatch.label
        let today = Date()
        let day = Calendar(identifier: .gregorian).component(.day, from: today) == 18 ? 19 : 18
        let month = today.formatted(.dateTime.locale(Locale(identifier: "en_US")).month(.wide))
        lifeChooseDay("\(month) \(day)", picker: 0, title: "Edit expense", in: app)
        undoChange("date", in: app)
        XCTAssertEqual(date.buttons.firstMatch.label, original)

        let details = app.shellElement("native.entry.moreDetails")
        showCoreControl(details, in: app)
        details.tap()
        let location = app.buttons["native.entry.location"]
        showCoreControl(location, in: app, completeFrame: true)
        location.tap()
        let name = app.textFields["native.record.location.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        name.typeText("Pier Bakery")
        app.buttons["native.record.location.done"].tap()
        XCTAssertTrue(location.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(location.label.contains("Pier Bakery"))
        undoChange("location", in: app)
        XCTAssertTrue(location.label.contains("Add location"))
        let note = app.textFields["native.entry.note"]
        showCoreControl(note, in: app, completeFrame: true)
        note.tap(); note.typeText("Checked receipt")
        app.buttons["native.entry.inputDone"].tap()
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        edit.tap()
        XCTAssertTrue(payee.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(payee.label.contains("Optional"))
        showCoreControl(date.buttons.firstMatch, in: app)
        XCTAssertEqual(date.buttons.firstMatch.label, original)
        showCoreControl(location, in: app)
        XCTAssertTrue(location.label.contains("Add location"))
        showCoreControl(note, in: app)
        XCTAssertEqual(note.value as? String, "Checked receipt")
    }

    func testEditUsesTheFormOfANewRecord() async {
        let app = launchPreparedShell(NativeTestBook.entrySource.expense("50"), ShellLaunch.english)
        _ = editFirstTransaction(in: app)
        let direction = app.shellElement("native.entry.direction")
        XCTAssertTrue(direction.waitForExistence(timeout: shellTimeout))
        let amount = app.textFields["native.entry.amount"]
        let payee = app.shellElement("native.entry.payee")
        XCTAssertTrue(amount.exists && payee.exists)
        XCTAssertLessThan(amount.frame.maxY, payee.frame.minY)
        XCTAssertTrue(app.shellElement("native.entry.moreDetails").exists)
        XCTAssertFalse(app.buttons["native.entry.method"].exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    private func editFirstTransaction(in app: XCUIApplication) -> XCUIElement {
        shellTabButton(.transactions, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        let edit = app.buttons["native.transaction.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        edit.tap()
        return edit
    }

    private func undoChange(_ field: String, in app: XCUIApplication) {
        let undo = app.buttons["native.entry.undo.\(field)"]
        showCoreControl(undo, in: app)
        undo.tap()
        XCTAssertTrue(undo.waitForNonExistence(timeout: shellTimeout))
    }
}
