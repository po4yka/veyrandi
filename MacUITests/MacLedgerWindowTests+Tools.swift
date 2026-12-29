import XCTest

extension MacLedgerWindowTests {
    func testAskAIRequiresAQuestionAndKeepsHistoryEmptyWithoutSend() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Analytics"].firstMatch.click()
        let ask = window.buttons["askAI"]
        XCTAssertTrue(ask.waitForExistence(timeout: 8))
        ask.click()
        let send = app.buttons["sendAnalysis"]
        XCTAssertTrue(send.waitForExistence(timeout: 8))
        XCTAssertFalse(send.isEnabled)
        let history = app.radioButtons["History"].firstMatch
        XCTAssertTrue(history.waitForExistence(timeout: 6))
        history.click()
        XCTAssertTrue(app.staticTexts["No questions yet"].waitForExistence(timeout: 5))
        app.buttons["Done"].firstMatch.click()
        XCTAssertTrue(send.waitForNonExistence(timeout: 5))
    }

    func testDisplayPreferencesPersistAcrossLaunches() {
        let app = launchBook()
        createAccount(in: app.windows.firstMatch)
        XCTAssertTrue(app.staticTexts["accountBalance"].firstMatch.waitForExistence(timeout: 8))
        app.typeKey(",", modifierFlags: .command)
        let theme = app.popUpButtons["macTheme"]
        XCTAssertTrue(theme.waitForExistence(timeout: 6))
        let palette = app.popUpButtons["macPalette"]
        let week = app.popUpButtons["macWeekStart"]
        choose("Dark", in: theme)
        XCTAssertTrue(theme.wait(for: \.isEnabled, toEqual: true, timeout: 6))
        choose("Sage", in: palette)
        choose("Monday", in: week)
        XCTAssertTrue(week.wait(for: \.isEnabled, toEqual: true, timeout: 6))
        app.terminate()
        app.launch()
        app.activate()
        XCTAssertTrue(app.staticTexts["accountBalance"].firstMatch.waitForExistence(timeout: 8))
        app.typeKey(",", modifierFlags: .command)
        XCTAssertTrue(week.waitForExistence(timeout: 6))
        XCTAssertTrue(theme.wait(for: \.isEnabled, toEqual: true, timeout: 6))
        XCTAssertTrue(week.wait(for: \.isEnabled, toEqual: true, timeout: 6))
        XCTAssertEqual(theme.value as? String, "Dark")
        XCTAssertEqual(palette.value as? String, "Sage")
        XCTAssertEqual(week.value as? String, "Monday")
    }

    func testWorkEquivalentIsPrivateAndSurvivesRelaunch() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.buttons["customizeOverview"].click()
        let blocks = app.menuButtons["Add blocks"].firstMatch
        XCTAssertTrue(blocks.waitForExistence(timeout: 6))
        XCTAssertTrue(blocks.wait(for: \.isHittable, toEqual: true, timeout: 6))
        blocks.click()
        app.menuItems["Insight"].firstMatch.click()
        app.sheets.buttons["Save"].click()
        XCTAssertTrue(blocks.waitForNonExistence(timeout: 6))
        let edit = window.buttons["editWorkEquivalent"]
        reveal(edit, in: window.scrollViews.containing(.button, identifier: "editWorkEquivalent").firstMatch)
        edit.click()
        let form = app.sheets.firstMatch
        let values = [("workName", "471"), ("workPrice", "120"), ("workPay", "200"), ("workPaidHours", "10")]
        for (identifier, input) in values {
            let field = form.textFields[identifier]
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.click()
            field.typeText(input)
        }
        let preview = form.staticTexts["workHours"]
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        XCTAssertEqual(preview.valueDescription, "6")
        app.typeKey(.return, modifierFlags: [])
        XCTAssertTrue(form.waitForNonExistence(timeout: 6))
        let hours = window.staticTexts["workHours"]
        XCTAssertTrue(hours.waitForExistence(timeout: 6))
        window.buttons["Hide amounts"].click()
        XCTAssertTrue(hours.waitForNonExistence(timeout: 5))
        XCTAssertFalse(window.staticTexts["471"].exists)
        window.buttons["Show amounts"].click()
        XCTAssertTrue(hours.waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        app.activate()
        XCTAssertTrue(hours.waitForExistence(timeout: 12))
        XCTAssertEqual(hours.valueDescription, "6")
        XCTAssertTrue(window.staticTexts["accountBalance"].valueDescription.contains("100.00"))
    }

    func testCalendarSwitchesBetweenRecordedAndPlannedFigures() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        let calendar = window.buttons["openMonthCalendar"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 8))
        calendar.click()
        let day = app.sheets.buttons["monthDay1"]
        XCTAssertTrue(day.waitForExistence(timeout: 8))
        day.click()
        XCTAssertTrue(app.sheets.staticTexts["No transactions"].firstMatch.waitForExistence(timeout: 5))
        app.sheets.radioButtons["Month story"].firstMatch.click()
        XCTAssertTrue(
            app.sheets.staticTexts["There are no records in this month."].firstMatch.waitForExistence(timeout: 6))
        app.sheets.buttons["Done"].firstMatch.click()
        window.staticTexts["Planning"].firstMatch.click()
        XCTAssertTrue(window.buttons["newPlan"].waitForExistence(timeout: 6))
        calendar.click()
        XCTAssertTrue(day.waitForExistence(timeout: 8))
        day.click()
        XCTAssertTrue(app.sheets.staticTexts["No planned payments"].firstMatch.waitForExistence(timeout: 5))
        app.sheets.radioButtons["Subscription forecast"].firstMatch.click()
        XCTAssertTrue(day.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.sheets.staticTexts["No planned payments"].firstMatch.waitForExistence(timeout: 5))
        app.sheets.buttons["Done"].firstMatch.click()
    }

    func testTypedPlacePersistsWithoutAMapSearch() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Add"].click()
        let amount = window.textFields["amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 6))
        amount.click()
        amount.typeText("12")
        let place = window.textFields["entryPlace"]
        place.click()
        place.typeText("3026")
        XCTAssertTrue(window.buttons["Search Apple Maps"].waitForExistence(timeout: 4))
        let note = window.textFields["expenseNote"]
        note.click()
        note.typeText("7291")
        window.buttons["saveEntry"].click()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 8))
        app.terminate()
        app.launch()
        app.activate()
        window.staticTexts["Transactions"].firstMatch.click()
        let row = window.staticTexts["7291"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.doubleClick()
        XCTAssertTrue(place.waitForExistence(timeout: 6))
        XCTAssertEqual(place.value as? String, "3026")
    }

    func testInstallmentsRequireExplicitChargesAndKeepTheBalance() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        openPlanning("Purchase decisions", in: window)
        let name = app.textFields["checkName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("704")
        let price = app.textFields["checkPrice"]
        price.click()
        price.typeText("90")
        app.checkBoxes["partsEnabled"].click()
        let check = app.buttons["purchaseCheck"]
        XCTAssertFalse(check.isEnabled)
        let fees = app.textFields["purchaseFees"]
        fees.click()
        fees.typeText("0")
        XCTAssertFalse(check.isEnabled)
        let interest = app.textFields["purchaseInterest"]
        interest.click()
        interest.typeText("3")
        XCTAssertTrue(check.isEnabled)
        reveal(check, in: window.scrollViews.containing(.button, identifier: "purchaseCheck").firstMatch)
        check.click()
        let save = app.buttons["Save installment plan"]
        reveal(
            save,
            in: window.scrollViews.containing(
                NSPredicate(format: "label == %@", "Save installment plan")
            ).firstMatch)
        XCTAssertTrue(save.waitForExistence(timeout: 8))
        save.click()
        XCTAssertTrue(app.staticTexts["Installment plan saved"].waitForExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func testSplitExpenseAndRefundOnlyTheRemainingAmount() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        window.buttons["Add"].click()
        let amount = window.textFields["amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 6))
        amount.click()
        amount.typeText("15")
        let note = window.textFields["expenseNote"]
        note.click()
        note.typeText("7219")
        window.buttons["saveEntry"].click()
        window.staticTexts["Transactions"].firstMatch.click()
        let record = window.staticTexts["7219"].firstMatch
        XCTAssertTrue(record.waitForExistence(timeout: 8))
        record.click()
        let split = window.buttons["splitExpense"]
        XCTAssertTrue(split.waitForExistence(timeout: 6))
        split.click()
        let first = app.sheets.textFields["partAmount0"]
        XCTAssertTrue(first.waitForExistence(timeout: 6))
        XCTAssertTrue(first.wait(for: \.isHittable, toEqual: true, timeout: 6))
        first.click()
        first.typeText("5")
        let confirm = app.sheets.buttons["confirmSplit"]
        XCTAssertFalse(confirm.isEnabled)
        let second = app.sheets.textFields["partAmount1"]
        second.click()
        second.typeText("10")
        XCTAssertTrue(confirm.isEnabled)
        confirm.click()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 8))
        let refund = window.buttons["linkedRefund"]
        XCTAssertTrue(refund.waitForExistence(timeout: 6))
        refund.click()
        let save = app.sheets.buttons["saveRefund"]
        XCTAssertTrue(save.waitForExistence(timeout: 6))
        save.click()
        XCTAssertTrue(save.waitForNonExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func testGrowthScenarioDoesNotPostContributions() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Capital"].firstMatch.click()
        let growth = window.buttons["capitalGrowth"]
        XCTAssertTrue(growth.waitForExistence(timeout: 8))
        XCTAssertTrue(growth.wait(for: \.isHittable, toEqual: true, timeout: 6))
        growth.click()
        let sheet = window.sheets.firstMatch
        let monthly = sheet.textFields["growthContribution"]
        let ready = monthly.waitForExistence(timeout: 6)
        if !ready { self.add(XCTAttachment(string: window.debugDescription)) }
        capture(window, named: "Mac growth scenario")
        XCTAssertTrue(sheet.exists)
        XCTAssertTrue(ready)
        monthly.click()
        monthly.typeText("1")
        let result = app.sheets.staticTexts["growthValue"].firstMatch
        let expected = NSPredicate(format: "value CONTAINS '220.00' OR label CONTAINS '220.00'")
        XCTAssertTrue(app.sheets.staticTexts.matching(expected).firstMatch.waitForExistence(timeout: 8))
        XCTAssertTrue(result.valueDescription.contains("220.00"))
        app.sheets.buttons["Done"].firstMatch.click()
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func testTemporaryConversionDoesNotChangeTheBook() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        app.menuBars.menuBarItems["Tools"].click()
        app.menuItems["Currency converter"].click()
        let amount = app.textFields["convertAmount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 6))
        amount.click()
        amount.typeText("12")
        let rate = app.textFields["convertRate"]
        rate.click()
        rate.typeText("2")
        let converted = app.staticTexts["convertedAmount"]
        XCTAssertTrue(converted.waitForExistence(timeout: 6))
        XCTAssertTrue(converted.valueDescription.contains("24.00"))
        app.sheets.buttons["Done"].firstMatch.click()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 6))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func testTripBudgetAndPurchaseCheckDoNotSpendMoney() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        window.buttons["trips"].click()
        XCTAssertTrue(window.staticTexts["No trips or events yet"].firstMatch.waitForExistence(timeout: 6))
        XCTAssertFalse(app.sheets.firstMatch.exists)
        let add = window.buttons["newTrip"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: add)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 6), .completed)
        add.click()
        let name = app.textFields["tripName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("902")
        let budget = app.textFields["tripBudget"]
        budget.click()
        budget.typeText("50")
        app.buttons["tripSave"].click()
        XCTAssertTrue(name.waitForNonExistence(timeout: 6))
        XCTAssertTrue(window.staticTexts["902"].firstMatch.waitForExistence(timeout: 6))
        capture(window, named: "Mac trips in Planning")
        window.staticTexts["Overview"].firstMatch.click()
        app.menuBars.menuBarItems["Tools"].click()
        app.menuItems["Purchase decisions"].click()
        let price = app.textFields["checkPrice"]
        XCTAssertTrue(price.waitForExistence(timeout: 6))
        XCTAssertFalse(app.sheets.firstMatch.exists)
        price.click()
        price.typeText("35")
        app.buttons["purchaseCheck"].click()
        XCTAssertTrue(app.buttons["Add to waiting list"].waitForExistence(timeout: 8))
        let answer = window.staticTexts["purchaseAnswer"]
        XCTAssertTrue(answer.waitForExistence(timeout: 6))
        XCTAssertTrue(answer.valueDescription.contains("No budget yet"), answer.valueDescription)
        window.buttons["purchaseSetBudget"].click()
        XCTAssertTrue(window.buttons["newPlan"].waitForExistence(timeout: 6))
        window.staticTexts["Overview"].firstMatch.click()
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func testSyncPanelOnLocalBuild() {
        let app = launchBook()
        let window = app.windows.firstMatch
        checkLocalSyncPanel(in: window, app: app)
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 6))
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
        XCTAssertTrue(settings.descendants(matching: .any)["syncState"].exists)
        let panel = XCTAttachment(screenshot: settings.screenshot())
        panel.name = "Mac sync without a provisioning profile"
        panel.lifetime = .keepAlways
        add(panel)
        settings.toolbars.buttons["Backup"].click()
        let backup = app.buttons["macBackup"]
        XCTAssertTrue(backup.waitForExistence(timeout: 10))
        XCTAssertTrue(backup.isEnabled)
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Close"].click()
        XCTAssertTrue(settings.waitForNonExistence(timeout: 5))
    }
}
