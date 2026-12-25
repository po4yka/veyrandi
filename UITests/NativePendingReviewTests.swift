import XCTest

@MainActor
final class NativePendingReviewTests: XCTestCase {
    func testRealFailedGoalSaveCanResumeReviewedCommandAfterRelaunch() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let store = UUID().uuidString, base = ShellLaunch.english + ["-native-test-store", store]
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Recovery backing", opening: "500"), store: store,
            ShellLaunch.english + ["-native-test-review-save-failure"])
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        chooseRootMoreItem("native.goal.new", in: app)
        let goal = app.textFields["native.goal.name"]
        XCTAssertTrue(goal.waitForExistence(timeout: shellTimeout)); goal.tap(); goal.typeText("Retained review 300")
        app.shellElement("native.goal.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let amount = app.textFields["native.goal.amount"]
        amount.tap(); amount.typeText("300")
        let ready = await waitForNativeAction(app.buttons["native.goal.save"], in: app)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.goal.save"].tap()
        assertGoalFailureInView(in: app)
        app.terminate(); app.launchArguments = base; app.launch()
        openRetainedReview(hidden: true, in: app)
        let masked = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@", "Retained review •••"))
        XCTAssertTrue(masked.firstMatch.waitForExistence(timeout: shellTimeout), "The hidden goal keeps its words.")
        let digits = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "300", "300"))
        XCTAssertEqual(digits.count, 0, "The hidden review shows no digit of the name or of the amount.")
        let hiddenRender = XCTAttachment(screenshot: app.screenshot())
        hiddenRender.name = "Hidden retained goal review"
        hiddenRender.lifetime = .keepAlways
        add(hiddenRender)
        app.terminate(); app.launchArguments = base; app.launch()
        openRetainedReview(hidden: false, in: app)
        XCTAssertTrue(app.shellElement("Retained review 300").waitForExistence(timeout: shellTimeout))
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

    private func openRetainedReview(hidden: Bool, in app: XCUIApplication) {
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let amounts = app.switches["shell.settings.amounts"]
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        setShellSwitch(amounts, to: hidden ? "1" : "0")
        let reviews = app.buttons["native.settings.reviews"]
        for _ in 0..<5 { guard !reviews.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(reviews.waitForExistence(timeout: shellTimeout)); reviews.tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.review."))
            .firstMatch
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout)); retained.tap()
    }
}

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
