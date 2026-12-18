import XCTest

@MainActor
final class NativeHiddenNamesTests: XCTestCase {
    func testHiddenNamesKeepWordsWithoutDigitsAndStayHiddenAfterRelaunch() async {
        let book = NativeTestBook(currency: "EUR").account("Rent 2024", opening: "500").category("Bills 12")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let arguments = app.launchArguments
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hide = app.switches["shell.settings.amounts"]
        XCTAssertTrue(hide.waitForExistence(timeout: shellTimeout)); setShellSwitch(hide, to: "1")
        openSettingsPage("catalog", in: app)
        XCTAssertTrue(app.shellElement("native.catalog.list").waitForExistence(timeout: shellTimeout))
        let category = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Bills ••"))
        XCTAssertTrue(category.firstMatch.waitForExistence(timeout: shellTimeout), "The category keeps its word.")
        assertNoDigits(of: ["Bills 12", "Rent 2024", "500"], in: app)
        closeShellSheet(in: app)

        app.terminate(); app.launchArguments = arguments; app.launch()
        let account = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Rent ••••")).firstMatch
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout), "Amounts stay hidden after a relaunch.")
        assertNoDigits(of: ["Rent 2024", "500"], in: app)
        let amounts = openShellMoreMenu(root: .overview, in: app)
        XCTAssertEqual(amounts.label, "Show amounts")
        app.terminate()

        let other = launchPreparedShell(book, ShellLaunch.english)
        let shown = openShellMoreMenu(root: .overview, in: other)
        XCTAssertEqual(shown.label, "Hide amounts", "Another test store starts with amounts shown.")
    }

    private func assertNoDigits(of values: [String], in app: XCUIApplication) {
        let labels = app.descendants(matching: .any).allElementsBoundByIndex.map { element in
            element.label + " " + (element.value as? String ?? "")
        }
        for value in values {
            XCTAssertFalse(labels.contains { $0.contains(value) }, "No visible or spoken text may hold \(value).")
        }
    }
}
