import Foundation
import XCTest

/// Manual periodic reviews: Generate sends one run per period through Ask AI; the next tap opens that run.
extension NativeEntryTests {
    private func openReviews(_ app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        let reviews = app.buttons["native.ai.reviews"]
        for _ in 0..<6 where !reviews.isHittable { app.swipeUp() }
        reviews.tap()
        XCTAssertTrue(app.buttons["native.ai.review.new"].waitForExistence(timeout: shellTimeout))
    }

    private func reviewRow(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND identifier != %@", "native.ai.review.", "native.ai.review.new")
        ).firstMatch
    }

    func testAPeriodicReviewGeneratesOnceAPeriodAndSurvivesARelaunch() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-analysis", "ready"])
        await createFirstAccount(app)
        openReviews(app)
        app.buttons["native.ai.review.new"].tap()
        let name = app.textFields["native.ai.review.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(name.value as? String, "Monthly review")
        app.buttons["native.ai.review.save"].tap()
        let row = reviewRow(app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Monthly review") && row.label.contains("Monthly"), row.label)

        // Generate leaves Settings and sends the review question through Ask AI.
        row.tap()
        let generate = app.buttons["native.ai.review.generate"]
        XCTAssertTrue(generate.waitForExistence(timeout: shellTimeout))
        generate.tap()
        let sentence = app.staticTexts.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence.")
        ).firstMatch
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Review my finances for this month."].exists)

        // The same period now opens its run and sends nothing, also after a relaunch.
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        openReviews(app)
        XCTAssertTrue(reviewRow(app).waitForExistence(timeout: shellTimeout), "The review must survive a relaunch.")
        reviewRow(app).tap()
        let open = app.buttons["native.ai.review.open"]
        XCTAssertTrue(open.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.ai.review.generate"].exists)
        attachReviewScreen("Periodic review with its current run", app: app)
        open.tap()
        XCTAssertTrue(
            app.staticTexts["Review my finances for this month."].waitForExistence(timeout: shellTimeout),
            "Open must show the run of this period.")
    }

    func testAPausedReviewCannotGenerateAndADeletedReviewIsGone() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-analysis", "ready"])
        await createFirstAccount(app)
        openReviews(app)
        app.buttons["native.ai.review.new"].tap()
        let name = app.textFields["native.ai.review.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.press(forDuration: 1.0)
        if app.menuItems["Select All"].waitForExistence(timeout: 2) { app.menuItems["Select All"].tap() }
        name.typeText("Week check")
        app.buttons["Weekly"].tap()
        app.buttons["native.ai.review.save"].tap()
        let row = reviewRow(app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Week check") && row.label.contains("Weekly"), row.label)
        row.tap()
        let pause = app.buttons["native.ai.review.pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: shellTimeout))
        pause.tap()
        XCTAssertTrue(app.buttons["Resume reviews"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.ai.review.generate"].isEnabled, "A paused review cannot generate.")
        attachReviewScreen("Paused periodic review", app: app)
        app.buttons["native.ai.review.delete"].tap()
        let confirm = app.buttons.matching(identifier: "Delete review").element(boundBy: 1)
        if confirm.waitForExistence(timeout: shellTimeout) {
            confirm.tap()
        } else {
            app.sheets.buttons["Delete review"].tap()
        }
        XCTAssertTrue(app.buttons["native.ai.review.new"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(reviewRow(app).exists, "A deleted review must leave the list.")
    }

    private func attachReviewScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
