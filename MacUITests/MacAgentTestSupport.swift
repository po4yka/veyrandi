import Darwin
import XCTest

@MainActor
extension XCTestCase {
    func openBook(
        _ app: XCUIApplication, book: String, createAccount: Bool = true, language: String = "en"
    ) -> XCUIElement {
        app.launchEnvironment["VEYRANDI_MAC_TEST_BOOK"] = book
        app.launchArguments = [
            "-AppleLanguages", "(\(language))", "-AppleLocale", language == "ru" ? "ru_RU" : "en_US",
            "-ApplePersistenceIgnoreState", "YES",
        ]
        app.launch()
        app.activate()
        let bookWindow = app.windows.containing(.textField, identifier: "accountName").firstMatch
        XCTAssertTrue(bookWindow.waitForExistence(timeout: 12))
        let window = app.windows[bookWindow.identifier]
        let account = window.textFields["accountName"]
        XCTAssertTrue(account.waitForExistence(timeout: 12))
        guard createAccount else { return window }
        account.click()
        account.typeText("1")
        let opening = window.textFields["amount"]
        opening.click()
        opening.typeText("100")
        window.buttons["saveEntry"].click()
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 6))
        return window
    }

    func makeEditGrant(in window: XCUIElement, app: XCUIApplication, edit: Bool = true) -> String {
        XCTAssertTrue(window.buttons["Agent access"].waitForExistence(timeout: 5))
        window.buttons["Agent access"].click()
        XCTAssertTrue(window.staticTexts["agentDisclosure"].waitForExistence(timeout: 5))
        XCTAssertTrue(
            text(window.staticTexts["agentDisclosure"]).contains("sends what it reads from this book"))
        XCTAssertTrue(text(window.staticTexts["agentLevelMeaning"]).contains("waits for your review"))
        if edit {
            let level = window.popUpButtons["agentLevel"]
            level.click()
            level.menuItems["Edit"].click()
            XCTAssertTrue(text(window.staticTexts["agentLevelMeaning"]).contains("up to 20"))
        }
        let name = window.textFields["agentName"]
        name.click()
        name.typeText("2026")
        revokeGrantAfterFailure(app)
        window.buttons["agentMake"].click()
        let shown = window.staticTexts["agentToken"]
        XCTAssertTrue(shown.waitForExistence(timeout: 5))
        let token = text(shown)
        XCTAssertTrue(token.hasPrefix("vyr_"))
        let claude = text(window.staticTexts["agentCommandClaude"])
        let second = text(window.staticTexts["agentCommandCodex"])
        XCTAssertTrue(claude.hasSuffix("connect-agent.sh' claude") && !claude.contains(token))
        XCTAssertTrue(second.hasSuffix("connect-agent.sh' codex") && !second.contains(token))
        window.buttons["Done"].click()
        XCTAssertTrue(window.staticTexts["2026"].waitForExistence(timeout: 5))
        XCTAssertFalse(shown.exists)
        XCTAssertTrue(text(window.staticTexts["agentLevelMeaning"]).contains("waits for your review"))
        return token
    }

    func attach(_ window: XCUIElement, name: String) {
        let attachment = XCTAttachment(screenshot: window.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func text(_ element: XCUIElement) -> String {
        let value = element.value as? String ?? ""
        return value.isEmpty ? element.label : value
    }

    func handOff(
        _ token: String, book: String, marker: String, acknowledged: Bool = false
    ) throws -> () -> Void {
        let pipe = FileManager.default.temporaryDirectory.appending(path: "agent-handoff-\(book)")
        let reply = FileManager.default.temporaryDirectory.appending(path: "agent-ack-\(book)")
        var answer: Int32 = -1
        if acknowledged {
            guard mkfifo(reply.path, 0o600) == 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
            answer = open(reply.path, O_RDWR | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW)
            guard answer >= 0 else {
                unlink(reply.path)
                throw POSIXError(.init(rawValue: errno) ?? .EIO)
            }
        }
        defer {
            if answer >= 0 {
                Darwin.close(answer)
                unlink(reply.path)
            }
        }
        guard mkfifo(pipe.path, 0o600) == 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        let descriptor = open(pipe.path, O_RDWR | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW)
        guard descriptor >= 0 else {
            unlink(pipe.path)
            throw POSIXError(.init(rawValue: errno) ?? .EIO)
        }
        let handoff = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        let close = {
            try? handoff.close()
            _ = unlink(pipe.path)
        }
        do {
            try handoff.write(contentsOf: Data((token + "\n").utf8))
        } catch {
            close()
            throw error
        }
        print("VEYRANDI_AGENT_\(marker) book=\(book) fifo=\(pipe.path)")
        fflush(stdout)
        if answer >= 0 {
            var input = pollfd(fd: answer, events: Int16(POLLIN), revents: 0)
            var ack: UInt8 = 0
            guard poll(&input, 1, 120_000) == 1, Darwin.read(answer, &ack, 1) == 1, ack == 1 else {
                close()
                throw POSIXError(.EIO)
            }
        }
        return close
    }

    func revokeGrantAfterFailure(_ app: XCUIApplication) {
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
    }

    func revokeGrant(in window: XCUIElement) {
        window.buttons["Agent access"].click()
        window.buttons["Revoke"].click()
        let confirm = window.sheets.buttons["Revoke"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        XCTAssertTrue(window.staticTexts["Revoked"].waitForExistence(timeout: 5))
    }
}
