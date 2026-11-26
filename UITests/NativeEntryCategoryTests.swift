import XCTest

@MainActor
final class NativeEntryCategoryTests: XCTestCase {
    func testExplicitCategorySurvivesDraftAndExpenseCorrection() async {
        let store = UUID().uuidString
        let args = ShellLaunch.english + ["-native-test-store", store]
        let book = NativeTestBook(currency: "EUR").account("Cash backing", opening: "500")
        let app = launchPreparedShell(book, store: store, ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        let create = revealRootMoreItem("native.budget.cash.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return }
        create.tap()
        let name = app.textFields["native.budget.cash.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Food envelope")
        app.shellElement("native.budget.cash.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.budget.cash.category").tap(); app.buttons["native.budget.cash.category.new"].tap()
        let category = app.textFields["native.budget.cash.categoryName"]
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout)); category.tap(); category.typeText("Groceries")
        let save = app.buttons["native.budget.cash.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.done"].tap()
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
        let corrected = app.textFields["native.entry.amount"]
        corrected.tap(); corrected.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); corrected.typeText("40")
        let correctionReady = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(correctionReady); guard correctionReady else { return }
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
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
