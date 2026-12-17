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
        window.staticTexts["Transactions"].click()
        let close = try handOff(token, book: book, marker: "HANDOFF")
        defer { close() }
        XCTAssertTrue(window.staticTexts["Agent expense"].waitForExistence(timeout: 120))
        attach(window, name: "Mac journal after an agent expense")
        revokeGrant(in: window)
    }

    func testReopenedWindowReadsAnExpenseCommittedWithAllWindowsClosed() throws {
        continueAfterFailure = false
        let book = UUID().uuidString
        let app = XCUIApplication()
        let window = openBook(app, book: book)
        let token = makeEditGrant(in: window, app: app)
        window.buttons["Done"].click()
        XCTAssertTrue(window.buttons["Done"].waitForNonExistence(timeout: 5))
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Close"].click()
        XCTAssertTrue(window.waitForNonExistence(timeout: 5))
        let close = try handOff(token, book: book, marker: "CLOSED", acknowledged: true)
        defer { close() }
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["New Veyrandi Window"].click()
        let reopened = app.windows.firstMatch
        reopened.staticTexts["Transactions"].click()
        XCTAssertTrue(reopened.staticTexts["Agent expense"].waitForExistence(timeout: 10))
        revokeGrant(in: reopened)
    }

    func testAnAgentReadsTheBookOfItsGrantWhileTheWindowShowsADifferentBook() throws {
        continueAfterFailure = false
        let book = UUID().uuidString
        let app = XCUIApplication()
        app.launchEnvironment["VEYRANDI_MAC_TEST_SECOND_BOOK"] = "1"
        let window = openBook(app, book: book)
        let token = makeEditGrant(in: window, app: app)
        window.buttons["Done"].click()
        saveExpense(in: window, note: "77")
        selectBook("Personal", in: window)
        XCTAssertTrue(window.staticTexts["No transactions"].waitForExistence(timeout: 12))
        XCTAssertFalse(window.staticTexts["77"].exists)
        window.buttons["Hide book"].click()
        XCTAssertTrue(window.buttons["Show book"].waitForExistence(timeout: 5))
        let close = try handOff(token, book: book, marker: "OTHERBOOK", acknowledged: true)
        defer { close() }
        XCTAssertTrue(window.buttons["Show book"].exists)
        attach(window, name: "Hidden Mac window after an agent read of the other book")
        window.buttons["Show book"].click()
        XCTAssertTrue(window.staticTexts["No transactions"].waitForExistence(timeout: 5))
        XCTAssertFalse(window.staticTexts["Agent expense"].exists)
        selectBook("Second book", in: window)
        XCTAssertTrue(window.staticTexts["Agent expense"].waitForExistence(timeout: 12))
        XCTAssertTrue(window.staticTexts["77"].exists)
        revokeGrant(in: window)
    }

    func testFirstAccountCanBeApprovedInAnEmptyBook() throws {
        continueAfterFailure = false
        let book = UUID().uuidString
        let app = XCUIApplication()
        let window = openBook(app, book: book, createAccount: false)
        let token = makeEditGrant(in: window, app: app, edit: false)
        window.buttons["Done"].click()
        window.staticTexts["Review"].click()
        XCTAssertTrue(window.staticTexts["No changes to review"].waitForExistence(timeout: 5))
        let close = try handOff(token, book: book, marker: "ACCOUNT")
        defer { close() }
        let approve = window.buttons["reviewApprove"]
        XCTAssertTrue(approve.waitForExistence(timeout: 120))
        XCTAssertTrue(window.staticTexts["First account"].exists)
        try queueFault("INSTALL", book: book)
        let retry = window.buttons["Retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 10))
        XCTAssertTrue(window.staticTexts["Could not load changes"].exists)
        XCTAssertFalse(approve.exists)
        XCTAssertFalse(window.staticTexts["First account"].exists)
        try queueFault("REMOVE", book: book)
        retry.click()
        XCTAssertTrue(approve.waitForExistence(timeout: 10))
        XCTAssertTrue(window.staticTexts["First account"].exists)
        approve.click()
        XCTAssertTrue(window.staticTexts["Approved"].waitForExistence(timeout: 10))
        window.staticTexts["Overview"].click()
        let account = window.descendants(matching: .any).matching(identifier: "overviewAccount").element
        XCTAssertTrue(account.waitForExistence(timeout: 5))
        XCTAssertTrue(account.isEnabled)
        XCTAssertEqual(account.title.isEmpty ? account.label : account.title, "First cash")
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 5))
        XCTAssertTrue(text(balance).contains("15.00"))
        revokeGrant(in: window)
    }

    func testProposalsOfAnAgentProcessAreRejectedAndApprovedOnTheReviewPage() throws {
        continueAfterFailure = false
        let book = UUID().uuidString
        let app = XCUIApplication()
        let window = openBook(app, book: book)
        let token = makeEditGrant(in: window, app: app, edit: false)
        window.buttons["Done"].click()
        saveExpense(in: window, note: "77")
        window.staticTexts["Review"].click()
        let close = try handOff(token, book: book, marker: "PROPOSAL")
        defer { close() }
        let last = window.staticTexts["Remove it again"]
        XCTAssertTrue(last.waitForExistence(timeout: 120))
        for reason in ["Three lunches", "One taxi", "One coffee", "Remove an expense"] {
            XCTAssertTrue(window.staticTexts[reason].exists)
        }
        let approvals = window.buttons.matching(identifier: "reviewApprove")
        XCTAssertTrue(approvals.element(boundBy: 4).waitForExistence(timeout: 10))
        XCTAssertEqual(window.descendants(matching: .any).matching(identifier: "reviewRecord").count, 7)
        XCTAssertEqual(approvals.count, 5)
        attach(window, name: "Mac review with five proposals")
        window.buttons["Hide book"].click()
        XCTAssertTrue(window.buttons["Show book"].waitForExistence(timeout: 5))
        XCTAssertFalse(window.staticTexts["Three lunches"].exists)
        XCTAssertFalse(approvals.firstMatch.exists)
        window.buttons["Show book"].click()
        XCTAssertTrue(last.waitForExistence(timeout: 5))
        XCUIApplication(bundleIdentifier: "com.apple.finder").activate()
        XCTAssertFalse(last.waitForNonExistence(timeout: 3))
        XCTAssertTrue(approvals.firstMatch.exists)
        app.activate()
        XCTAssertTrue(last.exists)
        saveExpense(in: window, note: "78")
        window.staticTexts["Review"].click()
        XCTAssertTrue(last.waitForExistence(timeout: 5))
        XCTAssertEqual(approvals.count, 5)
        resolveProposals(in: window, approvals: approvals)
        revokeGrant(in: window)
        window.buttons["Done"].click()
        XCTAssertTrue(last.waitForExistence(timeout: 5))
        XCTAssertEqual(window.staticTexts.matching(identifier: "Rejected").count, 3)
        XCTAssertFalse(approvals.firstMatch.exists)
        XCTAssertFalse(window.buttons.matching(identifier: "reviewReject").firstMatch.exists)
        attach(window, name: "Mac review after each resolution and a revocation")
        window.staticTexts["Transactions"].click()
        for record in ["Lunch 1", "Lunch 2", "Lunch 3", "78"] {
            XCTAssertTrue(window.staticTexts[record].waitForExistence(timeout: 5))
        }
        for absent in ["77", "Taxi", "Coffee"] {
            XCTAssertFalse(window.staticTexts[absent].exists)
        }
    }
}

extension MacAgentAccessTests {
    private func saveExpense(in window: XCUIElement, note: String) {
        window.buttons["Add"].click()
        let amount = window.textFields["amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        amount.click()
        amount.typeText("7")
        let field = window.textFields["expenseNote"]
        field.click()
        field.typeText(note)
        window.buttons["saveEntry"].click()
        window.staticTexts["Transactions"].firstMatch.click()
        XCTAssertTrue(window.staticTexts[note].waitForExistence(timeout: 6))
    }

    private func resolveProposals(in window: XCUIElement, approvals: XCUIElementQuery) {
        window.buttons.matching(identifier: "reviewReject").element(boundBy: 1).click()
        XCTAssertTrue(window.staticTexts["Rejected"].waitForExistence(timeout: 5))
        XCTAssertEqual(approvals.count, 4)
        approvals.element(boundBy: 0).click()
        XCTAssertTrue(window.staticTexts["Approved"].waitForExistence(timeout: 10))
        XCTAssertEqual(approvals.count, 3)
        XCTAssertFalse(window.staticTexts["Outdated"].exists)
        approvals.element(boundBy: 1).click()
        XCTAssertTrue(window.staticTexts["Outdated"].waitForExistence(timeout: 10))
        XCTAssertEqual(approvals.count, 1)
    }

    private func selectBook(_ name: String, in window: XCUIElement) {
        let picker = window.popUpButtons["bookPicker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        picker.click()
        picker.menuItems[name].click()
        let selected = window.popUpButtons.matching(
            NSPredicate(format: "identifier == %@ AND value == %@ AND enabled == YES", "bookPicker", name))
        XCTAssertTrue(selected.firstMatch.waitForExistence(timeout: 10))
    }

    private func queueFault(_ action: String, book: String) throws {
        let pipe = FileManager.default.temporaryDirectory.appending(path: "agent-handoff-\(book)")
        let descriptor = open(pipe.path, O_RDONLY | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW)
        guard descriptor >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        defer { Darwin.close(descriptor) }
        print("VEYRANDI_REVIEW_QUEUE_\(action) book=\(book)")
        fflush(stdout)
        var input = pollfd(fd: descriptor, events: Int16(POLLIN), revents: 0)
        var ack: UInt8 = 0
        guard poll(&input, 1, 15_000) == 1, Darwin.read(descriptor, &ack, 1) == 1, ack == 1 else {
            throw POSIXError(.EIO)
        }
    }
}
