import XCTest

extension MacLedgerWindowTests {
    func testAccountCorrectionChangesTheOpeningAndKeepsStatementHistory() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        window.staticTexts["Capital"].firstMatch.click()
        let account = window.staticTexts["101"].firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: 6))
        account.click()
        let edit = window.buttons["Edit account"]
        XCTAssertTrue(edit.waitForExistence(timeout: 6))
        edit.click()
        let sheet = window.sheets.firstMatch
        let opening = sheet.textFields["correctOpening"]
        XCTAssertTrue(opening.waitForExistence(timeout: 6))
        opening.click()
        selectFieldContents(in: app)
        app.typeText("120")
        XCTAssertEqual(opening.value as? String, "120")
        sheet.buttons["Review changes"].click()
        XCTAssertTrue(sheet.buttons["Save"].waitForExistence(timeout: 6))
        sheet.buttons["Save"].click()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 6))
        window.staticTexts["Overview"].firstMatch.click()
        XCTAssertTrue(balance.waitForExistence(timeout: 6))
        XCTAssertTrue(balance.valueDescription.contains("120.00"))
        window.staticTexts["Capital"].firstMatch.click()
        XCTAssertTrue(edit.waitForExistence(timeout: 6))
        let statement = window.textFields["statementBalance"]
        XCTAssertTrue(statement.waitForExistence(timeout: 6))
        statement.click()
        statement.typeText("120")
        window.buttons["Review changes"].click()
        XCTAssertTrue(window.staticTexts["The book matches the statement."].waitForExistence(timeout: 6))
        window.buttons["Save reconciliation"].click()
        let history = window.descendants(matching: .any).matching(identifier: "reconciliationHistory").element
        XCTAssertTrue(history.waitForExistence(timeout: 6))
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
        capture(window, named: "Mac new debt")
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
        window.staticTexts["Capital"].firstMatch.click()
        XCTAssertTrue(repayment.waitForExistence(timeout: 6))
        let reverse = window.buttons["Reverse entry"]
        XCTAssertTrue(reverse.waitForExistence(timeout: 6))
        reverse.click()
        let reason = sheet.textFields["settlementReason"]
        XCTAssertTrue(reason.waitForExistence(timeout: 6))
        XCTAssertFalse(sheet.buttons["Review changes"].isEnabled)
        reason.click()
        reason.typeText("503")
        sheet.buttons["Review changes"].click()
        let projected = sheet.staticTexts["debtBalanceAfter"]
        XCTAssertTrue(projected.waitForExistence(timeout: 6))
        XCTAssertTrue(projected.valueDescription.contains("100.00"))
        sheet.buttons["Save"].click()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 6))
        row.click()
        XCTAssertTrue(window.staticTexts["Reversed"].firstMatch.waitForExistence(timeout: 6))
        XCTAssertFalse(reverse.exists)
        window.staticTexts["Overview"].firstMatch.click()
        XCTAssertTrue(balance.waitForExistence(timeout: 6))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }
}
