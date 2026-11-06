import XCTest

@MainActor
final class NativePendingReviewTests: XCTestCase {
    func testRealFailedGoalSaveCanResumeReviewedCommandAfterRelaunch() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(base + ["-native-test-review-save-failure"])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Recovery backing")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let setupReady = await waitForNativeAction(
            app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        lifeReveal(app.buttons["native.goal.new"], in: app)
        app.buttons["native.goal.new"].tap()
        let goal = app.textFields["native.goal.name"]
        XCTAssertTrue(goal.waitForExistence(timeout: shellTimeout)); goal.tap(); goal.typeText("Retained review")
        app.shellElement("native.goal.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let amount = app.textFields["native.goal.amount"]
        amount.tap(); amount.typeText("300")
        let ready = await waitForNativeAction(app.buttons["native.goal.save"], in: app)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.goal.save"].tap()
        XCTAssertTrue(app.shellElement("native.goal.failure").waitForExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = base; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let reviews = app.buttons["native.settings.reviews"]
        for _ in 0..<5 where !reviews.isHittable { app.swipeUp() }
        XCTAssertTrue(reviews.waitForExistence(timeout: shellTimeout)); reviews.tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.review."))
            .firstMatch
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout)); retained.tap()
        XCTAssertTrue(app.shellElement("Retained review").exists)
        try await assertNativeRetainedReviewTitle(in: app, appearance: .light)
        let reviewRender = XCTAttachment(screenshot: app.screenshot())
        reviewRender.name = "Retained goal review after relaunch"
        reviewRender.lifetime = .keepAlways
        add(reviewRender)
        let confirm = app.buttons["native.review.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout)); confirm.tap()
        XCTAssertTrue(app.shellElement("native.review.saved").waitForExistence(timeout: shellTimeout))
        let acceptedRender = XCTAttachment(screenshot: app.screenshot())
        acceptedRender.name = "Exact retained goal command saved"
        acceptedRender.lifetime = .keepAlways
        add(acceptedRender)
        app.terminate(); app.launchArguments = base; app.launch()
        shellTabButton(.planning, in: app).tap()
        let goals = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row."))
        lifeReveal(goals.firstMatch, in: app)
        XCTAssertEqual(goals.count, 1); XCTAssertTrue(goals.firstMatch.label.contains("Retained review"))
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("500.00"))
    }
}

/// Requires the complete native navigation-title pixels, rather than its potentially untruncated AX label.
@MainActor
extension XCTestCase {
    func assertNativeRetainedReviewTitle(in app: XCUIApplication, appearance: XCUIDevice.Appearance) async throws {
        let expected = "Review unfinished changes"
        let titles = app.navigationBars.staticTexts.matching(NSPredicate(format: "label == %@", expected))
        XCTAssertTrue(titles.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(titles.count, 1, "The retained detail must expose one exact native title.")
        let title = titles.firstMatch
        let bars = app.navigationBars.containing(.staticText, identifier: expected)
        XCTAssertEqual(bars.count, 1, "The exact title must belong to one native navigation bar.")
        XCTAssertFalse(title.frame.isEmpty)
        XCTAssertTrue(bars.firstMatch.frame.contains(title.frame), "The entire title must fit inside its bar.")
        XCTAssertTrue(app.windows.firstMatch.frame.contains(title.frame), "The entire title must be on screen.")
        let ready = try await waitForShellCanvas(in: title, appearance: appearance)
        XCTAssertTrue(ready, "The actual title canvas must reach the requested appearance.")
        try assertRenderedShellText(
            title, iconFrame: nil, equals: expected, language: "en-US", appearance: appearance,
            viewport: bars.firstMatch.frame.intersection(app.windows.firstMatch.frame))
    }
}
