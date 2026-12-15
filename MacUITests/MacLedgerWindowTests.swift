import XCTest

@MainActor
final class MacLedgerWindowTests: XCTestCase {
    private static let note = "2026 1127"

    func testAgentRefreshResumesOnceWhenTheCurrentBookOperationEnds() {
        var refresh = MacLedgerRefresh()
        XCTAssertTrue(refresh.request(whileBusy: false))
        XCTAssertFalse(refresh.request(whileBusy: true))
        XCTAssertFalse(refresh.request(whileBusy: true))
        XCTAssertFalse(refresh.take(whileBusy: true))
        XCTAssertTrue(refresh.take(whileBusy: false))
        XCTAssertFalse(refresh.take(whileBusy: false))
    }

    func testExpenseAcrossWindowsAndRelaunch() {
        let app = launchBook()
        let overview = app.windows[app.windows.firstMatch.identifier]
        createAccount(in: overview)
        let balance = overview.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 6))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))

        app.activate()
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["New Veyrandi Window"].click()
        let otherWindows = app.windows.matching(NSPredicate(format: "identifier != %@", overview.identifier))
        XCTAssertTrue(otherWindows.firstMatch.waitForExistence(timeout: 5))
        let journal = app.windows[otherWindows.firstMatch.identifier]
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Add"].click()
        enterExpense(in: journal, app: app)
        XCTAssertTrue(journal.staticTexts[Self.note].waitForExistence(timeout: 6))
        XCTAssertTrue(balance.valueDescription.contains("87.66"))

        journal.buttons["Hide book"].click()
        XCTAssertTrue(journal.buttons["Show book"].waitForExistence(timeout: 5))
        XCTAssertFalse(balance.exists)
        XCTAssertFalse(journal.staticTexts[Self.note].exists)
        journal.buttons["Show book"].click()
        XCTAssertTrue(balance.waitForExistence(timeout: 5))
        let attachment = XCTAttachment(screenshot: journal.screenshot())
        attachment.name = "Mac expense journal"
        attachment.lifetime = .keepAlways
        add(attachment)

        app.terminate()
        app.launch()
        app.activate()
        let window = app.windows.firstMatch
        let reopened = window.staticTexts["accountBalance"]
        XCTAssertTrue(reopened.waitForExistence(timeout: 8))
        XCTAssertTrue(reopened.valueDescription.contains("87.66"))
        window.staticTexts["Transactions"].click()
        XCTAssertTrue(window.staticTexts[Self.note].waitForExistence(timeout: 5))
    }

    func testUnfinishedRecordSurvivesClosingTheWindowAndRelaunch() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 6))
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Add"].click()
        let amount = window.textFields["amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        amount.click()
        amount.typeText("42")
        let note = window.textFields["expenseNote"]
        note.click()
        note.typeText("Unfinished")
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Close"].click()
        XCTAssertTrue(window.waitForNonExistence(timeout: 5))
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["New Veyrandi Window"].click()
        let reopened = app.windows.firstMatch
        XCTAssertTrue(reopened.buttons["Resume record"].waitForExistence(timeout: 6))
        reopened.buttons["Resume record"].click()
        XCTAssertTrue(reopened.textFields["expenseNote"].waitForExistence(timeout: 5))
        XCTAssertEqual(reopened.textFields["expenseNote"].value as? String, "Unfinished")
        app.terminate()
        app.launch()
        app.activate()
        let restored = app.windows.firstMatch
        XCTAssertTrue(restored.buttons["Resume record"].waitForExistence(timeout: 8))
        restored.buttons["Resume record"].click()
        XCTAssertTrue(restored.textFields["amount"].waitForExistence(timeout: 5))
        XCTAssertEqual(restored.textFields["amount"].value as? String, "42")
        XCTAssertEqual(restored.textFields["expenseNote"].value as? String, "Unfinished")
        restored.buttons["saveEntry"].click()
        XCTAssertTrue(restored.staticTexts["Unfinished"].waitForExistence(timeout: 6))
        restored.staticTexts["Overview"].click()
        let balance = restored.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 5))
        XCTAssertTrue(balance.valueDescription.contains("58.00"))
    }

    func testIncomeEditTrashAndUndoUseOneAcceptedBook() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 6))
        window.buttons["Add"].click()
        let type = window.popUpButtons["recordKind"]
        XCTAssertTrue(type.waitForExistence(timeout: 5))
        type.click()
        type.menuItems["Income"].click()
        let amount = window.textFields["amount"]
        amount.click()
        amount.typeText("50")
        let note = window.textFields["expenseNote"]
        note.click()
        note.typeText("739")
        window.buttons["saveEntry"].click()
        let record = window.staticTexts["739"].firstMatch
        XCTAssertTrue(record.waitForExistence(timeout: 6))
        record.click()
        XCTAssertTrue(window.buttons["Edit"].waitForExistence(timeout: 5))
        window.buttons["Edit"].click()
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        amount.click()
        selectFieldContents(in: app)
        app.typeText("25")
        window.buttons["saveEntry"].click()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 6))
        record.click()
        app.menuBars.menuBarItems["Edit"].click()
        app.menuItems["Move to Trash"].click()
        let confirm = window.sheets.buttons["Move to Trash"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(record.waitForNonExistence(timeout: 6))
        app.menuBars.menuBarItems["Edit"].click()
        app.menuItems["Undo"].click()
        XCTAssertTrue(record.waitForExistence(timeout: 6))
        window.staticTexts["Overview"].click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 6))
        XCTAssertTrue(balance.valueDescription.contains("125.00"))
    }

    func testSyncPanelOnLocalBuild() {
        let app = launchBook()
        let window = app.windows.firstMatch
        checkLocalSyncPanel(in: window)
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 6))
    }

    private func launchBook() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["VEYRANDI_MAC_TEST_BOOK"] = UUID().uuidString
        app.launchArguments = [
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-ApplePersistenceIgnoreState", "YES",
        ]
        app.launch()
        app.activate()
        return app
    }

    private func checkLocalSyncPanel(in window: XCUIElement) {
        let sync = window.buttons["iCloud sync"]
        XCTAssertTrue(sync.waitForExistence(timeout: 12))
        sync.click()
        XCTAssertTrue(
            window.staticTexts["This build needs an iCloud provisioning profile to sync."].waitForExistence(
                timeout: 5))
        XCTAssertFalse(window.buttons["Turn on iCloud sync"].exists)
        let panel = XCTAttachment(screenshot: window.screenshot())
        panel.name = "Mac sync without a provisioning profile"
        panel.lifetime = .keepAlways
        add(panel)
        window.buttons["Done"].click()
    }

    private func createAccount(in window: XCUIElement) {
        let name = window.textFields["accountName"]
        XCTAssertTrue(name.waitForExistence(timeout: 12))
        name.click()
        name.typeText("101")
        let opening = window.textFields["amount"]
        opening.click()
        opening.typeText("100")
        window.buttons["saveEntry"].click()
    }

    private func selectFieldContents(in app: XCUIApplication) {
        app.menuBars.menuBarItems["Edit"].click()
        app.menuItems["Select All"].click()
    }

    private func enterExpense(in window: XCUIElement, app: XCUIApplication) {
        let input = window.textFields["amount"]
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        for invalid in ["0", "-1", "1.234"] {
            input.click()
            selectFieldContents(in: app)
            app.typeText(invalid)
            XCTAssertEqual(input.value as? String, invalid)
            XCTAssertFalse(window.buttons["saveEntry"].isEnabled)
        }
        selectFieldContents(in: app)
        app.typeText("12.34")
        XCTAssertEqual(input.value as? String, "12.34")
        let note = window.textFields["expenseNote"]
        note.click()
        note.typeText(Self.note)
        XCTAssertEqual(note.value as? String, Self.note)
        window.staticTexts["Transactions"].click()
        XCTAssertTrue(note.waitForNonExistence(timeout: 5))
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Resume record"].click()
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        XCTAssertEqual(input.value as? String, "12.34")
        XCTAssertEqual(note.value as? String, Self.note)
        XCUIApplication(bundleIdentifier: "com.apple.finder").activate()
        XCTAssertTrue(note.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["accountBalance"].exists)
        app.activate()
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        XCTAssertEqual(note.value as? String, Self.note)
        window.buttons["saveEntry"].click()
    }
}

extension XCUIElement {
    fileprivate var valueDescription: String { (value as? String) ?? label }
}
