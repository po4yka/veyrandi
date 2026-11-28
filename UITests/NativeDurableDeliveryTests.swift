import XCTest

@MainActor
final class NativeDurableDeliveryTests: XCTestCase {
    func testReviewedCSVIsSavedAndVerifiedByActualFileExporter() async {
        let app = launchPreparedShell(.deliveryCash, ShellLaunch.english)
        openData(in: app)
        app.buttons["native.data.csv.new"].tap()
        XCTAssertTrue(app.shellElement("native.data.backup.scope").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Delivery cash"].exists)
        let filename = app.shellElement("native.data.export.filename").label
        XCTAssertTrue(filename.hasSuffix(".csv"))
        let review = app.buttons["native.data.json.confirm"]
        reach(review, in: app)
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return }; review.tap()
        XCTAssertFalse(app.shellElement("native.data.backup.recoveryCode").exists)
        await saveOriginal(in: app)
        attach(app, named: "Actual reviewed CSV file saved and byte-verified")
    }

    func testOriginalEncryptedPreparationSurvivesRelaunchBeforeDelivery() async {
        let store = UUID().uuidString, args = ShellLaunch.english + ["-native-test-store", store]
        let app = launchPreparedShell(.deliveryCash, store: store, ShellLaunch.english)
        openData(in: app)
        app.buttons["native.data.backup.new"].tap()
        XCTAssertTrue(app.shellElement("native.data.backup.scope").waitForExistence(timeout: shellTimeout))
        let filename = app.shellElement("native.data.export.filename").label
        await showRecovery(in: app)
        let originalCode = app.shellElement("native.data.backup.recoveryCode").label
        let keep = app.buttons["Keep review for later"]
        reach(keep, in: app); keep.tap()
        let pending = originals(in: app)
        reach(pending.firstMatch, in: app)
        XCTAssertTrue(pending.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(pending.count, 1)
        let originalID = pending.firstMatch.identifier
        XCTAssertTrue(pending.firstMatch.label.contains(filename))
        app.terminate(); app.launchArguments = args; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openData(in: app)
        let retained = app.buttons[originalID]
        reach(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(originals(in: app).count, 1)
        XCTAssertTrue(retained.label.contains(filename))
        reach(retained, in: app); retained.tap()
        XCTAssertTrue(app.shellElement("native.data.backup.scope").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.shellElement("native.data.export.filename").label, filename)
        await showRecovery(in: app)
        XCTAssertEqual(app.shellElement("native.data.backup.recoveryCode").label, originalCode)
        let kept = app.shellElement("native.data.backup.codeKept")
        reach(kept, in: app); setShellSwitch(kept, to: "1")
        let confirm = app.buttons["native.data.backup.recovery.confirm"]
        reach(confirm, in: app)
        let ready = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(ready); guard ready else { return }; confirm.tap()
        await saveOriginal(in: app)
        attach(app, named: "Relaunched original encrypted preparation saved and verified")
    }

    private func originals(in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.data.export.resume."))
    }
    private func showRecovery(in app: XCUIApplication) async {
        let review = app.buttons["native.data.backup.confirm"]
        reach(review, in: app)
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return }; review.tap()
        XCTAssertTrue(app.shellElement("native.data.backup.recoveryCode").waitForExistence(timeout: shellTimeout))
    }
    private func openData(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let data = app.buttons["native.settings.data"]
        reach(data, in: app); data.tap()
        XCTAssertTrue(app.buttons["native.data.backup.new"].waitForExistence(timeout: shellTimeout))
    }
    private func saveOriginal(in app: XCUIApplication) async {
        let save = app.buttons["native.data.export.save"]
        reach(save, in: app)
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        let systemSave = app.buttons["Save"].firstMatch
        XCTAssertTrue(systemSave.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["On My iPhone"].firstMatch.exists)
        let presented = await waitForNativeAction(systemSave, in: app)
        XCTAssertTrue(presented); guard presented else { return }; systemSave.tap()
        XCTAssertTrue(app.shellElement("native.data.export.verified").waitForExistence(timeout: shellTimeout))
    }
    private func reach(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 { guard !element.exists || !element.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(element.exists); XCTAssertTrue(element.isHittable)
    }
    private func attach(_ app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name; screenshot.lifetime = .keepAlways; add(screenshot)
    }
}
