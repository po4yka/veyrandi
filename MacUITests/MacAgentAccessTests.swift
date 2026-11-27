import XCTest

@MainActor
final class MacAgentAccessTests: XCTestCase {
    func testAGrantShowsItsTokenOnceAndCanBeRevoked() {
        continueAfterFailure = false
        let app = XCUIApplication()
        let window = openBook(app, book: UUID().uuidString)
        _ = makeEditGrant(in: window, app: app)
        XCTAssertTrue(window.buttons["Revoke"].waitForExistence(timeout: 5))
        window.buttons["Revoke"].click()
        let confirm = window.sheets.buttons["Revoke"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(window.staticTexts["Revoked"].waitForExistence(timeout: 5))
        XCTAssertFalse(window.buttons["Revoke"].exists)
        attach(window, name: "Mac agent access after a revocation")
    }

    func testAnOpenWindowShowsAnExpenseOfAnAgentProcess() throws {
        guard ProcessInfo.processInfo.environment["VEYRANDI_AGENT_HANDOFF"] == "1" else {
            throw XCTSkip("An agent process must start outside the sandbox of the test runner. See docs/testing.md.")
        }
        continueAfterFailure = false
        let book = UUID().uuidString
        let app = XCUIApplication()
        let window = openBook(app, book: book)
        let token = makeEditGrant(in: window, app: app)
        window.buttons["Done"].click()
        window.staticTexts["Journal"].click()
        print("VEYRANDI_AGENT_HANDOFF book=\(book) token=\(token)")
        fflush(stdout)
        XCTAssertTrue(window.staticTexts["Agent expense"].waitForExistence(timeout: 120))
        attach(window, name: "Mac journal after an agent expense")
        window.buttons["Agent access"].click()
        window.buttons["Revoke"].click()
        let confirm = window.sheets.buttons["Revoke"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(window.staticTexts["Revoked"].waitForExistence(timeout: 5))
    }

    private func openBook(_ app: XCUIApplication, book: String) -> XCUIElement {
        app.launchEnvironment["VEYRANDI_MAC_TEST_BOOK"] = book
        app.launchArguments = [
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-ApplePersistenceIgnoreState", "YES",
        ]
        app.launch()
        app.activate()
        let window = app.windows.firstMatch
        let account = window.textFields["accountName"]
        XCTAssertTrue(account.waitForExistence(timeout: 12))
        account.click()
        account.typeText("1")
        let opening = window.textFields["amount"]
        opening.click()
        opening.typeText("100")
        window.buttons["saveEntry"].click()
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 6))
        return window
    }

    private func makeEditGrant(in window: XCUIElement, app: XCUIApplication) -> String {
        window.buttons["Agent access"].click()
        XCTAssertTrue(window.staticTexts["agentDisclosure"].waitForExistence(timeout: 5))
        XCTAssertTrue(
            text(window.staticTexts["agentDisclosure"]).contains("sends what it reads from this book"))
        XCTAssertTrue(text(window.staticTexts["agentLevelMeaning"]).contains("waits for your review"))
        let level = window.popUpButtons["agentLevel"]
        level.click()
        level.menuItems["Edit"].click()
        XCTAssertTrue(text(window.staticTexts["agentLevelMeaning"]).contains("up to 20"))
        let name = window.textFields["agentName"]
        name.click()
        name.typeText("2026")
        window.buttons["agentMake"].click()
        let shown = window.staticTexts["agentToken"]
        XCTAssertTrue(shown.waitForExistence(timeout: 5))
        let token = text(shown)
        XCTAssertTrue(token.hasPrefix("vyr_"))
        XCTAssertTrue(
            text(window.staticTexts["agentCommandClaude"]).hasPrefix("claude mcp add --transport stdio veyrandi"))
        XCTAssertTrue(text(window.staticTexts["agentCommandCodex"]).hasPrefix("codex mcp add veyrandi"))
        attach(window, name: "Mac agent access with a new token")
        window.buttons["Done"].click()
        XCTAssertTrue(window.staticTexts["2026"].waitForExistence(timeout: 5))
        XCTAssertFalse(shown.exists)
        XCTAssertTrue(text(window.staticTexts["agentLevelMeaning"]).contains("waits for your review"))
        return token
    }

    private func attach(_ window: XCUIElement, name: String) {
        let attachment = XCTAttachment(screenshot: window.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func text(_ element: XCUIElement) -> String {
        let value = element.value as? String ?? ""
        return value.isEmpty ? element.label : value
    }
}
