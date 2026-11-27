import Darwin
import XCTest

@MainActor
final class MacAgentAccessTests: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try XCTSkipUnless(
            ProcessInfo.processInfo.environment["VEYRANDI_PRIVATE_GRANT_TESTS"] == "1",
            "Run tools/test-mac.py to keep the grant out of test artifacts.")
    }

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
        continueAfterFailure = false
        let book = UUID().uuidString
        let app = XCUIApplication()
        let window = openBook(app, book: book)
        let token = makeEditGrant(in: window, app: app)
        window.buttons["Done"].click()
        window.staticTexts["Journal"].click()
        let pipe = FileManager.default.temporaryDirectory.appending(path: "agent-handoff-\(book)")
        guard mkfifo(pipe.path, 0o600) == 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        defer { unlink(pipe.path) }
        let descriptor = open(pipe.path, O_RDWR | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW)
        guard descriptor >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        let handoff = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? handoff.close() }
        try handoff.write(contentsOf: Data((token + "\n").utf8))
        print("VEYRANDI_AGENT_HANDOFF book=\(book) fifo=\(pipe.path)")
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
        addTeardownBlock { @MainActor [weak self] in
            guard let self, let run = testRun, run.failureCount + run.unexpectedExceptionCount > 0 else { return }
            app.terminate()
            app.launch()
            app.activate()
            let restored = app.windows.firstMatch
            let panel = restored.buttons["Agent access"]
            XCTAssertTrue(panel.waitForExistence(timeout: 10))
            panel.click()
            let revoke = restored.buttons["Revoke"]
            if revoke.exists {
                revoke.click()
                let confirm = restored.sheets.buttons["Revoke"]
                XCTAssertTrue(confirm.waitForExistence(timeout: 5))
                confirm.click()
                XCTAssertTrue(restored.staticTexts["Revoked"].waitForExistence(timeout: 5))
            }
        }
        window.buttons["agentMake"].click()
        let shown = window.staticTexts["agentToken"]
        XCTAssertTrue(shown.waitForExistence(timeout: 5))
        let token = text(shown)
        XCTAssertTrue(token.hasPrefix("vyr_"))
        XCTAssertTrue(
            text(window.staticTexts["agentCommandClaude"]).hasPrefix("claude mcp add --transport stdio veyrandi"))
        XCTAssertTrue(text(window.staticTexts["agentCommandCodex"]).hasPrefix("codex mcp add veyrandi"))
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
