import XCTest

@MainActor
final class ShellSearchTests: XCTestCase {
    func testSearchExistsOnTransactionsOnly() {
        let app = launchShell(ShellLaunch.english)

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            XCTAssertTrue(
                app.shellText(root.emptyIdentifier).waitForExistence(timeout: shellTimeout),
                "\(root) must show its empty state."
            )
            let isTransactions = root == .transactions
            let search = app.shellElement("shell.toolbar.search")
            XCTAssertEqual(search.exists, isTransactions, "Search belongs to Transactions only.")
            XCTAssertEqual(app.searchFields.firstMatch.exists, isTransactions, "Only Transactions has a search field.")
        }
    }

    func testSearchActivatesTheFieldKeepsTheMessageAndCancels() {
        let app = launchShell(ShellLaunch.english)

        selectShellRoot(.transactions, in: app)
        let search = shellContextItem(.transactions, in: app)
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout), "The Search control must exist.")
        XCTAssertEqual(search.label, "Search")
        let message = app.shellText("shell.search.empty")
        XCTAssertFalse(message.exists, "The message must not show before the search starts.")
        search.tap()

        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout), "The search field must open.")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout), "The field must be active.")
        XCTAssertTrue(message.waitForExistence(timeout: shellTimeout), "The no-transactions message must show.")
        XCTAssertEqual(message.label, "No transactions to search yet")

        dismissKeyboardTip(in: app)
        field.typeText("abc")
        XCTAssertEqual(field.value as? String, "abc", "The field must hold the typed query.")
        XCTAssertTrue(message.exists, "The message must stay while a query is typed.")
        XCTAssertEqual(app.cells.count, 0, "No result row may appear.")

        cancelSearch(label: "close", in: app)
        let root = app.shellText(ShellRoot.transactions.emptyIdentifier)
        XCTAssertTrue(root.waitForExistence(timeout: shellTimeout), "Cancel must return to the Transactions root.")
        XCTAssertTrue(message.waitForNonExistence(timeout: shellTimeout), "The search message must go with the search.")

        app.shellElement("shell.toolbar.search").tap()
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.typeText("xyz")
        XCTAssertEqual(field.value as? String, "xyz", "A new search must start with an empty query.")
        cancelSearch(label: "close", in: app)
        XCTAssertTrue(root.waitForExistence(timeout: shellTimeout))
    }

    func testRussianSearchMessageAndCancelLabel() {
        let app = launchShell(ShellLaunch.russian)

        selectShellRoot(.transactions, in: app)
        let search = shellContextItem(.transactions, in: app)
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout), "The Search control must exist.")
        XCTAssertEqual(search.label, "Поиск")
        search.tap()

        let message = app.shellText("shell.search.empty")
        XCTAssertTrue(message.waitForExistence(timeout: shellTimeout), "The message must show.")
        XCTAssertEqual(message.label, "Пока нет операций для поиска")

        cancelSearch(label: "Закрыть", in: app)
        let root = app.shellText(ShellRoot.transactions.emptyIdentifier)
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
