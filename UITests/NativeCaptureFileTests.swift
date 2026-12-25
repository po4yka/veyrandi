import Foundation
import XCTest

extension NativeEntryTests {
    private func openFile(_ name: String) async -> XCUIApplication {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        let method = app.shellElement("native.entry.capture.document")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        let choose = app.buttons["native.capture.file.choose"]
        XCTAssertTrue(choose.waitForExistence(timeout: shellTimeout))
        choose.tap()
        pickDocument(name, in: app)
        return app
    }

    func testAStatementFileGivesOneDraftForEachRow() async {
        let app = await openFile("statement")
        let summary = app.shellElement("native.capture.summary")
        XCTAssertTrue(summary.waitForExistence(timeout: shellTimeout), "The statement is read on this device.")
        chooseCaptureAccount(app)
        XCTAssertEqual(app.buttons["native.capture.save"].value as? String, "Selected 3 of 3")
        capture(app, name: "Native File statement rows EN")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 3 records"].waitForExistence(timeout: shellTimeout))
    }

    func testABankTableOpensTheImportAndKeepsEachRow() async {
        let app = await openFile("mixed-bank")
        let account = app.shellElement("native.import.target")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout), "The table opens in the bank import.")
        account.tap()
        let source = app.buttons["Entry source, EUR"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        source.tap()
        capture(app, name: "Native File bank table account question EN")
        let next = app.buttons["native.import.next"]
        repeatAction(6, while: !next.isHittable) { app.swipeUp() }
        XCTAssertTrue(next.label.contains("3"), "The expense, the refund and the salary are ready: \(next.label)")
        next.tap()
        let commit = app.buttons["native.import.commit"]
        XCTAssertTrue(commit.waitForExistence(timeout: shellTimeout))
        commit.tap()
        XCTAssertTrue(app.shellElement("native.import.done").waitForExistence(timeout: shellTimeout))
        capture(app, name: "Native File bank table result EN")
    }

    func testAnInvoiceFileSavesAsAPlannedPayment() async {
        let app = await openFile("invoice")
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
        chooseCaptureAccount(app)
        XCTAssertEqual(app.buttons["native.capture.save"].value as? String, "Selected 0 of 1", "An invoice waits.")
        XCTAssertTrue(app.buttons["native.capture.recordInvoice"].exists, "Record as paid is the other answer.")
        app.buttons["native.capture.planCard"].tap()
        XCTAssertEqual(app.buttons["native.capture.save"].value as? String, "Selected 1 of 1")
        capture(app, name: "Native File invoice planned EN")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 1 planned payment"].waitForExistence(timeout: shellTimeout))
    }

    func testABankFileRepeatColumnCreatesTheTickedRepeatingPayment() async {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        selectShellRoot(.transactions, in: app)
        chooseRootMoreItem("native.transactions.import", in: app)
        let choose = app.buttons["native.import.choose"]
        XCTAssertTrue(choose.waitForExistence(timeout: shellTimeout))
        choose.tap()
        pickDocument("repeat-bank", in: app)
        let column = app.buttons["native.import.column.repeat"]
        XCTAssertTrue(column.waitForExistence(timeout: shellTimeout), "The map step opens.")
        XCTAssertTrue(column.label.contains("Repeat"), "The Repeat header maps to the Repeat column: \(column.label)")
        capture(app, name: "Native bank import Repeat column EN")
        let next = app.buttons["native.import.next"]
        for _ in 0..<6 {
            guard !next.isHittable else { break }
            app.swipeUp()
        }
        next.tap()
        let tick = app.switches["native.import.repeat.row 1"]
        XCTAssertTrue(tick.waitForExistence(timeout: shellTimeout), "Landlord monthly is a proposal.")
        XCTAssertEqual(tick.value as? String, "0", "A proposal is off by default.")
        XCTAssertFalse(app.switches["native.import.repeat.row 2"].exists, "An unknown word makes no proposal.")
        setShellSwitch(tick, to: "1")
        let unknown = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Repeat not recognised")).firstMatch
        for _ in 0..<4 {
            guard !unknown.exists else { break }
            app.swipeUp()
        }
        XCTAssertTrue(unknown.exists, "The Cafe row says that its repeat word is not known.")
        capture(app, name: "Native bank import repeating payments review EN")
        let commit = app.buttons["native.import.commit"]
        for _ in 0..<4 {
            guard !commit.isHittable else { break }
            app.swipeDown()
        }
        commit.tap()
        XCTAssertTrue(app.shellElement("native.import.done").waitForExistence(timeout: shellTimeout))
        capture(app, name: "Native bank import repeating payments result EN")
        XCTAssertTrue(app.staticTexts["Landlord"].exists, "The result lists the new repeating payment.")
        XCTAssertTrue(app.staticTexts["Monthly"].exists)
    }
}

@MainActor
extension XCTestCase {
    func pickDocument(_ name: String, in app: XCUIApplication) {
        let file = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", name))
            .firstMatch
        if !file.waitForExistence(timeout: 5) {
            let browse = app.buttons.matching(NSPredicate(format: "label == %@", "Browse")).firstMatch
            if browse.waitForExistence(timeout: shellTimeout) { browse.tap() }
            let local = app.descendants(matching: .any).matching(
                NSPredicate(format: "label IN %@", ["On My iPhone", "On My iPad"])
            ).firstMatch
            if local.waitForExistence(timeout: shellTimeout) { local.tap() }
        }
        XCTAssertTrue(file.waitForExistence(timeout: shellTimeout * 3), "On My iPhone lists \(name).")
        file.tap()
    }
}
