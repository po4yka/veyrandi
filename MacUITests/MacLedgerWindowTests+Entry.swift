import XCTest

extension MacLedgerWindowTests {
    func testReturnSavesTheAmountOnTheScreen() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        window.buttons["Add"].click()
        let amount = window.textFields["amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 6))
        let note = window.textFields["expenseNote"]
        note.click()
        note.typeText("739")
        amount.click()
        typeDigits("12", in: app)
        XCTAssertEqual(amount.value as? String, "12")
        app.typeKey(.return, modifierFlags: [])
        XCTAssertTrue(amount.waitForNonExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("88.00"), balance.valueDescription)

        app.typeKey("f", modifierFlags: .command)
        let search = window.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 6))
        XCTAssertTrue(window.checkBoxes["allDates"].waitForExistence(timeout: 6))
        typeDigits("12", in: app)
        XCTAssertEqual(search.value as? String, "12")
        let record = window.staticTexts["739"].firstMatch
        XCTAssertTrue(record.waitForExistence(timeout: 6))
        record.click()
        let edit = window.buttons["Edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 6))
        edit.click()
        XCTAssertTrue(amount.waitForExistence(timeout: 6))
        amount.click()
        selectFieldContents(in: app)
        typeDigits("50", in: app)
        XCTAssertEqual(amount.value as? String, "50")
        app.typeKey(.return, modifierFlags: [])
        XCTAssertTrue(amount.waitForNonExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("50.00"), balance.valueDescription)
    }

    func testACategoryNamesItsRecordsAndTheAmountColumnStaysVisible() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.buttons["Add"].click()
        let amount = window.textFields["amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 6))
        amount.click()
        typeDigits("12", in: app)
        window.buttons["saveEntry"].click()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 8))
        window.staticTexts["Analytics"].firstMatch.click()
        let category = window.buttons.matching(NSPredicate(format: "label CONTAINS %@", "No category")).firstMatch
        XCTAssertTrue(category.waitForExistence(timeout: 8))
        category.click()
        XCTAssertTrue(window.buttons["Show all records"].waitForExistence(timeout: 8))
        XCTAssertFalse(window.checkBoxes["allDates"].exists)
        let scope = window.descendants(matching: .any)["recordScope"].firstMatch
        XCTAssertTrue(scope.waitForExistence(timeout: 5))
        XCTAssertTrue((scope.label + scope.valueDescription).contains("No category"), scope.debugDescription)
        window.buttons["Show all records"].click()
        XCTAssertTrue(window.checkBoxes["allDates"].waitForExistence(timeout: 6))

        checkAmountColumn(in: window, "first drawing")
        let sort = window.descendants(matching: .any)["sortByCategory"].firstMatch
        XCTAssertTrue(sort.label.contains("Sort by category"), sort.label)
        sort.click()
        checkAmountColumn(in: window, "sort by category")
        capture(window, named: "Mac Transactions after a sort")
        app.menuBars.menuBarItems["View"].click()
        XCTAssertFalse(app.menuItems["Inspector"].firstMatch.isEnabled)
        app.typeKey(.escape, modifierFlags: [])
        checkAmountColumn(in: window, "no selection and no inspector")
    }

    func testReserveCashNamesTheCurrencyThatBlocksIt() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        addDollarAccount(in: window)
        openPlanning("Budgets", in: window)
        window.buttons["newPlan"].click()
        let name = window.textFields["planName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("812")
        let type = window.popUpButtons["budgetType"]
        type.click()
        XCTAssertTrue(type.menuItems["Set aside money"].waitForExistence(timeout: 5))
        type.menuItems["Set aside money"].click()
        let category = window.textFields["newCategory"]
        XCTAssertTrue(category.waitForExistence(timeout: 5))
        category.click()
        category.typeText("818")
        window.buttons["budgetSave"].click()
        let row = window.staticTexts["812"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.click()
        let reason = window.staticTexts["cashBlocked"]
        XCTAssertTrue(reason.waitForExistence(timeout: 6))
        XCTAssertTrue(reason.valueDescription.contains("USD"), reason.valueDescription)
        XCTAssertFalse(window.buttons["reserveCash"].isEnabled)
        capture(window, named: "Mac reserve cash reason")
    }

    private func addDollarAccount(in window: XCUIElement) {
        window.staticTexts["Capital"].firstMatch.click()
        let add = window.buttons["addAccount"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        let name = window.textFields["accountName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("202")
        let currency = window.popUpButtons["accountCurrency"]
        currency.click()
        currency.menuItems["USD"].click()
        let amount = window.textFields["amount"]
        amount.click()
        amount.typeText("20")
        window.buttons["saveEntry"].click()
        XCTAssertTrue(name.waitForNonExistence(timeout: 6))
        XCTAssertTrue(window.staticTexts["202"].firstMatch.waitForExistence(timeout: 6))
    }

    private func typeDigits(_ digits: String, in app: XCUIApplication) {
        for digit in digits { app.typeText(String(digit)) }
    }

    private func checkAmountColumn(in window: XCUIElement, _ moment: String) {
        let table = window.descendants(matching: .any).matching(
            NSPredicate(
                format: "elementType == %d OR elementType == %d", XCUIElement.ElementType.table.rawValue,
                XCUIElement.ElementType.outline.rawValue)
        ).containing(NSPredicate(format: "label == %@ OR title == %@", "Record", "Record")).firstMatch
        XCTAssertTrue(table.waitForExistence(timeout: 6), moment)
        let header = table.buttons["Amount"].firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: 6), moment)
        let visible = NSPredicate { _, _ in header.frame.maxX <= window.frame.maxX && header.frame.width > 20 }
        let fits = XCTNSPredicateExpectation(predicate: visible, object: header)
        let result = XCTWaiter.wait(for: [fits], timeout: 5)
        XCTAssertEqual(result, .completed, "\(moment): \(header.frame) in \(window.frame)")
    }

    func testToolsCommandsWaitWhileTheTripEditorIsOpen() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.buttons["trips"].click()
        let add = window.buttons["newTrip"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        let name = app.textFields["tripName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("903")
        app.menuBars.menuBarItems["Tools"].click()
        XCTAssertFalse(app.menuBars.menuItems["Spending plans"].isEnabled)
        XCTAssertFalse(app.menuBars.menuItems["Currency converter"].isEnabled)
        app.typeKey(.escape, modifierFlags: [])
        app.typeKey("3", modifierFlags: .command)
        XCTAssertTrue(name.exists)
        XCTAssertEqual(name.value as? String, "903")
        app.buttons["Cancel"].firstMatch.click()
        XCTAssertTrue(name.waitForNonExistence(timeout: 6))
        XCTAssertEqual(window.title, "Planning")
        XCTAssertTrue(add.isEnabled)
    }
}
