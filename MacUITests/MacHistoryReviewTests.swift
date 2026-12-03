import Darwin
import XCTest

@MainActor
final class MacHistoryReviewTests: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try XCTSkipUnless(
            ProcessInfo.processInfo.environment["VEYRANDI_PRIVATE_GRANT_TESTS"] == "1",
            "Run tools/test-mac.py to keep the grant out of test artifacts.")
    }

    func testThePersonApprovesAPartOfAnImportWithACorrectedCategory() throws {
        continueAfterFailure = false
        let book = UUID().uuidString
        let app = XCUIApplication()
        let window = openBook(app, book: book)
        let token = makeEditGrant(in: window, app: app, edit: false)
        window.buttons["Done"].click()
        window.staticTexts["Review"].click()
        let close = try handOff(token, book: book, marker: "HISTORY")
        defer { close() }
        let approve = window.buttons["historyApprove"]
        XCTAssertTrue(approve.waitForExistence(timeout: 120))
        let included = window.staticTexts["3 of 4"]
        XCTAssertTrue(included.waitForExistence(timeout: 10))
        for value in ["History import", "Bank 2025", "Phone", "Balance differs by", "No balance check", "Inferred"] {
            XCTAssertTrue(window.staticTexts[value].exists, value)
        }
        XCTAssertTrue(window.staticTexts["Card ****1111 Grocer"].exists)
        let digits = NSPredicate(format: "label CONTAINS '41111111'")
        XCTAssertFalse(window.staticTexts.containing(digits).firstMatch.exists)
        let duplicate = window.staticTexts["Possible duplicate of Bank 2025"]
        XCTAssertTrue(duplicate.exists)
        XCTAssertLessThan(duplicate.frame.minY, window.staticTexts["Rail"].frame.minY)
        let amount = window.staticTexts.containing(NSPredicate(format: "label CONTAINS '12.50'")).firstMatch
        XCTAssertTrue(amount.exists)
        shoot(window, name: "review")
        window.buttons["Hide book"].click()
        XCTAssertTrue(window.buttons["Show book"].waitForExistence(timeout: 5))
        for value in ["Grocer", "Bank 2025", "Card ****1111 Grocer", "3 of 4"] {
            XCTAssertFalse(window.staticTexts[value].exists, value)
        }
        XCTAssertFalse(amount.exists)
        XCTAssertFalse(approve.exists)
        window.buttons["Show book"].click()
        XCTAssertTrue(approve.waitForExistence(timeout: 5))
        window.checkBoxes.matching(identifier: "historySource").element(boundBy: 1).click()
        XCTAssertTrue(window.staticTexts["2 of 4"].waitForExistence(timeout: 10))
        shoot(window, name: "source-excluded")
        let category = window.popUpButtons.matching(identifier: "historyCategory").firstMatch
        category.click()
        category.menuItems["Travel"].click()
        XCTAssertTrue(window.staticTexts["Inferred"].waitForNonExistence(timeout: 10))
        approve.click()
        XCTAssertTrue(window.staticTexts["Approved"].waitForExistence(timeout: 10))
        XCTAssertFalse(approve.exists)
        try confirmHistory("APPROVED", book: book)
        window.staticTexts["Journal"].click()
        XCTAssertTrue(window.staticTexts["Grocer"].waitForExistence(timeout: 5))
        XCTAssertTrue(window.staticTexts["Rail"].exists)
        XCTAssertFalse(window.staticTexts["Cafe"].exists)
        revokeGrant(in: window)
    }

    func testAPersonRejectsAnImportInRussianAndTheAgentReadsIt() throws {
        continueAfterFailure = false
        let book = UUID().uuidString
        let app = XCUIApplication()
        let window = openBook(app, book: book)
        let token = makeEditGrant(in: window, app: app, edit: false)
        window.buttons["Done"].click()
        window.staticTexts["Review"].click()
        let close = try handOff(token, book: book, marker: "REJECT")
        defer { close() }
        XCTAssertTrue(window.buttons["historyReject"].waitForExistence(timeout: 120))
        let russian = relaunch(app, language: "ru")
        russian.staticTexts["Проверка"].click()
        let reject = russian.buttons["historyReject"]
        XCTAssertTrue(reject.waitForExistence(timeout: 10))
        let texts = ["Импорт истории", "Выписка", "Нет проверки баланса", "Возможный дубликат: Bank 2025", "3 из 4"]
        for value in texts {
            XCTAssertTrue(russian.staticTexts[value].exists, value)
        }
        shoot(russian, name: "review-ru")
        reject.click()
        XCTAssertTrue(russian.staticTexts["Отклонено"].waitForExistence(timeout: 10))
        XCTAssertFalse(reject.exists)
        try confirmHistory("REJECTED", book: book)
        let english = relaunch(app, language: "en")
        revokeGrant(in: english)
    }

    private func shoot(_ window: XCUIElement, name: String) {
        attach(window, name: name)
        let url = FileManager.default.temporaryDirectory.appending(path: "veyrandi-history-\(name).png")
        XCTAssertNoThrow(try window.screenshot().pngRepresentation.write(to: url))
        print("VEYRANDI_HISTORY_SHOT \(url.path)")
    }

    private func relaunch(_ app: XCUIApplication, language: String) -> XCUIElement {
        app.terminate()
        app.launchArguments = [
            "-AppleLanguages", "(\(language))", "-AppleLocale", language == "ru" ? "ru_RU" : "en_US",
            "-ApplePersistenceIgnoreState", "YES",
        ]
        app.launch()
        app.activate()
        let window = app.windows.firstMatch
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 12))
        return window
    }

    private func confirmHistory(_ state: String, book: String) throws {
        let pipe = FileManager.default.temporaryDirectory.appending(path: "agent-handoff-\(book)")
        let descriptor = open(pipe.path, O_RDONLY | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW)
        guard descriptor >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        defer { Darwin.close(descriptor) }
        print("VEYRANDI_HISTORY_\(state) book=\(book)")
        fflush(stdout)
        var input = pollfd(fd: descriptor, events: Int16(POLLIN), revents: 0)
        var ack: UInt8 = 0
        guard poll(&input, 1, 30_000) == 1, Darwin.read(descriptor, &ack, 1) == 1, ack == 1 else {
            throw POSIXError(.EIO)
        }
    }
}
