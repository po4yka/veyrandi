import XCTest

@MainActor
final class NativeSubscriptionReviewTests: XCTestCase {
    func testNoAddsTheYearlyCostKeepsTheSubscriptionAndYesTakesItBack() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let open = app.buttons["native.subscription.review.open"]
        lifeReveal(open, in: app)
        XCTAssertTrue(open.waitForExistence(timeout: shellTimeout)); open.tap()

        let music = app.buttons.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND label == %@", "native.subscription.review.step.",
                "Music streaming")
        ).firstMatch
        let total = app.shellElement("native.subscription.couldSave.total")
        let actions = app.buttons["native.subscription.couldSave.actions"]
        XCTAssertTrue(music.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(music.value as? String, "Not answered")
        XCTAssertFalse(total.label.contains("119.88"), "No answer adds no cost.")
        XCTAssertFalse(actions.exists, "No subscription is unused yet.")
        XCTAssertTrue(app.staticTexts["The answer does not cancel the subscription."].exists)

        music.tap()
        await answer("no", in: app)
        XCTAssertTrue(waitForShell(music, property: "value", equals: "Not used"))
        XCTAssertTrue(total.label.contains("119.88"), "12 charges of EUR 9.99 are the possible saving of a year.")
        XCTAssertFalse(music.isSelected, "The next open question shows.")
        XCTAssertTrue(actions.waitForExistence(timeout: shellTimeout), "The row offers to pause or to cancel.")

        music.tap()
        XCTAssertEqual(pollUntil { app.buttons["native.subscription.usage.no"].isSelected }, .completed)
        await answer("yes", in: app)
        XCTAssertTrue(waitForShell(music, property: "value", equals: "In use"))
        XCTAssertFalse(total.label.contains("119.88"), "The changed answer takes the cost back.")
        XCTAssertTrue(actions.waitForNonExistence(timeout: shellTimeout))
        assertALaneOpensOnePage(in: app)
    }

    private func assertALaneOpensOnePage(in app: XCUIApplication) {
        let lanes = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.subscription.timeline."))
        let lane = lanes.firstMatch
        lifeReveal(lane, in: app)
        XCTAssertGreaterThan(lanes.count, 1, "The check needs two lanes in the row.")
        lane.tap()
        XCTAssertTrue(app.buttons["native.subscription.edit"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(
            app.shellElement("native.subscription.review").waitForExistence(timeout: shellTimeout),
            "A lane must open one page, so Back returns to the review.")
    }

    private func answer(_ choice: String, in app: XCUIApplication) async {
        let button = app.buttons["native.subscription.usage.\(choice)"]
        let ready = await waitForNativeAction(button, in: app)
        XCTAssertTrue(ready, "The answer \(choice) can be tapped.")
        button.tap()
    }
}
