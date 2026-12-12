import XCTest

@MainActor
final class NativeEntryCategoryTests: XCTestCase {
    func testSwitchingToIncomeRequiresResolvingTheExpenseCategory() async {
        let book = NativeTestBook(currency: "EUR").account("Cash").category("Food").expense("30.80", category: "Food")
        let app = launchPreparedShell(book, ShellLaunch.english)
        app.shellElement("shell.toolbar.add").tap()
        let recent = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.recent."))
            .firstMatch
        showCoreControl(recent, in: app)
        recent.tap()
        let kind = app.shellElement("native.entry.kind")
        let save = app.buttons["native.entry.save"]
        let clear = app.buttons["native.entry.category.clear"]
        XCTAssertTrue(kind.waitForExistence(timeout: shellTimeout))
        kind.tap(); app.buttons["Income"].tap()
        XCTAssertTrue(clear.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(save.isEnabled)
        let conflict = app.shellElement("native.entry.category.conflict")
        XCTAssertEqual(conflict.label, "“Food” isn’t available for income.")
        XCTAssertTrue(app.shellElement("native.entry.category").isHittable)
        let template = app.shellElement("native.entry.saveTemplate")
        XCTAssertTrue(app.shellElement("native.entry.payee").label.contains("Payer"))
        showCoreControl(template, in: app)
        XCTAssertTrue(template.exists)
        XCTAssertFalse(template.isEnabled)
        showCoreControl(kind, in: app, searchUpward: true)
        kind.tap(); app.buttons["Expense"].tap()
        XCTAssertTrue(clear.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.entry.categoryChip.Food"].isSelected)
        XCTAssertTrue(save.isEnabled)
        showCoreControl(template, in: app)
        XCTAssertTrue(template.isEnabled)
        showCoreControl(kind, in: app, searchUpward: true)
        kind.tap(); app.buttons["Income"].tap()
        clear.tap()
        XCTAssertTrue(save.isEnabled)
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Cash"))
        XCTAssertEqual(app.textFields["native.entry.amount"].value as? String, "30.80")
        save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["Income"].exists)
    }

    func testQuickEntryCanReplaceAnIncompatibleCategoryInPlace() async {
        let book = NativeTestBook(currency: "EUR").account("Cash").category("Food")
        let app = launchPreparedShell(book, ShellLaunch.english)
        app.shellElement("shell.toolbar.add").tap()
        app.buttons["native.entry.amountFirst"].tap()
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
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Food"].exists)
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
        XCTAssertFalse(app.buttons["Choose method"].exists)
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
        app.terminate(); app.launchArguments = args; app.launch()
        app.shellElement("shell.toolbar.add").tap()
        let retainedDraft = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
            .firstMatch
        showCoreControl(retainedDraft, in: app); retainedDraft.tap()
        XCTAssertTrue(picker.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue((picker.label + " " + (picker.value as? String ?? "")).contains("Groceries"))
        XCTAssertEqual(app.textFields["native.entry.amount"].value as? String, "30")
        let entryReady = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(entryReady); guard entryReady else { return }
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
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
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.entry.another"].exists)
        app.buttons["native.entry.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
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
        app.buttons["native.entry.amountFirst"].tap()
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
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Mira"].exists)
        XCTAssertTrue(app.staticTexts["Wages"].exists)
    }

    func testLargeAmountShowsAllFractionDigitsBeforeSave() async throws {
        let options = [
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL",
        ]
        let app = launchPreparedShell(NativeTestBook(currency: "EUR").account("Cash"), options)
        app.shellElement("shell.toolbar.add").tap()
        app.buttons["native.entry.amountFirst"].tap()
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
