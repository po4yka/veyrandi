import XCTest

@MainActor
final class ShellSearchTests: XCTestCase {
    func testSearchExistsOnTransactionsOnly() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            XCTAssertTrue(
                app.shellElement(root.acceptedContentIdentifier).waitForExistence(timeout: shellTimeout),
                "\(root) must show its accepted content."
            )
            let isTransactions = root == .transactions
            let search = app.shellElement("shell.toolbar.search")
            XCTAssertEqual(search.exists, isTransactions, "Search belongs to Transactions only.")
            if isTransactions {
                search.tap()
                XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: shellTimeout))
                XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
                cancelSearch(label: "close", in: app)
            } else {
                XCTAssertFalse(app.searchFields.firstMatch.exists, "Other roots must not expose a search field.")
            }
        }
    }

    func testSearchActivatesTheFieldClearsOnCloseAndClearsExplicitly() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        selectShellRoot(.transactions, in: app)
        let search = shellContextItem(.transactions, in: app)
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout), "The Search control must exist.")
        XCTAssertEqual(search.label, "Search")
        // An empty month names itself; "No matching records" is the text under Search or a filter.
        let empty = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "No records in ")).firstMatch
        XCTAssertTrue(empty.waitForExistence(timeout: shellTimeout), "The accepted space has no transaction records.")
        let message = app.staticTexts["No matching records"]
        search.tap()

        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout), "The search field must open.")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout), "The field must be active.")
        XCTAssertTrue(message.waitForExistence(timeout: shellTimeout), "The no-transactions message must show.")
        XCTAssertEqual(message.label, "No matching records")
        let period = app.buttons["native.transactions.month"]
        XCTAssertFalse(period.exists, "Active Search must hide the period row.")

        dismissKeyboardTip(in: app)
        field.typeText("abc")
        XCTAssertEqual(field.value as? String, "abc", "The field must hold the typed query.")
        XCTAssertTrue(message.exists, "The message must stay while a query is typed.")
        XCTAssertEqual(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction.")).count, 0,
            "No transaction result row may appear; native command rows remain.")

        cancelSearch(label: "close", in: app)
        let root = app.shellElement("native.transactions.results")
        XCTAssertTrue(root.waitForExistence(timeout: shellTimeout), "Cancel must return to the Transactions root.")
        XCTAssertTrue(empty.waitForExistence(timeout: shellTimeout), "The empty month returns after closing search.")
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout), "The period row returns after closing search.")

        app.shellElement("shell.toolbar.search").tap()
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.typeText("xyz")
        XCTAssertEqual(field.value as? String, "xyz", "A new search must start with an empty query.")
        field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(field.value as? String, "xyz", "Submitting Search must preserve the exact query.")
        let clear = app.buttons["Clear search and filters"].firstMatch
        let clearReady = await waitForNativeAction(clear, in: app)
        XCTAssertTrue(clearReady)
        clear.tap()
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText("abc")
        XCTAssertEqual(field.value as? String, "abc", "Explicit clearing must remove the prior query.")
        cancelSearch(label: "close", in: app)
        XCTAssertTrue(root.waitForExistence(timeout: shellTimeout))
    }

    func testRussianSearchMessageAndCancelLabel() async {
        let app = await launchAcceptedShell(ShellLaunch.russian)

        selectShellRoot(.transactions, in: app)
        let search = shellContextItem(.transactions, in: app)
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout), "The Search control must exist.")
        XCTAssertEqual(search.label, "Поиск")
        search.tap()

        let message = app.staticTexts["Подходящих операций нет"]
        XCTAssertTrue(message.waitForExistence(timeout: shellTimeout), "The message must show.")
        XCTAssertEqual(message.label, "Подходящих операций нет")

        cancelSearch(label: "Закрыть", in: app)
        let root = app.shellElement("native.transactions.results")
        XCTAssertTrue(root.waitForExistence(timeout: shellTimeout), "Cancel must return to the Transactions root.")
    }

    /// Taps the single native Close control. The system owns the compact cancellation control; regular iPad
    /// chrome uses the app cancellation action. Both labels are localized and can differ in case.
    private func cancelSearch(label: String, in app: XCUIApplication) {
        let buttons = app.navigationBars.buttons.matching(NSPredicate(format: "label ==[c] %@", label))
        let cancel = buttons.firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: shellTimeout), "The native Search Close control must exist.")
        XCTAssertEqual(cancel.label.caseInsensitiveCompare(label), .orderedSame)
        XCTAssertEqual(buttons.count, 1)
        if UIDevice.current.userInterfaceIdiom == .pad && !app.tabBars.firstMatch.exists {
            XCTAssertEqual(cancel.identifier, "shell.search.close")
        }
        XCTAssertTrue(cancel.isHittable)
        cancel.tap()
    }
}
