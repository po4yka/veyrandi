import XCTest

@MainActor
final class NativeDataDeletionTests: XCTestCase {
    func testCurrentLocalBookHasAnExplicitScopedDeletionRoute() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Deletion source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        guard ready else { return }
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
