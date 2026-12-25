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

    func testOverviewVisibilitySurvivesRelaunchAndIsReversible() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        toggleCashFlow(in: app)
        XCTAssertTrue(window.staticTexts["Cash flow"].firstMatch.waitForNonExistence(timeout: 8))
        app.terminate()
        app.launch()
        app.activate()
        XCTAssertTrue(balance.waitForExistence(timeout: 12))
        XCTAssertFalse(window.staticTexts["Cash flow"].firstMatch.exists)
        toggleCashFlow(in: app)
        XCTAssertTrue(window.staticTexts["Cash flow"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    private func toggleCashFlow(in app: XCUIApplication) {
        let customize = app.buttons["customizeOverview"]
        XCTAssertTrue(customize.waitForExistence(timeout: 6))
        customize.click()
        let toggle = app.checkBoxes["Cash flow"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 6))
        XCTAssertTrue(toggle.wait(for: \.isHittable, toEqual: true, timeout: 6))
        toggle.click()
        app.sheets.buttons["Save"].click()
        XCTAssertTrue(toggle.waitForNonExistence(timeout: 6))
    }

    func testClosingTextCaptureBeforeAnalysisKeepsTheBookUnchanged() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Add from receipt, document or text…"].click()
        let analyze = app.buttons["analyzeCapture"]
        XCTAssertTrue(analyze.waitForExistence(timeout: 8))
        XCTAssertFalse(analyze.isEnabled)
        let text = app.textViews["captureText"]
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        text.click()
        text.typeText("12")
        XCTAssertTrue(analyze.isEnabled)
        app.buttons["Done"].firstMatch.click()
        XCTAssertTrue(analyze.waitForNonExistence(timeout: 5))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func testDateScopeSurvivesAnInspectorAndPageChange() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Transactions"].firstMatch.click()
        let dates = window.checkBoxes["allDates"]
        XCTAssertTrue(dates.waitForExistence(timeout: 6))
        XCTAssertEqual(dates.value as? Int, 1)
        dates.click()
        XCTAssertTrue(window.staticTexts["No records this month"].waitForExistence(timeout: 6))
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Add"].click()
        XCTAssertTrue(window.textFields["amount"].waitForExistence(timeout: 6))
        XCTAssertEqual(dates.value as? Int, 0)
        window.staticTexts["Planning"].firstMatch.click()
        XCTAssertTrue(window.buttons["newPlan"].waitForExistence(timeout: 6))
        window.staticTexts["Transactions"].firstMatch.click()
        XCTAssertTrue(dates.waitForExistence(timeout: 6))
        XCTAssertEqual(dates.value as? Int, 0)
        dates.click()
        XCTAssertTrue(window.staticTexts["No transactions"].waitForExistence(timeout: 6))
        XCTAssertEqual(dates.value as? Int, 1)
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

        let difference = overview.staticTexts["flowDifference"]
        XCTAssertTrue(difference.waitForExistence(timeout: 5))
        XCTAssertTrue(difference.valueDescription.contains("12.34"))
        XCTAssertTrue(
            overview.staticTexts.containing(
                NSPredicate(format: "value CONTAINS %@", "You recorded no income and spent")
            ).firstMatch.waitForExistence(timeout: 5))

        journal.buttons["Hide book"].click()
        XCTAssertTrue(journal.buttons["Show book"].waitForExistence(timeout: 5))
        XCTAssertFalse(balance.exists)
        XCTAssertFalse(journal.staticTexts[Self.note].exists)
        journal.buttons["Show book"].click()
        XCTAssertTrue(balance.waitForExistence(timeout: 5))
        capture(journal, named: "Mac expense journal")

        app.terminate()
        app.launch()
        app.activate()
        let window = app.windows.firstMatch
        let reopened = window.staticTexts["accountBalance"]
        XCTAssertTrue(reopened.waitForExistence(timeout: 8))
        XCTAssertTrue(reopened.valueDescription.contains("87.66"))
        capture(window, named: "Mac Overview")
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
        note.typeText("7941603582")
        XCTAssertEqual(note.value as? String, "7941603582")
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Close"].click()
        XCTAssertTrue(window.waitForNonExistence(timeout: 5))
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["New Veyrandi Window"].click()
        let reopened = app.windows.firstMatch
        XCTAssertTrue(reopened.buttons["Resume record"].waitForExistence(timeout: 6))
        reopened.buttons["Resume record"].click()
        XCTAssertTrue(reopened.textFields["expenseNote"].waitForExistence(timeout: 5))
        XCTAssertEqual(reopened.textFields["expenseNote"].value as? String, "7941603582")
        app.terminate()
        app.launch()
        app.activate()
        let restored = app.windows.firstMatch
        XCTAssertTrue(restored.buttons["Resume record"].waitForExistence(timeout: 8))
        restored.buttons["Resume record"].click()
        XCTAssertTrue(restored.textFields["amount"].waitForExistence(timeout: 5))
        XCTAssertEqual(restored.textFields["amount"].value as? String, "42")
        XCTAssertEqual(restored.textFields["expenseNote"].value as? String, "7941603582")
        restored.buttons["saveEntry"].click()
        restored.staticTexts["Transactions"].firstMatch.click()
        XCTAssertTrue(restored.staticTexts["7941603582"].waitForExistence(timeout: 6))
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
        window.staticTexts["Transactions"].firstMatch.click()
        let record = window.staticTexts["739"].firstMatch
        XCTAssertTrue(record.waitForExistence(timeout: 6))
        record.click()
        let addFile = window.buttons["addAttachment"]
        XCTAssertTrue(addFile.waitForExistence(timeout: 5))
        window.buttons["Hide amounts"].click()
        XCTAssertTrue(addFile.waitForNonExistence(timeout: 5))
        window.buttons["Show amounts"].click()
        XCTAssertTrue(addFile.waitForExistence(timeout: 5))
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

    func testTransferPreservesNetWorthAcrossTwoAccounts() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Capital"].firstMatch.click()
        let add = window.buttons["addAccount"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        let name = window.textFields["accountName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("202")
        let amount = window.textFields["amount"]
        amount.click()
        amount.typeText("20")
        window.buttons["saveEntry"].click()
        XCTAssertTrue(name.waitForNonExistence(timeout: 6))
        XCTAssertTrue(window.staticTexts["202"].firstMatch.waitForExistence(timeout: 6))
        window.buttons["Add"].click()
        let type = window.popUpButtons["recordKind"]
        XCTAssertTrue(type.waitForExistence(timeout: 5))
        type.click()
        type.menuItems["Transfer"].click()
        choose("101 · EUR", in: window.popUpButtons["recordSource"])
        choose("202 · EUR", in: window.popUpButtons["recordDestination"])
        amount.click()
        amount.typeText("40")
        window.buttons["saveEntry"].click()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        let balances = window.staticTexts.matching(identifier: "accountBalance")
        XCTAssertTrue(balances.element(boundBy: 1).waitForExistence(timeout: 8))
        XCTAssertEqual(balances.count, 2)
        for index in 0..<2 { XCTAssertTrue(balances.element(boundBy: index).valueDescription.contains("60.00")) }
        window.staticTexts["Capital"].firstMatch.click()
        let net = window.staticTexts["netWorth"]
        XCTAssertTrue(net.waitForExistence(timeout: 6))
        XCTAssertTrue(net.valueDescription.contains("120.00"))
        let history = window.buttons["capitalHistory"]
        XCTAssertTrue(history.waitForExistence(timeout: 6))
        XCTAssertTrue(history.wait(for: \.isHittable, toEqual: true, timeout: 6))
        capture(window, named: "Mac Capital")
        history.click()
        let table = window.sheets.descendants(matching: .outline).firstMatch
        let ready = table.waitForExistence(timeout: 6)
        if !ready { self.add(XCTAttachment(string: window.debugDescription)) }
        capture(window, named: "Mac net worth history")
        XCTAssertTrue(ready)
        let current = table.staticTexts["snapshotNetWorth"].firstMatch
        XCTAssertTrue(current.waitForExistence(timeout: 6))
        XCTAssertTrue(current.valueDescription.contains("120.00"))
        app.sheets.buttons["Close"].firstMatch.click()
        XCTAssertTrue(table.waitForNonExistence(timeout: 6))
        XCTAssertTrue(net.valueDescription.contains("120.00"))
    }

    func testClosingBankImportLeavesTheBookUnchanged() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Import a bank file…"].click()
        XCTAssertTrue(window.buttons["Choose file…"].waitForExistence(timeout: 6))
        XCTAssertFalse(window.buttons["Import ready records"].exists)
        window.buttons["Close"].click()
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func choose(_ title: String, in picker: XCUIElement) {
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        picker.click()
        picker.menuItems[title].click()
    }

    func reveal(_ element: XCUIElement, in area: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 6))
        for step in 0..<12 where !area.frame.contains(element.frame) {
            area.scroll(byDeltaX: 0, deltaY: step < 6 ? -150 : 300)
        }
        XCTAssertTrue(area.frame.contains(element.frame), "\(element.frame) in \(area.frame)")
    }

    func openPlanning(_ section: String, in window: XCUIElement) {
        window.staticTexts["Planning"].firstMatch.click()
        let sections = window.descendants(matching: .any)["planKind"].firstMatch
        XCTAssertTrue(sections.waitForExistence(timeout: 6))
        if sections.elementType == .radioGroup {
            sections.radioButtons[section].click()
        } else {
            choose(section, in: sections)
        }
    }

    func testSyncPanelOnLocalBuild() {
        let app = launchBook()
        let window = app.windows.firstMatch
        checkLocalSyncPanel(in: window, app: app)
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 6))
    }

    func capture(_ window: XCUIElement, named name: String) {
        let attachment = XCTAttachment(screenshot: window.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func launchBook() -> XCUIApplication {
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

    private func checkLocalSyncPanel(in window: XCUIElement, app: XCUIApplication) {
        let sync = window.buttons["iCloud sync"]
        XCTAssertTrue(sync.waitForExistence(timeout: 12))
        sync.click()
        let settings = app.windows.containing(
            .staticText, identifier: "This build needs an iCloud provisioning profile to sync."
        ).firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 6))
        XCTAssertTrue(
            settings.staticTexts["This build needs an iCloud provisioning profile to sync."].waitForExistence(
                timeout: 5))
        XCTAssertFalse(settings.buttons["Turn on iCloud sync"].exists)
        let transfer = settings.buttons["bookTransfer"]
        XCTAssertTrue(transfer.waitForExistence(timeout: 6))
        transfer.click()
        let backup = app.buttons["macBackup"]
        XCTAssertTrue(backup.waitForExistence(timeout: 10))
        XCTAssertTrue(backup.isEnabled)
        app.sheets.buttons["Done"].firstMatch.click()
        XCTAssertTrue(backup.waitForNonExistence(timeout: 5))
        let panel = XCTAttachment(screenshot: settings.screenshot())
        panel.name = "Mac sync without a provisioning profile"
        panel.lifetime = .keepAlways
        add(panel)
        settings.buttons["Done"].click()
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Close"].click()
        XCTAssertTrue(settings.waitForNonExistence(timeout: 5))
    }

    func createAccount(in window: XCUIElement) {
        let name = window.textFields["accountName"]
        XCTAssertTrue(name.waitForExistence(timeout: 12))
        name.click()
        name.typeText("101")
        let opening = window.textFields["amount"]
        opening.click()
        opening.typeText("100")
        window.buttons["saveEntry"].click()
    }

    func selectFieldContents(in app: XCUIApplication) {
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
            if invalid == "1.234" {
                XCTAssertTrue(window.staticTexts["Use up to 2 decimal places for EUR."].waitForExistence(timeout: 5))
            }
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
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5))
        XCTAssertEqual(note.value as? String, Self.note)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        window.buttons["saveEntry"].click()
    }
}

extension XCUIElement {
    var valueDescription: String { (value as? String) ?? label }
}
