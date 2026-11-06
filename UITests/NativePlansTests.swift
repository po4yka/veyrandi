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
        lifeReveal(state, in: app)
        XCTAssertTrue(state.waitForExistence(timeout: shellTimeout))
        lifeWaitLabel(state, contains: "Wanted", "A new purchase plan is wanted.")
        planTap(app.buttons["native.plan.wishlist.postponed"], in: app)
        lifeReveal(state, in: app)
        lifeWaitLabel(state, contains: "Postponed", "Postpone sets the wishlist state.")
        planTap(app.buttons["native.plan.wishlist.bought"], in: app)
        let candidate = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.plan.bought.")
        ).firstMatch
        XCTAssertTrue(candidate.waitForExistence(timeout: shellTimeout), "Mark bought lists confirmed expenses.")
        lifeRetain("Mark bought candidates", in: app)
        candidate.tap()
        XCTAssertTrue(candidate.waitForNonExistence(timeout: shellTimeout), "Choosing a record closes the sheet.")
        lifeReveal(state, in: app)
        lifeWaitLabel(state, contains: "Bought", "Bought follows the confirmed record.")
        let record = app.shellElement("native.plan.wishlist.record")
        lifeReveal(record, in: app)
        XCTAssertTrue(record.exists, "A bought plan shows its confirmed purchase.")
        lifeRetain("Bought purchase plan", in: app)
    }

    /// Costs, a deposit, funding, options and a status change, with exact values before and after a relaunch.
    func testPlanStructureKeepsExactValuesAcrossARelaunch() {
        let app = launchLifeExample()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Relocation", estimate: "", button: "native.plans.new.expense", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)

        addCost("Transport", price: "400", in: app)
        addCost("Service", price: "250", in: app)
        planTap(app.buttons["native.plan.deposit.add"], in: app)
        lifeType("Deposit", into: app.textFields["native.plan.stage.name"], in: app)
        lifeType("600", into: app.textFields["native.plan.stage.amount"], in: app)
        saveEditor(in: app)
        assertFigures(in: app)

        planTap(app.buttons["native.plan.funding"], in: app)
        lifeType("100", into: app.textFields["native.plan.funding.amount"], in: app)
        saveEditor(in: app)
        figure("assigned", "€100.00", in: app)
        figure("shortage", "€1,150.00", in: app)

        addOption("Repair", cost: "100", in: app)
        addOption("Replace", cost: "200", in: app)
        planTap(app.buttons["native.plan.compare"], in: app)
        lifeWaitLabel(
            app.shellElement("native.plan.compare.difference"), contains: "−€100.00",
            "The comparison subtracts the second option from the first.")
        lifeTap(app.buttons["native.plan.compare.done"], in: app, inSheet: true)

        planTap(app.buttons["native.plan.status.hold"], in: app)
        lifeType("Waiting for keys", into: app.textFields["native.plan.status.reason"], in: app)
        saveEditor(in: app)
        lifeRetain("Plan with costs, a deposit, funding and options", in: app)

        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)
        assertFigures(in: app)
        figure("assigned", "€100.00", in: app)
        figure("shortage", "€1,150.00", in: app)
        let history = app.shellElement("native.plan.history")
        lifeReveal(history, in: app)
        lifeWaitLabel(history, contains: "Waiting for keys", "The reason survives a relaunch.")
    }

    /// The capsule opens the entry form on the first unpaid stage. The saved record pays that stage, and a relaunch
    /// keeps the exact figures. The next capsule opens the next stage.
    func testRecordPaymentPaysTheFirstUnpaidStageAcrossARelaunch() {
        let app = launchLifeExample()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Relocation", estimate: "320.50", button: "native.plans.new.expense", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)
        addStage("Booking", amount: "120.50", in: app)
        addStage("Balance", amount: "200", in: app)

        planTap(app.buttons["native.plan.record"], in: app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout), "The capsule opens the entry form.")
        XCTAssertEqual(amount.value as? String, "120.50")
        lifeWaitLabel(app.shellElement("native.entry.plan"), contains: "Booking", "The form names the stage.")
        lifeTap(app.buttons["native.entry.save"], in: app, inSheet: true)
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.context.failure").exists, "The link saves with the record.")
        lifeTap(app.buttons["native.entry.done"], in: app, inSheet: true)
        figure("paid", "€120.50", in: app)
        figure("still", "€200.00", in: app)
        lifeRetain("Plan with one paid stage", in: app)

        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)
        figure("paid", "€120.50", in: app)
        figure("still", "€200.00", in: app)

        planTap(app.buttons["native.plan.record"], in: app)
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "200.00")
        lifeWaitLabel(app.shellElement("native.entry.plan"), contains: "Balance", "The next stage is open.")
    }

    /// A refused save keeps the form values, records nothing and pays nothing.
    func testRecordPaymentKeepsItsValuesAfterAFailedSave() {
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(base + ["-native-test-review-save-failure"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Relocation", estimate: "120.50", button: "native.plans.new.expense", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)
        addStage("Booking", amount: "120.50", in: app)

        planTap(app.buttons["native.plan.record"], in: app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        lifeTap(app.buttons["native.entry.save"], in: app, inSheet: true)
        XCTAssertTrue(app.shellElement("native.entry.failure").waitForExistence(timeout: shellTimeout))
        lifeReveal(amount, in: app)
        XCTAssertEqual(amount.value as? String, "120.50")
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)

        app.terminate()
        app.launchArguments = base
        app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)
        figure("paid", "€0.00", in: app)
        figure("still", "€120.50", in: app)
    }

    /// Hidden amounts open the form with an empty amount, and the form still names the stage.
    func testRecordPaymentOpensWithAnEmptyAmountWhileAmountsAreHidden() {
        let app = launchLifeExample()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: "1")
        app.buttons["shell.sheet.close"].tap()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Relocation", estimate: "", button: "native.plans.new.expense", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)
        addStage("Booking", amount: "120.50", in: app)

        planTap(app.buttons["native.plan.record"], in: app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse((amount.value as? String ?? "").contains("120"), "The amount stays out of the form.")
        lifeWaitLabel(app.shellElement("native.entry.plan"), contains: "Booking", "The form names the stage.")
    }

    private func addStage(_ name: String, amount: String, in app: XCUIApplication) {
        planTap(app.buttons["native.plan.stage.add"], in: app)
        lifeType(name, into: app.textFields["native.plan.stage.name"], in: app)
        lifeType(amount, into: app.textFields["native.plan.stage.amount"], in: app)
        saveEditor(in: app)
    }

    /// Scrolls to a row of the plan page, then taps it. The List builds a row only near the visible area.
    private func planTap(_ button: XCUIElement, in app: XCUIApplication) {
        lifeReveal(button, in: app)
        lifeTap(button, in: app)
    }

    private func assertFigures(in app: XCUIApplication) {
        figure("required", "€650.00", in: app)
        figure("refundable", "€600.00", in: app)
        figure("estimated", "€1,250.00", in: app)
    }

    private func figure(_ id: String, _ value: String, in app: XCUIApplication) {
        let element = app.shellElement("native.plan.figure.\(id)")
        lifeReveal(element, in: app)
        lifeWaitLabel(element, contains: value, "\(id) must read \(value).")
    }

    private func addCost(_ name: String, price: String, in app: XCUIApplication) {
        planTap(app.buttons["native.plan.cost.add"], in: app)
        lifeType(name, into: app.textFields["native.plan.cost.name"], in: app)
        lifeType(price, into: app.textFields["native.plan.cost.price"], in: app)
        saveEditor(in: app)
    }

    private func addOption(_ name: String, cost: String, in app: XCUIApplication) {
        planTap(app.buttons["native.plan.option.add"], in: app)
        lifeType(name, into: app.textFields["native.plan.option.name"], in: app)
        saveEditor(in: app)
        let row = app.shellElement("native.plan.option.\(name)")
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
        lifeTap(app.buttons["native.plan.option.cost.add"], in: app, inSheet: true)
        lifeType("Cost", into: app.textFields["native.plan.cost.name"], in: app)
        lifeType(cost, into: app.textFields["native.plan.cost.price"], in: app)
        // The option editor stays open under the cost editor and has its own Save. The top sheet is last.
        let saves = app.buttons.matching(identifier: "native.plan.editor.save")
        lifeTap(saves.element(boundBy: saves.count - 1), in: app, inSheet: true)
        XCTAssertTrue(
            app.textFields["native.plan.cost.price"].waitForNonExistence(timeout: shellTimeout),
            "The option cost must save. Error: \(app.shellElement("native.plan.editor.failed").label)")
        saveEditor(in: app)
    }

    private func saveEditor(in app: XCUIApplication) {
        let save = app.buttons["native.plan.editor.save"]
        lifeTap(save, in: app, inSheet: true)
        XCTAssertTrue(
            save.waitForNonExistence(timeout: shellTimeout),
            "The editor must save. Error: \(app.shellElement("native.plan.editor.failed").label)")
    }

    private func createPlan(_ name: String, estimate: String, button: String, in app: XCUIApplication) {
        lifeTap(app.buttons[button], in: app)
        lifeType(name, into: app.textFields["native.plans.form.name"], in: app)
        if !estimate.isEmpty { lifeType(estimate, into: app.textFields["native.plans.form.estimate"], in: app) }
        lifeTap(app.buttons["native.plans.form.save"], in: app, inSheet: true)
        XCTAssertTrue(
            app.buttons["native.plans.form.save"].waitForNonExistence(timeout: shellTimeout),
            "The plan form must save. Error: \(app.shellElement("native.plans.form.failed").label)")
        XCTAssertTrue(lifeRow("native.plans.row.", containing: name, in: app).waitForExistence(timeout: shellTimeout))
    }
}
