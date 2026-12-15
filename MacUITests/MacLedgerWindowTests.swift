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
    }

    func testDebtReviewAndPaymentAffectCashOnlyOnce() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Capital"].firstMatch.click()
        let debts = window.radioButtons["Debts"]
        XCTAssertTrue(debts.waitForExistence(timeout: 6))
        debts.click()
        window.buttons["New debt"].click()
        let sheet = window.sheets.firstMatch
        let name = sheet.textFields["debtName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("502")
        choose("Money I owe", in: sheet.popUpButtons["debtDirection"])
        let principal = sheet.textFields["debtPrincipal"]
        principal.click()
        principal.typeText("30")
        sheet.buttons["Review changes"].click()
        XCTAssertTrue(sheet.buttons["Save"].waitForExistence(timeout: 6))
        sheet.buttons["Edit"].click()
        XCTAssertTrue(sheet.buttons["Review changes"].waitForExistence(timeout: 6))
        sheet.buttons["Review changes"].click()
        XCTAssertTrue(sheet.buttons["Save"].waitForExistence(timeout: 6))
        sheet.buttons["Save"].click()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 6))
        let row = window.staticTexts["502"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 6))
        row.click()
        let repayment = window.buttons["Record repayment"]
        XCTAssertTrue(repayment.waitForExistence(timeout: 6))
        repayment.click()
        choose("101 · EUR", in: sheet.popUpButtons["repaymentAccount"])
        let payment = sheet.textFields["repaymentPrincipal"]
        payment.click()
        payment.typeText("10")
        sheet.buttons["Review changes"].click()
        XCTAssertTrue(sheet.buttons["Save"].waitForExistence(timeout: 6))
        sheet.buttons["Save"].click()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 6))
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 6))
        XCTAssertTrue(balance.valueDescription.contains("90.00"))
    }

    func testGoalContributionReservesCashWithoutATransfer() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        let goals = window.segmentedControls["planKind"].radioButtons["Goals"]
        XCTAssertTrue(goals.waitForExistence(timeout: 6))
        goals.click()
        window.buttons["newPlan"].click()
        let name = window.textFields["planName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("703")
        let target = window.textFields["planAmount"]
        target.click()
        target.typeText("80")
        window.buttons["savePlan"].click()
        let row = window.staticTexts["703"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.click()
        let add = window.buttons["Add contribution"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.click()
        let money = window.textFields["contributionAmount"]
        money.click()
        money.typeText("15")
        window.buttons["Review changes"].click()
        XCTAssertFalse(window.staticTexts["goalContribution"].exists)
        window.buttons["Save"].click()
        let entry = window.staticTexts["goalContribution"]
        XCTAssertTrue(entry.waitForExistence(timeout: 8))
        XCTAssertTrue(entry.valueDescription.contains("15.00"))
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func testPlanningAndAnalyticsReadTheSameBook() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        let add = window.buttons["newPlan"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        let name = window.textFields["planName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("702")
        let amount = window.textFields["planAmount"]
        amount.click()
        amount.typeText("17")
        window.buttons["savePlan"].click()
        let planned = window.staticTexts["702"].firstMatch
        XCTAssertTrue(planned.waitForExistence(timeout: 8))
        planned.click()
        XCTAssertTrue(window.buttons["Record payment"].waitForExistence(timeout: 5))
        window.staticTexts["Analytics"].firstMatch.click()
        XCTAssertTrue(window.staticTexts["Cash flow"].firstMatch.waitForExistence(timeout: 8))
        let period = window.segmentedControls["analyticsRange"]
        XCTAssertTrue(period.waitForExistence(timeout: 5))
        period.radioButtons["Year"].click()
        XCTAssertTrue(window.staticTexts["No records in this period"].firstMatch.waitForExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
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

    private func choose(_ title: String, in picker: XCUIElement) {
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        picker.click()
        picker.menuItems[title].click()
    }

    func testSyncPanelOnLocalBuild() {
        let app = launchBook()
        let window = app.windows.firstMatch
        checkLocalSyncPanel(in: window, app: app)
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
        let panel = XCTAttachment(screenshot: settings.screenshot())
        panel.name = "Mac sync without a provisioning profile"
        panel.lifetime = .keepAlways
        add(panel)
        settings.buttons["Done"].click()
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Close"].click()
        XCTAssertTrue(settings.waitForNonExistence(timeout: 5))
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
