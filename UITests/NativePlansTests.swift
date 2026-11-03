import XCTest

/// Plans on the example store: a purchase plan and an expense plan, the views, search, a status filter with its
/// empty state, and the wishlist states of the purchase plan up to Bought with a confirmed record.
@MainActor
final class NativePlansTests: XCTestCase {
    func testPlansViewsSearchFilterAndWishlistBought() {
        let app = launchLifeExample()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        XCTAssertTrue(app.shellElement("native.plans.empty").waitForExistence(timeout: shellTimeout))

        createPlan("Road bike", estimate: "900", button: "native.plans.new.purchase", in: app)
        createPlan("Moving day", estimate: "300", button: "native.plans.new.expense", in: app)
        let bike = lifeRow("native.plans.row.", containing: "Road bike", in: app)
        let moving = lifeRow("native.plans.row.", containing: "Moving day", in: app)
        XCTAssertTrue(bike.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(moving.waitForExistence(timeout: shellTimeout))
        lifeWaitLabel(app.shellElement("native.plans.summary"), contains: "2 plans", "The summary counts both plans.")
        lifeWaitLabel(
            app.shellElement("native.plans.summary"), contains: "€1,200.00", "The summary adds both estimates.")

        let views = app.segmentedControls["native.plans.view"]
        XCTAssertTrue(views.waitForExistence(timeout: shellTimeout))
        views.buttons["Purchases"].tap()
        XCTAssertTrue(moving.waitForNonExistence(timeout: shellTimeout), "Purchases hides the expense plan.")
        XCTAssertTrue(bike.exists, "Purchases shows the purchase plan.")
        views.buttons["Expenses"].tap()
        XCTAssertTrue(bike.waitForNonExistence(timeout: shellTimeout), "Expenses hides the purchase plan.")
        XCTAssertTrue(moving.waitForExistence(timeout: shellTimeout), "Expenses shows the expense plan.")
        views.buttons["All plans"].tap()
        XCTAssertTrue(bike.waitForExistence(timeout: shellTimeout))
        lifeRetain("Plans with two plans", in: app)

        let search = app.searchFields.firstMatch
        if !search.exists { app.swipeDown() }
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout), "Plans must offer Search.")
        search.tap()
        search.typeText("bike\n")
        XCTAssertTrue(moving.waitForNonExistence(timeout: shellTimeout), "Search hides the plan that does not match.")
        XCTAssertTrue(bike.exists, "Search keeps the matching plan.")

        lifeTap(app.buttons["native.plans.filters"], in: app)
        lifeChoose(
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Plan status")).firstMatch,
            option: NSPredicate(format: "label == %@", "Completed"), in: app)
        lifeTap(app.buttons["native.plans.filters.apply"], in: app, inSheet: true)
        let empty = app.shellElement("native.plans.empty.filtered")
        XCTAssertTrue(empty.waitForExistence(timeout: shellTimeout), "No plan is completed.")
        XCTAssertTrue(empty.label.contains("No matching plans"), empty.label)
        let clear = app.buttons["native.plans.clear"]
        XCTAssertTrue(clear.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(clear.label, "Clear filters")
        lifeRetain("Plans with no matching plans", in: app)
        clear.tap()
        XCTAssertTrue(bike.waitForExistence(timeout: shellTimeout), "Clear filters shows the purchase plan again.")
        XCTAssertTrue(moving.waitForExistence(timeout: shellTimeout), "Clear filters shows the expense plan again.")

        lifeTap(bike, in: app)
        let state = app.shellElement("native.plan.wishlist.state")
        XCTAssertTrue(state.waitForExistence(timeout: shellTimeout))
        lifeWaitLabel(state, contains: "Wanted", "A new purchase plan is wanted.")
        lifeTap(app.buttons["native.plan.wishlist.postponed"], in: app)
        lifeWaitLabel(state, contains: "Postponed", "Postpone sets the wishlist state.")
        lifeTap(app.buttons["native.plan.wishlist.bought"], in: app)
        let candidate = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.plan.bought.")
        ).firstMatch
        XCTAssertTrue(candidate.waitForExistence(timeout: shellTimeout), "Mark bought lists confirmed expenses.")
        lifeRetain("Mark bought candidates", in: app)
        candidate.tap()
        XCTAssertTrue(candidate.waitForNonExistence(timeout: shellTimeout), "Choosing a record closes the sheet.")
        lifeWaitLabel(state, contains: "Bought", "Bought follows the confirmed record.")
        let record = app.shellElement("native.plan.wishlist.record")
        lifeReveal(record, in: app)
        XCTAssertTrue(record.exists, "A bought plan shows its confirmed purchase.")
        lifeRetain("Bought purchase plan", in: app)
    }

    private func createPlan(_ name: String, estimate: String, button: String, in app: XCUIApplication) {
        lifeTap(app.buttons[button], in: app)
        lifeType(name, into: app.textFields["native.plans.form.name"], in: app)
        lifeType(estimate, into: app.textFields["native.plans.form.estimate"], in: app)
        lifeTap(app.buttons["native.plans.form.save"], in: app, inSheet: true)
        XCTAssertTrue(
            app.buttons["native.plans.form.save"].waitForNonExistence(timeout: shellTimeout),
            "The plan form must save. Error: \(app.shellElement("native.plans.form.failed").label)")
        XCTAssertTrue(lifeRow("native.plans.row.", containing: name, in: app).waitForExistence(timeout: shellTimeout))
    }
}
