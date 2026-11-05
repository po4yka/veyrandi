import XCTest

@MainActor
final class NativeDataDeletionTests: XCTestCase {
    func testCurrentLocalBookHasAnExplicitScopedDeletionRoute() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        guard await openDeletionReview(app) else { return }
        let confirmation = app.buttons["native.data.delete.requestConfirmation"]
        for _ in 0..<5 where !confirmation.exists || !confirmation.isHittable { app.swipeUp() }
        XCTAssertTrue(confirmation.waitForExistence(timeout: shellTimeout))
        confirmation.tap()
        let confirm = app.buttons["native.data.delete.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.data.delete.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("shell.toolbar.avatar").exists)
        XCTAssertTrue(app.shellElement("native.data.delete.cleanupComplete").exists)
        let result = XCTAttachment(screenshot: app.screenshot())
        result.name = "Actual synthetic local deletion receipt"
        result.lifetime = .keepAlways
        add(result)
        app.buttons["native.data.delete.continue"].tap()
        XCTAssertTrue(app.shellElement("native.localBooks.name").waitForExistence(timeout: shellTimeout))
        assertEmptyRegistrySurvivesRelaunch(app)
    }

    /// The synthetic cloud loses the response of the first delete request, so the result starts as unknown.
    func testICloudCopyDeletionStatesTheLimitAndResolvesAnUnknownResult() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-icloud-deletion"])
        guard await openDeletionReview(app) else { return }
        // Sync is off in a fresh store, so the choice starts off and states what stays.
        let toggle = app.switches["native.data.delete.icloud"]
        for _ in 0..<5 where !toggle.exists || !toggle.isHittable { app.swipeUp() }
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.data.delete.icloud.kept").exists)
        toggle.switches.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.data.delete.icloud.limit").waitForExistence(timeout: shellTimeout))
        let scope = XCTAttachment(screenshot: app.screenshot())
        scope.name = "iCloud scope and other-device limit before confirmation"
        scope.lifetime = .keepAlways
        add(scope)
        let confirmation = app.buttons["native.data.delete.requestConfirmation"]
        for _ in 0..<5 where !confirmation.exists || !confirmation.isHittable { app.swipeDown() }
        confirmation.tap()
        let confirm = app.buttons["native.data.delete.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Delete this space here and in iCloud?"].exists)
        XCTAssertTrue(app.staticTexts["Other devices keep their own copy until you delete it on each one."].exists)
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.data.delete.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.data.delete.icloud.unknown").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.data.delete.otherDevices").exists)
        XCTAssertFalse(app.buttons["native.data.delete.icloud.retry"].exists)
        let unknown = XCTAttachment(screenshot: app.screenshot())
        unknown.name = "Per-copy result with an unknown iCloud outcome"
        unknown.lifetime = .keepAlways
        add(unknown)
        // The unsettled copy stays visible with its original check after Continue, also with no space left.
        app.buttons["native.data.delete.continue"].tap()
        XCTAssertTrue(app.shellElement("native.localBooks.name").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.data.delete.icloud.unknown").waitForExistence(timeout: shellTimeout))
        app.buttons["native.data.delete.icloud.check"].tap()
        XCTAssertTrue(app.shellElement("native.data.delete.icloud.confirmed").waitForExistence(timeout: shellTimeout))
        let confirmed = XCTAttachment(screenshot: app.screenshot())
        confirmed.name = "Per-copy result after the iCloud check"
        confirmed.lifetime = .keepAlways
        add(confirmed)
    }

    private func openDeletionReview(_ app: XCUIApplication) async -> Bool {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Deletion source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return false }
        opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        guard ready else { return false }
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("€500.00"))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let existingData = app.buttons["native.settings.data"]
        for _ in 0..<5 where !existingData.isHittable { app.swipeUp() }
        XCTAssertTrue(existingData.waitForExistence(timeout: shellTimeout))
        let deletion = app.buttons["native.data.delete.open"]
        for _ in 0..<5 where !deletion.isHittable { app.swipeDown() }
        XCTAssertTrue(deletion.waitForExistence(timeout: shellTimeout))
        deletion.tap()
        let review = app.buttons["native.data.delete.review"]
        XCTAssertTrue(review.waitForExistence(timeout: shellTimeout))
        review.tap()
        XCTAssertTrue(app.shellElement("native.data.delete.scope").waitForExistence(timeout: shellTimeout))
        return true
    }
    private func assertEmptyRegistrySurvivesRelaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launch()
        XCTAssertTrue(app.shellElement("native.localBooks.name").waitForExistence(timeout: shellTimeout))
        let account = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.account.")
        ).firstMatch
        XCTAssertFalse(account.exists)

    }
}
