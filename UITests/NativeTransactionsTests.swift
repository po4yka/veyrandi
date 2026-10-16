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
        app.textFields["native.setup.opening"].typeText("500")
        let setupSave = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(setupSave, in: app)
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
}
