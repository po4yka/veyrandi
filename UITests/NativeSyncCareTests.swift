import XCTest

@MainActor
final class NativeSyncCareTests: XCTestCase {
    private struct Language {
        let arguments: [String]
        let name: String
        let turnOff: String
        let startAgain: String
        let delete: String
        let paste: String
        let wrongCode: String
    }

    private static let english = Language(
        arguments: ShellLaunch.english, name: "EN", turnOff: "Turn off", startAgain: "Start again",
        delete: "Delete", paste: "Paste",
        wrongCode: "This kit code does not match. Check it on the device that shows it and try again.")
    private static let russian = Language(
        arguments: ShellLaunch.russian, name: "RU", turnOff: "Выключить", startAgain: "Начать заново",
        delete: "Удалить", paste: "Вставить",
        wrongCode: "Код ключа не совпадает. Проверьте его на устройстве, которое его показывает, и повторите.")

    func testRemovalKitUnconfirmedDevicesRecoveryKitAndStartAgainEnglish() async {
        await removal(Self.english)
    }

    func testRemovalKitUnconfirmedDevicesRecoveryKitAndStartAgainRussian() async {
        await removal(Self.russian)
    }

    func testStoppedDeviceAnswersTheQuestionAndEntersTheKitCodeEnglish() async {
        await stopped(Self.english)
    }

    func testStoppedDeviceAnswersTheQuestionAndEntersTheKitCodeRussian() async {
        await stopped(Self.russian)
    }

    func testOtherCopyJoinsTheRemovalEnglish() async {
        await otherCopy(Self.english)
    }

    func testOtherCopyJoinsTheRemovalRussian() async {
        await otherCopy(Self.russian)
    }

    func testRefusedCopyNoticeAndEarlierCopiesEnglish() async {
        await refusedCopy(Self.english)
    }

    func testRefusedCopyNoticeAndEarlierCopiesRussian() async {
        await refusedCopy(Self.russian)
    }

    private func removal(_ language: Language) async {
        let app = await openSync("remover", language)
        let remove = app.buttons["native.sync.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: shellTimeout))
        showCoreControl(remove, in: app)
        remove.tap()
        let devices = app.switches.matching(identifier: "native.sync.removal.device")
        XCTAssertTrue(devices.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(devices.count, 3)
        assertSyncIDs(in: app, atLeast: 3)
        capture(app, "\(language.name) removal list")
        let limits = app.shellElement("native.sync.removal.limits")
        showCoreControl(limits, in: app)
        XCTAssertTrue(limits.exists)
        capture(app, "\(language.name) removal limits")
        showCoreControl(devices.firstMatch, in: app)
        let next = app.buttons["native.sync.removal.next"]
        for _ in 0..<3 where !next.isEnabled { devices.firstMatch.switches.firstMatch.tap() }
        XCTAssertTrue(next.isEnabled)
        next.tap()
        confirmKit(in: app)
        capture(app, "\(language.name) removal result")
        app.buttons["native.sync.removal.done"].tap()
        let unconfirmed = app.shellElement("native.sync.unconfirmed")
        showCoreControl(unconfirmed, in: app)
        XCTAssertTrue(unconfirmed.waitForExistence(timeout: shellTimeout))
        assertSyncIDs(in: app, atLeast: 1)
        capture(app, "\(language.name) devices that did not confirm")

        let showKit = app.buttons["native.sync.showKit"]
        showCoreControl(showKit, in: app, searchUpward: true)
        showKit.tap()
        let kitCode = app.shellElement("native.sync.kitCodeText")
        XCTAssertTrue(kitCode.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.sync.copyCheck").exists)
        capture(app, "\(language.name) kit code in Show recovery kit")
        let kit = app.staticTexts["native.sync.kit"].label
        let check = app.textFields["native.sync.kitCheck"]
        showCoreControl(check, in: app)
        check.tap()
        check.typeText(String(kit.suffix(6)))
        app.buttons["native.sync.kitDone"].tap()

        let disable = app.buttons["native.sync.disable"]
        showCoreControl(disable, in: app)
        disable.tap()
        app.buttons[language.turnOff].firstMatch.tap()
        let startAgain = app.buttons["native.sync.startAgain"]
        showCoreControl(startAgain, in: app)
        XCTAssertTrue(startAgain.waitForExistence(timeout: shellTimeout))
        capture(app, "\(language.name) start again on this device")
        startAgain.tap()
        let again = app.buttons[language.startAgain].firstMatch
        XCTAssertTrue(again.waitForExistence(timeout: shellTimeout))
        capture(app, "\(language.name) start again confirmation")
        again.tap()
        XCTAssertTrue(app.buttons["native.sync.enable"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.sync.care.failure").exists)
    }

    private func stopped(_ language: Language) async {
        let app = await openSync("bystander", language)
        answerYes(in: app)
        capture(app, "\(language.name) enter a new kit or kit code, empty")
        let field = app.textFields["native.sync.entryText"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText("ZZZZZ-ZZZZZ")
        app.buttons["native.sync.entryConfirm"].tap()
        XCTAssertTrue(app.staticTexts[language.wrongCode].waitForExistence(timeout: shellTimeout))
        capture(app, "\(language.name) wrong kit code")
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 11))
        paste(into: field, in: app, language)
        capture(app, "\(language.name) enter a new kit or kit code")
        app.buttons["native.sync.entryConfirm"].tap()
        let question = app.shellElement("native.sync.question")
        XCTAssertTrue(field.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(question.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.sync.care.failure").exists)
        capture(app, "\(language.name) after the kit code")
    }

    private func otherCopy(_ language: Language) async {
        let app = await openSync("twoCopies", language)
        answerYes(in: app)
        let field = app.textFields["native.sync.entryText"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        paste(into: field, in: app, language)
        app.buttons["native.sync.entryConfirm"].tap()
        let copy = app.shellElement("native.sync.otherCopy")
        showCoreControl(copy, in: app)
        XCTAssertTrue(copy.waitForExistence(timeout: shellTimeout))
        capture(app, "\(language.name) another copy in iCloud")
        app.buttons["native.sync.otherCopy.yes"].tap()
        let join = app.buttons["native.sync.joining.remove"]
        showCoreControl(join, in: app)
        XCTAssertTrue(join.waitForExistence(timeout: shellTimeout))
        capture(app, "\(language.name) joining removal")
        join.tap()
        XCTAssertTrue(app.buttons["native.sync.removal.next"].waitForExistence(timeout: shellTimeout))
        capture(app, "\(language.name) joining removal list")
        app.buttons["native.sync.removal.next"].tap()
        confirmKit(in: app)
        capture(app, "\(language.name) joining removal result")
        app.buttons["native.sync.removal.done"].tap()
        XCTAssertFalse(app.shellElement("native.sync.otherCopy").exists)
    }

    private func refusedCopy(_ language: Language) async {
        let app = await openSync("twoCopies", language)
        answerYes(in: app)
        let field = app.textFields["native.sync.entryText"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        paste(into: field, in: app, language)
        app.buttons["native.sync.entryConfirm"].tap()
        let refuse = app.buttons["native.sync.otherCopy.no"]
        showCoreControl(refuse, in: app)
        XCTAssertTrue(refuse.waitForExistence(timeout: shellTimeout))
        refuse.tap()
        let notice = app.shellElement("native.sync.notice")
        showCoreControl(notice, in: app)
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout))
        capture(app, "\(language.name) notice after a refused copy")
        let write = app.buttons["native.sync.writeKeyRecords"]
        showCoreControl(write, in: app)
        write.tap()
        XCTAssertTrue(write.waitForNonExistence(timeout: shellTimeout))
        deleteEarlierCopies(in: app, language)
    }

    private func openSync(_ stage: String, _ language: Language) async -> XCUIApplication {
        let app = await launchAcceptedShell(language.arguments + ["-native-test-sync-care", stage])
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("sync", in: app)
        return app
    }

    private func answerYes(in app: XCUIApplication) {
        let question = app.shellElement("native.sync.question")
        XCTAssertTrue(question.waitForExistence(timeout: shellTimeout))
        let yes = app.buttons["native.sync.question.yes"]
        showCoreControl(yes, in: app, searchUpward: true)
        capture(app, "question on the stopped device")
        yes.tap()
    }

    private func confirmKit(in app: XCUIApplication) {
        let kit = app.staticTexts["native.sync.removal.kit"]
        XCTAssertTrue(kit.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.sync.removal.kitCode").exists)
        capture(app, "new kit and kit code")
        let check = app.textFields["native.sync.removal.check"]
        showCoreControl(check, in: app)
        check.tap()
        check.typeText(String(kit.label.suffix(6)))
        app.buttons["native.sync.removal.confirm"].tap()
        XCTAssertTrue(app.shellElement("native.sync.removal.doneCode").waitForExistence(timeout: shellTimeout))
    }

    private func deleteEarlierCopies(in app: XCUIApplication, _ language: Language) {
        let delete = app.buttons["native.sync.deleteEarlier"]
        showCoreControl(delete, in: app)
        XCTAssertTrue(delete.waitForExistence(timeout: shellTimeout))
        capture(app, "\(language.name) earlier copies")
        delete.tap()
        let confirm = app.buttons[language.delete].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        capture(app, "\(language.name) delete the earlier copies")
        confirm.tap()
        XCTAssertTrue(delete.waitForNonExistence(timeout: shellTimeout))
    }

    private func paste(into field: XCUIElement, in app: XCUIApplication, _ language: Language) {
        let paste = app.menuItems[language.paste].firstMatch
        for _ in 0..<3 where !paste.exists {
            field.tap()
            field.tap()
            _ = paste.waitForExistence(timeout: 5)
        }
        XCTAssertTrue(paste.exists)
        paste.tap()
        XCTAssertFalse((field.value as? String ?? "").isEmpty)
    }

    private func assertSyncIDs(in app: XCUIApplication, atLeast count: Int) {
        let ids = app.staticTexts.matching(
            NSPredicate(format: "label MATCHES %@", "^[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$"))
        XCTAssertGreaterThanOrEqual(ids.count, count)
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
