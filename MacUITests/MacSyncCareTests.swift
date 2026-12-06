import AppKit
import XCTest

@MainActor
final class MacSyncCareTests: XCTestCase {
    private struct Language {
        let arguments: [String]
        let name: String
        let edit: String
        let paste: String
    }

    private static let english = Language(
        arguments: ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"], name: "EN", edit: "Edit", paste: "Paste")
    private static let russian = Language(
        arguments: ["-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"], name: "RU", edit: "Правка",
        paste: "Вставить")
    private let timeout: TimeInterval = 20

    func testRemovalKitUnconfirmedDevicesRecoveryKitAndStartAgainEnglish() { removal(Self.english) }

    func testRemovalKitUnconfirmedDevicesRecoveryKitAndStartAgainRussian() { removal(Self.russian) }

    func testStoppedMacAnswersTheQuestionAndEntersTheKitCodeEnglish() { stopped(Self.english) }

    func testStoppedMacAnswersTheQuestionAndEntersTheKitCodeRussian() { stopped(Self.russian) }

    func testOtherCopyJoinsTheRemovalEnglish() { otherCopy(Self.english) }

    func testOtherCopyJoinsTheRemovalRussian() { otherCopy(Self.russian) }

    func testRefusedCopyNoticeAndEarlierCopiesEnglish() { refusedCopy(Self.english) }

    func testRefusedCopyNoticeAndEarlierCopiesRussian() { refusedCopy(Self.russian) }

    private func removal(_ language: Language) {
        let app = openSync("remover", language)
        let remove = app.buttons["mac.sync.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: timeout))
        remove.click()
        let devices = app.descendants(matching: .any).matching(identifier: "mac.sync.removal.device")
        XCTAssertTrue(devices.firstMatch.waitForExistence(timeout: timeout))
        XCTAssertEqual(devices.count, 3)
        XCTAssertTrue(element("mac.sync.removal.limits", in: app).exists)
        assertSyncIDs(in: app, atLeast: 3)
        capture(app, "\(language.name) Mac removal list and limits")
        devices.firstMatch.click()
        app.buttons["mac.sync.removal.next"].click()
        confirmKit(in: app, language)
        capture(app, "\(language.name) Mac removal result")
        app.buttons["mac.sync.removal.done"].click()
        XCTAssertTrue(element("mac.sync.unconfirmed", in: app).waitForExistence(timeout: timeout))
        assertSyncIDs(in: app, atLeast: 1)
        capture(app, "\(language.name) Mac devices that did not confirm")

        app.buttons["mac.sync.showKit"].click()
        let kitCode = element("mac.sync.kitCode", in: app)
        XCTAssertTrue(kitCode.waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac kit code in Show recovery kit")
        paste(text(of: app.staticTexts["mac.sync.kit"]).suffix(6), into: app.secureTextFields["mac.sync.kitCheck"],
            in: app, language)
        app.buttons["mac.sync.kitDone"].click()

        app.buttons["mac.sync.disable"].click()
        app.buttons["mac.sync.disable.confirm"].click()
        let startAgain = app.buttons["mac.sync.startAgain"]
        XCTAssertTrue(startAgain.waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac start again on this Mac")
        startAgain.click()
        let confirm = app.buttons["mac.sync.startAgain.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac start again confirmation")
        confirm.click()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: timeout))
    }

    private func stopped(_ language: Language) {
        let app = openSync("bystander", language)
        let code = NSPasteboard.general.string(forType: .string) ?? ""
        XCTAssertFalse(code.isEmpty)
        answerYes(in: app, language)
        let field = app.secureTextFields["mac.sync.entryText"]
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        paste("2222-2222", into: field, in: app, language)
        app.buttons["mac.sync.entryConfirm"].click()
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac wrong kit code")
        paste(Substring(code), into: field, in: app, language)
        capture(app, "\(language.name) Mac enter a new kit or kit code")
        app.buttons["mac.sync.entryConfirm"].click()
        XCTAssertTrue(app.buttons["mac.sync.question.yes"].waitForNonExistence(timeout: timeout))
        capture(app, "\(language.name) Mac after the kit code")
    }

    private func otherCopy(_ language: Language) {
        let app = openSync("twoCopies", language)
        let code = NSPasteboard.general.string(forType: .string) ?? ""
        answerYes(in: app, language)
        let field = app.secureTextFields["mac.sync.entryText"]
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        paste(Substring(code), into: field, in: app, language)
        app.buttons["mac.sync.entryConfirm"].click()
        XCTAssertTrue(element("mac.sync.otherCopy", in: app).waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac another copy in iCloud")
        app.buttons["mac.sync.otherCopy.yes"].click()
        let join = app.buttons["mac.sync.joining.remove"]
        XCTAssertTrue(join.waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac joining removal")
        join.click()
        let next = app.buttons["mac.sync.removal.next"]
        XCTAssertTrue(next.waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac joining removal list")
        next.click()
        confirmKit(in: app, language)
        capture(app, "\(language.name) Mac joining removal result")
        app.buttons["mac.sync.removal.done"].click()
        XCTAssertFalse(element("mac.sync.otherCopy", in: app).exists)
    }

    private func refusedCopy(_ language: Language) {
        let app = openSync("twoCopies", language)
        let code = NSPasteboard.general.string(forType: .string) ?? ""
        answerYes(in: app, language)
        let field = app.secureTextFields["mac.sync.entryText"]
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        paste(Substring(code), into: field, in: app, language)
        app.buttons["mac.sync.entryConfirm"].click()
        let refuse = app.buttons["mac.sync.otherCopy.no"]
        XCTAssertTrue(refuse.waitForExistence(timeout: timeout))
        refuse.click()
        XCTAssertTrue(element("mac.sync.notice", in: app).waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac notice after a refused copy")
        let write = app.buttons["mac.sync.writeKeyRecords"]
        write.click()
        XCTAssertTrue(write.waitForNonExistence(timeout: timeout))
        let delete = app.buttons["mac.sync.deleteEarlier"]
        XCTAssertTrue(delete.waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac earlier copies")
        delete.click()
        let confirmDelete = app.buttons["mac.sync.deleteEarlier.confirm"]
        XCTAssertTrue(confirmDelete.waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac delete the earlier copies")
        confirmDelete.click()
        XCTAssertTrue(delete.waitForNonExistence(timeout: timeout))
    }

    private func openSync(_ stage: String, _ language: Language) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["VEYRANDI_MAC_TEST_BOOK"] = UUID().uuidString
        app.launchEnvironment["VEYRANDI_TEST_SYNC_CARE"] = stage
        app.launchArguments = language.arguments + ["-ApplePersistenceIgnoreState", "YES"]
        app.launch()
        app.activate()
        let sync = app.buttons["mac.sync.open"]
        XCTAssertTrue(sync.waitForExistence(timeout: timeout))
        sync.click()
        return app
    }

    private func answerYes(in app: XCUIApplication, _ language: Language) {
        let yes = app.buttons["mac.sync.question.yes"]
        XCTAssertTrue(yes.waitForExistence(timeout: timeout))
        capture(app, "\(language.name) Mac question")
        yes.click()
    }

    private func confirmKit(in app: XCUIApplication, _ language: Language) {
        let kit = app.staticTexts["mac.sync.removal.kit"]
        XCTAssertTrue(kit.waitForExistence(timeout: timeout))
        XCTAssertTrue(element("mac.sync.removal.kitCode", in: app).exists)
        capture(app, "\(language.name) Mac new kit and kit code")
        paste(text(of: kit).suffix(6), into: app.secureTextFields["mac.sync.removal.check"], in: app, language)
        app.buttons["mac.sync.removal.confirm"].click()
        XCTAssertTrue(element("mac.sync.removal.doneCode", in: app).waitForExistence(timeout: timeout))
    }

    private func paste(_ value: Substring, into field: XCUIElement, in app: XCUIApplication, _ language: Language) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(String(value), forType: .string)
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        field.click()
        app.menuBars.menuBarItems[language.edit].click()
        app.menuItems[language.paste].click()
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func text(of element: XCUIElement) -> String { element.value as? String ?? element.label }

    private func assertSyncIDs(in app: XCUIApplication, atLeast count: Int) {
        let pattern = "^[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$"
        let ids = app.staticTexts.matching(
            NSPredicate(format: "value MATCHES %@ OR label MATCHES %@", pattern, pattern))
        XCTAssertGreaterThanOrEqual(ids.count, count)
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
