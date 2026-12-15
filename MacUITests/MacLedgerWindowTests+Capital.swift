import XCTest

extension MacLedgerWindowTests {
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
        window.staticTexts["Capital"].firstMatch.click()
        debts.click()
        row.click()
        let reverse = window.buttons["Reverse settlement"]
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
