import Foundation
import XCTest

/// File import with the system document picker. The test run puts synthetic files in On My iPhone first.
extension NativeEntryTests {
    private func openFile(_ name: String) async -> XCUIApplication {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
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
        XCTAssertTrue(summary.waitForExistence(timeout: shellTimeout), "The statement is read on this iPhone.")
        XCTAssertEqual(app.shellElement("native.capture.selected").label, "Selected 3 of 3")
        capture(app, name: "Native File statement rows EN")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 3 records"].waitForExistence(timeout: shellTimeout))
    }

    func testAnInvoiceFileSavesAsAPlannedPayment() async {
        let app = await openFile("invoice")
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.shellElement("native.capture.selected").label, "Selected 0 of 1", "An invoice waits.")
        XCTAssertTrue(app.buttons["native.capture.recordInvoice"].exists, "Record as paid is the other answer.")
        app.buttons["native.capture.planCard"].tap()
        XCTAssertEqual(app.shellElement("native.capture.selected").label, "Selected 1 of 1")
        capture(app, name: "Native File invoice planned EN")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 1 planned payment"].waitForExistence(timeout: shellTimeout))
    }
}

extension XCTestCase {
    /// Opens a file in On My iPhone from the system document picker, which runs out of process.
    /// The picker opens where it was last, so each step runs only when the file is not listed yet.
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
        XCTAssertTrue(file.waitForExistence(timeout: shellTimeout), "On My iPhone lists \(name).")
        file.tap()
    }
}
