import XCTest

@MainActor
final class MacHistorySetupTests: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try XCTSkipUnless(
            ProcessInfo.processInfo.environment["VEYRANDI_PRIVATE_GRANT_TESTS"] == "1",
            "Run tools/test-mac.py to keep the grant out of test artifacts.")
    }

    func testANewBookOffersHistoryImportWithItsDisclosureAndAProposeGrant() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        let window = openBook(app, book: UUID().uuidString)
        let offer = window.buttons["historyOffer"]
        XCTAssertTrue(offer.waitForExistence(timeout: 10))
        attach(window, name: "history-offer")
        offer.click()
        let disclosure = window.staticTexts["historyDisclosure"]
        XCTAssertTrue(disclosure.waitForExistence(timeout: 5))
        XCTAssertTrue(text(disclosure).contains("sends the files you give it and the book data"))
        attach(window, name: "history-disclosure")
        revokeGrantAfterFailure(app)
        window.buttons["historyMakeToken"].click()
        let token = window.staticTexts["agentToken"]
        XCTAssertTrue(token.waitForExistence(timeout: 5))
        XCTAssertTrue(text(token).hasPrefix("vyr_"))
        XCTAssertTrue(text(window.staticTexts["agentCommandClaude"]).hasSuffix("connect-agent.sh' claude"))
        XCTAssertTrue(text(window.staticTexts["historyRequest"]).contains("submit it for my review"))
        window.buttons["Done"].click()
        XCTAssertTrue(offer.waitForExistence(timeout: 5))
        window.buttons["Agent access"].click()
        let shown = { (text: String) in NSPredicate(format: "label == %@ OR value == %@", text, text) }
        let grant = window.descendants(matching: .any).matching(identifier: "agentGrant")
            .containing(shown("History import")).firstMatch
        XCTAssertTrue(grant.waitForExistence(timeout: 5))
        XCTAssertTrue(grant.staticTexts.matching(shown("Propose")).firstMatch.exists)
        window.buttons["Revoke"].click()
        let confirm = window.sheets.buttons["Revoke"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(window.staticTexts["Revoked"].waitForExistence(timeout: 5))
    }

    func testABookWithRecordsKeepsTheEntryOnTheReviewPageOnly() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        let window = openBook(app, book: UUID().uuidString)
        XCTAssertTrue(window.buttons["historyOffer"].waitForExistence(timeout: 10))
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["New expense"].click()
        let amount = window.textFields["amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        amount.click()
        amount.typeText("5")
        window.buttons["saveEntry"].click()
        XCTAssertTrue(window.staticTexts["Expense"].waitForExistence(timeout: 6))
        window.staticTexts["Overview"].click()
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 5))
        XCTAssertFalse(window.buttons["historyOffer"].exists)
        window.staticTexts["Review"].click()
        let entry = window.buttons["historyEntry"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        entry.click()
        XCTAssertTrue(window.staticTexts["historyDisclosure"].waitForExistence(timeout: 5))
        window.buttons["Done"].click()
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
    }
}
