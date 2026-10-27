import XCTest

@MainActor
final class NativeTransactionsTests: XCTestCase {
    func testSavedExpenseIsSearchableAndCorrectableWithoutLosingQuery() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Transactions source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let setupSave = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(setupSave, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        setupSave.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        app.buttons["Transactions source · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let note = app.textFields["native.entry.note"]
        note.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        note.typeText("Synthetic cafe")
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        app.shellElement("native.entry.save").tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        guard app.shellElement("native.transactions.results").exists else { return }
        app.shellElement("shell.toolbar.search").tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap(); search.typeText("Synthetic cafe")
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse((row.value as? String ?? "").contains("Not selected"))
        row.tap()
        XCTAssertTrue(app.buttons["native.transaction.edit"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.transaction.edit"].tap()
        let corrected = app.textFields["native.entry.amount"]
        XCTAssertTrue(corrected.waitForExistence(timeout: shellTimeout))
        corrected.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        corrected.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout))
        guard selectAll.exists else { return }
        selectAll.tap()
        corrected.typeText("20.00")
        XCTAssertEqual(corrected.value as? String, "20.00")
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let correctionSave = app.buttons["native.entry.save"]
        let correctionReady = await waitForNativeAction(correctionSave, in: app)
        XCTAssertTrue(correctionReady); guard correctionReady else { return }
        correctionSave.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.staticTexts["€20.00"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "Synthetic cafe")
        XCTAssertTrue(row.label.contains("€20.00"))
        app.shellRootControl(.overview).tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
        app.shellRootControl(.transactions).tap()
        if !search.exists { app.shellElement("shell.toolbar.search").tap() }
        XCTAssertTrue(app.shellElement("native.transactions.hiddenSearch").waitForExistence(timeout: shellTimeout))
    }

    func testLargestRussianCompactCommandsAndExactHiddenRecord() async {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let app = launchShell(
            ShellLaunch.russian + ShellLaunch.largestText
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true))
        selectShellRoot(.transactions, in: app)
        verifyCompactCommands(in: app)

        app.shellElement("shell.toolbar.search").tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        field.typeText("30,80")
        field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let identifier = "native.transaction.76657972-616E-4469-8076-000000000084"
        let rows = app.buttons.matching(identifier: identifier)
        let row = rows.firstMatch
        guard positionNativeRootControl(row, root: .transactions, in: app, towardEndWhenAbsent: true) else { return }
        retainCompactRecord(row, name: "Original complete compact example record")
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(row.label, "Расход, 30,80\u{00A0}€, 24 сент. 2026\u{202F}г.")
        for text in ["Расход", "30,80\u{00A0}€", "24 сент. 2026\u{202F}г."] {
            let leaves = row.staticTexts.matching(NSPredicate(format: "label == %@", text))
            XCTAssertEqual(leaves.count, 1, "Retain every complete original record component.")
            XCTAssertTrue(row.frame.contains(leaves.firstMatch.frame))
        }
        XCTAssertEqual(field.value as? String, "30,80")
        XCTAssertFalse(app.shellElement("shell.space.menu").exists)
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)

        let close = app.navigationBars.buttons.matching(NSPredicate(format: "label == %@", "Закрыть"))
        XCTAssertEqual(close.count, 1)
        XCTAssertTrue(close.firstMatch.isHittable)
        close.firstMatch.tap()
        XCTAssertTrue(close.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let hide = openShellMoreMenu(root: .transactions, in: app)
        XCTAssertEqual(hide.label, "Скрыть суммы")
        chooseShellMenuItem(hide, root: .transactions)
        guard positionNativeRootControl(row, root: .transactions, in: app, towardEndWhenAbsent: true) else { return }
        retainCompactRecord(row, name: "Same compact example record after Hide amounts")
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(row.staticTexts.matching(NSPredicate(format: "label == %@", "Суммы скрыты")).count, 1)
        XCTAssertEqual(row.staticTexts.matching(NSPredicate(format: "label == %@", "Операция")).count, 1)
        XCTAssertEqual(
            row.staticTexts.matching(NSPredicate(format: "label == %@", "24 сент. 2026\u{202F}г.")).count, 1)
        XCTAssertFalse(row.label.contains("30,80"))
        XCTAssertFalse(row.label.contains("Расход"))
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)
    }

    private func verifyCompactCommands(in app: XCUIApplication) {
        let filters = app.buttons.matching(identifier: "native.transactions.filters")
        let trash = app.buttons.matching(identifier: "native.transactions.trash")
        for (buttons, title) in [(filters, "Фильтры"), (trash, "Корзина")] {
            guard
                positionNativeRootControl(
                    buttons.firstMatch, root: .transactions, in: app, towardEndWhenAbsent: true)
            else { return }
            XCTAssertEqual(buttons.count, 1)
            XCTAssertEqual(buttons.firstMatch.label, title)
            XCTAssertTrue(buttons.firstMatch.isEnabled)
            XCTAssertGreaterThanOrEqual(buttons.firstMatch.frame.width, 44)
            XCTAssertGreaterThanOrEqual(buttons.firstMatch.frame.height, 44)
        }
        guard positionNativeRootControl(filters.firstMatch, root: .transactions, in: app, towardEndWhenAbsent: true)
        else { return }
        filters.firstMatch.tap()
        let apply = app.buttons["native.transactions.applyFilters"]
        XCTAssertTrue(app.navigationBars["Фильтры"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(apply.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.navigationBars["Корзина"].exists, "Filters must not also activate Trash.")
        XCTAssertTrue(apply.isHittable)
        apply.tap()
        XCTAssertTrue(apply.waitForNonExistence(timeout: shellTimeout))
        guard positionNativeRootControl(trash.firstMatch, root: .transactions, in: app, towardEndWhenAbsent: true)
        else { return }
        XCTAssertEqual(trash.count, 1)
        trash.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Корзина"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Корзина пуста"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(apply.exists, "Trash must not also open the Filters sheet.")
        let back = app.navigationBars.buttons.matching(identifier: "BackButton")
        XCTAssertEqual(back.count, 1)
        XCTAssertTrue(back.firstMatch.isHittable)
        back.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Корзина"].waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.transactions.results").exists)
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)
    }

    private func retainCompactRecord(_ row: XCUIElement, name: String) {
        let actual = XCTAttachment(string: "frame: \(row.frame)\n" + row.debugDescription)
        actual.name = name + " actual AX"; actual.lifetime = .keepAlways; add(actual)
        let pixels = XCTAttachment(screenshot: row.screenshot())
        pixels.name = name + " actual pixels"; pixels.lifetime = .keepAlways; add(pixels)
    }

    func testSavedNoteRetainsEveryExactCompactRecordLeafAndPrivacy() async {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let synthetic = ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(ShellLaunch.english + synthetic)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        submitFallbackQuery("30.80", in: app)
        let identifier = "native.transaction.76657972-616E-4469-8076-000000000084"
        let rows = app.buttons.matching(identifier: identifier)
        let row = rows.firstMatch
        guard positionNativeRootControl(row, root: .transactions, in: app, towardEndWhenAbsent: true) else { return }
        XCTAssertEqual(rows.count, 1)
        row.tap()
        let edit = app.buttons["native.transaction.metadata"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        let editReady = await waitForNativeAction(edit, in: app)
        XCTAssertTrue(editReady); guard editReady else { return }
        edit.tap()
        let note = "Saved synthetic note"
        let input = app.textFields["native.recordMetadata.note"]
        XCTAssertTrue(input.waitForExistence(timeout: shellTimeout))
        input.tap(); input.typeText(note)
        XCTAssertEqual(input.value as? String, note)
        app.buttons["native.recordMetadata.inputDone"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let review = app.buttons["native.recordMetadata.review"]
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady); guard reviewReady else { return }
        review.tap()
        XCTAssertTrue(app.shellElement("native.recordMetadata.reviewed").waitForExistence(timeout: shellTimeout))
        let save = app.buttons["native.recordMetadata.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.recordMetadata.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.recordMetadata.done"].tap()
        XCTAssertTrue(app.shellElement("native.recordMetadata.saved").waitForNonExistence(timeout: shellTimeout))
        app.terminate()
        app.launchArguments = ShellLaunch.russian + ShellLaunch.largestText + synthetic
        app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true))
        submitFallbackQuery("30,80", in: app)
        guard
            retainEveryFallbackLeaf(
                [note, "Расход", "30,80\u{00A0}€", "24 сент. 2026\u{202F}г."], row: row,
                towardEndWhenAbsent: true, in: app)
        else { return }
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(row.label, note + ", Расход, 30,80\u{00A0}€, 24 сент. 2026\u{202F}г.")
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "30,80")
        XCTAssertFalse(app.shellElement("shell.space.menu").exists)
        let close = app.navigationBars.buttons.matching(NSPredicate(format: "label == %@", "Закрыть"))
        XCTAssertEqual(close.count, 1)
        XCTAssertTrue(close.firstMatch.isHittable)
        close.firstMatch.tap()
        XCTAssertTrue(close.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let hide = openShellMoreMenu(root: .transactions, in: app)
        XCTAssertEqual(hide.label, "Скрыть суммы")
        chooseShellMenuItem(hide, root: .transactions)
        guard
            retainEveryFallbackLeaf(
                ["Операция", "Суммы скрыты", "24 сент. 2026\u{202F}г."], row: row,
                towardEndWhenAbsent: false, in: app)
        else { return }
        XCTAssertEqual(rows.count, 1)
        for privateText in [note, "30,80", "Расход"] {
            XCTAssertFalse(row.label.contains(privateText))
            XCTAssertEqual(row.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", privateText)).count, 0)
        }
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)
    }

    private func submitFallbackQuery(_ query: String, in app: XCUIApplication) {
        selectShellRoot(.transactions, in: app)
        app.shellElement("shell.toolbar.search").tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        field.typeText(query); field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(field.value as? String, query)
    }

    private func retainEveryFallbackLeaf(
        _ texts: [String], row: XCUIElement, towardEndWhenAbsent: Bool, in app: XCUIApplication
    ) -> Bool {
        for text in texts {
            let matches = row.staticTexts.matching(NSPredicate(format: "label == %@", text))
            let leaf = matches.firstMatch
            guard
                positionNativeRootControl(leaf, root: .transactions, in: app, towardEndWhenAbsent: towardEndWhenAbsent)
            else {
                return false
            }
            XCTAssertEqual(matches.count, 1)
            XCTAssertEqual(leaf.label, text)
            retainCompactRecord(leaf, name: "Complete saved record leaf: " + text)
            let full = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            full.name = "Actual compact viewport for saved record leaf"; full.lifetime = .keepAlways; add(full)
        }
        return true
    }

}
