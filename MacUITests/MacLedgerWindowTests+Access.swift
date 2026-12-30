import XCTest

extension MacLedgerWindowTests {
    func testPlanningSheetsOpenFromOverview() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        openPlanning("Budgets", in: window)
        window.buttons["newPlan"].click()
        let budget = window.textFields["planName"]
        XCTAssertTrue(budget.waitForExistence(timeout: 6))
        budget.typeText("812")
        let type = window.popUpButtons["budgetType"]
        type.click()
        type.menuItems["Set aside money"].click()
        let newCategory = window.textFields["newCategory"]
        XCTAssertTrue(newCategory.waitForExistence(timeout: 5))
        newCategory.click()
        newCategory.typeText("818")
        window.buttons["budgetSave"].click()
        XCTAssertTrue(window.staticTexts["812"].firstMatch.waitForExistence(timeout: 8))

        openTool("Spending plans", in: app)
        let create = app.menuButtons["newSpendingPlan"]
        XCTAssertTrue(create.waitForExistence(timeout: 8))
        create.click()
        app.menuItems["Purchase"].firstMatch.click()
        let name = app.textFields["spendingName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(name.waitForNonExistence(timeout: 6))

        openTool("Life tools", in: app)
        let add = app.buttons["lifeAdd"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        add.click()
        XCTAssertTrue(app.sheets.firstMatch.waitForExistence(timeout: 6))
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 6))

        window.staticTexts["Overview"].firstMatch.click()
        window.buttons["trips"].click()
        let trip = window.buttons["newTrip"]
        XCTAssertTrue(trip.waitForExistence(timeout: 6))
        XCTAssertTrue(trip.wait(for: \.isEnabled, toEqual: true, timeout: 6))
        trip.click()
        let tripName = app.textFields["tripName"]
        XCTAssertTrue(tripName.waitForExistence(timeout: 6))
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(tripName.waitForNonExistence(timeout: 6))

        openTool("Purchase decisions", in: app)
        let price = app.textFields["checkPrice"]
        XCTAssertTrue(price.waitForExistence(timeout: 6))
        price.click()
        price.typeText("10")
        choose("818", in: app.popUpButtons["checkCategory"])
        app.typeKey(.return, modifierFlags: [])
        let answer = window.staticTexts["purchaseAnswer"]
        XCTAssertTrue(answer.waitForExistence(timeout: 8))
        let similar = window.staticTexts["Similar purchases in 90 days"].firstMatch
        for _ in 0..<10 where !similar.exists {
            answer.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).scroll(byDeltaX: 0, deltaY: -200)
        }
        XCTAssertTrue(similar.waitForExistence(timeout: 4))
        XCTAssertTrue(window.staticTexts["Spent on similar purchases"].firstMatch.exists)
        XCTAssertFalse(window.staticTexts["Similar purchases"].firstMatch.exists)
    }

    func testPlanningInDarkModeAndANarrowWindow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["VEYRANDI_MAC_TEST_BOOK"] = UUID().uuidString
        app.launchEnvironment["VEYRANDI_MAC_TEST_WINDOW_SIZE"] = "760x600"
        app.launchArguments = [
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-ApplePersistenceIgnoreState", "YES",
        ]
        app.launch()
        app.activate()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        XCTAssertLessThan(window.frame.width, 800)
        app.typeKey(",", modifierFlags: .command)
        let theme = app.popUpButtons["macTheme"]
        XCTAssertTrue(theme.waitForExistence(timeout: 6))
        choose("Dark", in: theme)
        XCTAssertTrue(theme.wait(for: \.isEnabled, toEqual: true, timeout: 6))
        app.typeKey("w", modifierFlags: .command)
        XCTAssertTrue(theme.waitForNonExistence(timeout: 6))

        let book = app.windows.firstMatch
        book.staticTexts["Planning"].firstMatch.click()
        let sections = book.descendants(matching: .any)["planKind"].firstMatch
        XCTAssertTrue(sections.waitForExistence(timeout: 6))
        XCTAssertNotEqual(sections.elementType, .radioGroup)
        capture(book, named: "Mac Planning, dark, narrow")
        for section in ["Trips and events", "Spending plans", "Purchase decisions", "Life tools", "Budgets"] {
            choose(section, in: sections)
            capture(book, named: "Mac Planning \(section), dark, narrow")
        }
    }

    func testFormsTakeTheFocusAndReturnSaves() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))

        openPlanning("Budgets", in: window)
        let create = window.buttons["newPlan"]
        XCTAssertTrue(create.waitForExistence(timeout: 6))
        create.click()
        let budgetName = window.textFields["planName"]
        XCTAssertTrue(budgetName.waitForExistence(timeout: 6))
        app.typeText("b1")
        XCTAssertEqual(budgetName.value as? String, "b1")
        app.typeKey(.escape, modifierFlags: [])
        let discard = app.buttons["Discard"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: 6))
        discard.click()
        XCTAssertTrue(budgetName.waitForNonExistence(timeout: 6))

        openTool("Trips and events", in: app)
        let trip = window.buttons["newTrip"]
        XCTAssertTrue(trip.waitForExistence(timeout: 6))
        XCTAssertTrue(trip.wait(for: \.isEnabled, toEqual: true, timeout: 6))
        trip.click()
        let tripName = app.textFields["tripName"]
        XCTAssertTrue(tripName.waitForExistence(timeout: 6))
        app.typeText("t1")
        XCTAssertEqual(tripName.value as? String, "t1")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(tripName.waitForNonExistence(timeout: 6))

        app.typeKey("4", modifierFlags: .command)
        let debts = window.radioButtons["Debts"]
        XCTAssertTrue(debts.waitForExistence(timeout: 6))
        debts.click()
        window.buttons["New debt"].click()
        let sheet = window.sheets.firstMatch
        let name = sheet.textFields["debtName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        app.typeText("d1")
        let principal = sheet.textFields["debtPrincipal"]
        principal.click()
        principal.typeText("40")
        app.typeKey(.return, modifierFlags: [])
        XCTAssertTrue(sheet.buttons["Save"].waitForExistence(timeout: 6))
        app.typeKey(.return, modifierFlags: [])
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 6))
        XCTAssertTrue(window.staticTexts["d1"].firstMatch.waitForExistence(timeout: 6))
        XCTAssertTrue(window.staticTexts["40.00 euros"].firstMatch.waitForExistence(timeout: 6))
    }

    private func openTool(_ name: String, in app: XCUIApplication) {
        app.windows.firstMatch.staticTexts["Overview"].firstMatch.click()
        app.menuBars.menuBarItems["Tools"].click()
        app.menuItems[name].click()
    }
}
