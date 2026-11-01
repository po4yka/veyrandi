import XCTest

@MainActor
final class NativeRecordMetadataTests: XCTestCase {
    func testReviewedPayeeNoteAndExclusionRetainMoneyAfterRelaunch() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Metadata source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap(); app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.account").tap(); app.buttons["Metadata source · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap(); amount.typeText("12.50")
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let entryReady = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(entryReady); guard entryReady else { return }
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        app.shellRootControl(.transactions).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let edit = app.buttons["native.transaction.metadata"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout)); guard edit.exists else { return }
        edit.tap()
        app.shellElement("native.recordMetadata.payeeChoice").tap(); app.buttons["New payee"].tap()
        let payee = app.textFields["native.recordMetadata.payee"]
        XCTAssertTrue(payee.waitForExistence(timeout: shellTimeout)); payee.tap(); payee.typeText("Reviewed shop")
        let note = app.textFields["native.recordMetadata.note"]
        note.tap(); note.typeText("Reviewed context")
        guard await completeSyntheticNativeInput(in: app, identifier: "native.recordMetadata.inputDone") else {
            return
        }
        XCTAssertEqual(note.value as? String, "Reviewed context")
        XCTAssertEqual(payee.value as? String, "Reviewed shop")
        XCTAssertTrue(note.exists); XCTAssertTrue(app.buttons["native.recordMetadata.review"].exists)
        XCTAssertFalse(app.shellElement("native.recordMetadata.reviewed").exists)
        XCTAssertFalse(app.shellElement("native.recordMetadata.saved").exists)
        let beforeToggle = XCTAttachment(screenshot: app.screenshot())
        beforeToggle.name = "Record context native switch before interaction EN"
        beforeToggle.lifetime = .keepAlways; add(beforeToggle)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Record context native switch hierarchy"; hierarchy.lifetime = .keepAlways; add(hierarchy)
        let excluded = app.switches["native.recordMetadata.excluded"]
        XCTAssertEqual(excluded.value as? String, "0")
        excluded.switches.firstMatch.tap()
        XCTAssertEqual(excluded.value as? String, "1")
        app.buttons["native.recordMetadata.review"].tap()
        XCTAssertTrue(app.shellElement("native.recordMetadata.reviewed").waitForExistence(timeout: shellTimeout))
        app.buttons["native.recordMetadata.save"].tap()
        XCTAssertTrue(app.shellElement("native.recordMetadata.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.recordMetadata.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let retained = app.shellElement("native.transaction.counterparty")
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("Reviewed shop"))
        let inclusion = app.shellElement("native.transaction.reportInclusion")
        XCTAssertTrue(inclusion.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(inclusion.label.contains("Excluded from reports"))
        XCTAssertTrue(app.shellElement("native.transaction.summary").label.contains("Reviewed context"))
        app.shellRootControl(.overview).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("487.50"))
    }
}
