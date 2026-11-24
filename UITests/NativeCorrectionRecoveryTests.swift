import XCTest

@MainActor
final class NativeCorrectionRecoveryTests: XCTestCase {
    func testDiscardFailedAccountCorrectionRemovesTheExactUnfinishedIntent() async {
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(base + ["-native-test-review-save-failure"])
        await setup(app)
        shellTabButton(.capital, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        // Capital has no row below its title, so on a short phone the first account rests behind the tab bar.
        guard positionNativeRootControl(account, root: .capital, in: app, towardEndWhenAbsent: true) else { return }
        account.tap()
        app.buttons["native.account.edit"].tap()
        let amount = app.textFields["native.accountCorrection.opening"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap(); amount.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); amount.typeText("400")
        app.buttons["native.accountCorrection.inputDone"].tap()
        app.buttons["native.accountCorrection.save"].tap()
        XCTAssertTrue(
            app.staticTexts[
                "Check the account fields and current source. Your entries remain available."
            ].waitForExistence(timeout: shellTimeout))
        capture(app, name: "Failed actual account correction before confirmed discard")
        app.buttons["Cancel"].tap(); app.buttons["Discard changes"].tap()
        let dismissed = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated {
                    !amount.exists && app.buttons["native.account.edit"].isHittable
                }
            }, object: nil)
        let cancellationFinished = await XCTWaiter.fulfillment(of: [dismissed], timeout: shellTimeout)
        XCTAssertEqual(cancellationFinished, .completed)
        guard cancellationFinished == .completed else { return }
        app.terminate(); app.launchArguments = base; app.launch()
        await assertNoUnfinishedIntent(app)
    }

    func testKeepEditingFailedRecordContextThenDiscardDoesNotReviveTheOldIntent() async {
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(base)
        await setup(app)
        app.shellElement("shell.toolbar.add").tap(); app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.account").tap(); app.buttons["Intent cash · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap(); amount.typeText("12.50")
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(ready); guard ready else { return }; app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        app.terminate(); app.launchArguments = base + ["-native-test-review-save-failure"]; app.launch()
        shellTabButton(.transactions, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        app.buttons["native.transaction.metadata"].tap()
        let note = app.textFields["native.recordMetadata.note"]
        XCTAssertTrue(note.waitForExistence(timeout: shellTimeout)); note.tap(); note.typeText("Discarded correction")
        guard await completeSyntheticNativeInput(in: app, identifier: "native.recordMetadata.inputDone") else {
            return
        }
        XCTAssertEqual(note.value as? String, "Discarded correction")
        XCTAssertTrue(note.exists); XCTAssertTrue(app.buttons["native.recordMetadata.review"].exists)
        XCTAssertFalse(app.shellElement("native.recordMetadata.reviewed").exists)
        XCTAssertFalse(app.shellElement("native.recordMetadata.saved").exists)
        app.buttons["native.recordMetadata.review"].tap()
        XCTAssertTrue(app.shellElement("native.recordMetadata.reviewed").waitForExistence(timeout: shellTimeout))
        app.buttons["native.recordMetadata.save"].tap()
        XCTAssertTrue(
            app.staticTexts["Check the current record and payee. Your entries are kept."]
                .waitForExistence(timeout: shellTimeout))
        capture(app, name: "Failed actual metadata correction before Keep editing")
        app.buttons["Keep editing"].tap()
        XCTAssertTrue(note.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(note.value as? String == "Discarded correction")
        app.buttons["Cancel"].tap(); app.buttons["Discard changes"].tap()
        app.terminate(); app.launchArguments = base; app.launch()
        await assertNoUnfinishedIntent(app)
    }

    private func setup(_ app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Intent cash")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }; app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }
    private func assertNoUnfinishedIntent(_ app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let reviews = app.buttons["native.settings.reviews"]
        for _ in 0..<5 where !reviews.exists || !reviews.isHittable { app.swipeUp() }
        XCTAssertTrue(reviews.waitForExistence(timeout: shellTimeout)); reviews.tap()
        XCTAssertTrue(app.staticTexts["No unfinished changes"].waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.review.")).count, 0)
        capture(app, name: "No discarded correction can be executed after relaunch")
    }
    private func capture(_ app: XCUIApplication, name: String) {
        let image = XCTAttachment(screenshot: app.screenshot()); image.name = name; image.lifetime = .keepAlways
        add(image)
        let text = XCTAttachment(string: app.debugDescription); text.name = name + " accessibility"
        text.lifetime = .keepAlways; add(text)
    }
}
