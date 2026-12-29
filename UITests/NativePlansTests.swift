import XCTest

@MainActor
final class NativePlansTests: XCTestCase {
    func testPlansViewsSearchFilterAndWishlistBought() {
        let app = launchLifeExample()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        XCTAssertTrue(app.shellElement("native.plans.empty").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.plans.checkEmpty"].exists, "The empty page offers the purchase check.")
        XCTAssertFalse(app.segmentedControls["native.plans.view"].exists, "No plan has no view to select.")
        XCTAssertFalse(app.buttons["native.plans.filters"].exists, "No plan has nothing to filter.")
        XCTAssertFalse(app.searchFields.firstMatch.exists, "No plan has nothing to search.")
        lifeRetain("Plans with no plans", in: app)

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

        restartShell(app)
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

    func testPlanCancelReopenCompleteAndArchiveKeepTheirStateAcrossARelaunch() {
        let app = launchLifeExample()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Bike repair", estimate: "", button: "native.plans.new.expense", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Bike repair", in: app), in: app)
        addCost("Parts", price: "200", in: app)
        planTap(app.buttons["native.plan.funding"], in: app)
        lifeType("50", into: app.textFields["native.plan.funding.amount"], in: app)
        saveEditor(in: app)
        figure("assigned", "€50.00", in: app)

        planTap(app.buttons["native.plan.status.cancel"], in: app)
        lifeType("Found a cheaper fix", into: app.textFields["native.plan.status.reason"], in: app)
        let release = app.switches["native.plan.status.release"]
        XCTAssertTrue(release.waitForExistence(timeout: shellTimeout), "Cancel offers to release the held money.")
        XCTAssertTrue(release.label.contains("€50.00"), "The release names the held money: \(release.label).")
        saveEditor(in: app)
        figure("assigned", "€0.00", in: app)
        history("Found a cheaper fix", in: app)
        XCTAssertFalse(app.buttons["native.plan.status.complete"].exists, "A cancelled plan cannot complete.")

        planTap(app.buttons["native.plan.status.reopen"], in: app)
        saveEditor(in: app)
        figure("assigned", "€0.00", in: app)
        let complete = app.buttons["native.plan.status.complete"]
        lifeReveal(complete, in: app)
        XCTAssertFalse(complete.isEnabled, "Completion waits for the required cost.")
        XCTAssertTrue(app.shellElement("native.plan.status.blocked").exists)
        let parts = app.switches["native.plan.fulfilled.Parts"]
        lifeReveal(parts, in: app)
        XCTAssertTrue(parts.waitForExistence(timeout: shellTimeout))
        parts.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        lifeReveal(complete, in: app)
        XCTAssertTrue(complete.waitForExistence(timeout: shellTimeout))
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: complete)
        XCTAssertEqual(
            XCTWaiter().wait(for: [enabled], timeout: shellTimeout), .completed,
            "Completion opens once the required cost is done.")
        lifeTap(complete, in: app)
        history("Completed", in: app)
        XCTAssertTrue(app.buttons["native.plan.status.reopen"].waitForExistence(timeout: shellTimeout))

        planTap(app.buttons["native.plan.archive"], in: app)
        let archived = app.shellElement("native.plan.archived")
        lifeReveal(archived, in: app)
        XCTAssertTrue(archived.waitForExistence(timeout: shellTimeout), "Archive marks the plan.")
        XCTAssertFalse(app.buttons["native.plan.status.reopen"].exists, "An archived plan is read-only.")
        lifeRetain("Archived completed plan", in: app)

        restartShell(app)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        let row = lifeRow("native.plans.row.", containing: "Bike repair", in: app)
        XCTAssertFalse(row.waitForExistence(timeout: 2), "Current plans hide an archived plan.")
        XCTAssertEqual(app.shellElement("native.plans.empty").label, "No current plans")
        XCTAssertFalse(app.shellElement("native.plans.summary").exists)
        XCTAssertTrue(app.buttons["native.plans.new.purchase"].exists)
        XCTAssertTrue(app.buttons["native.plans.new.expense"].exists)
        lifeTap(app.buttons["native.plans.filters"], in: app)
        lifeChoose(
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Archive visibility")).firstMatch,
            option: NSPredicate(format: "label == %@", "Include archived"), in: app)
        lifeTap(app.buttons["native.plans.filters.apply"], in: app, inSheet: true)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "Include archived shows the plan.")
        XCTAssertTrue(row.label.contains("Archived"), "The row names the archive state: \(row.label).")
        lifeTap(row, in: app)
        figure("assigned", "€0.00", in: app)
        history("Found a cheaper fix", in: app)
        history("Completed", in: app)
        let window = app.windows.firstMatch
        let restore = app.buttons["native.plan.restore"]
        let visible = CGRect(
            x: window.frame.minX, y: window.frame.minY, width: window.frame.width,
            height: app.tabBars.firstMatch.frame.minY - window.frame.minY - 8)
        revealInForm(restore, in: window, attempts: 16) { visible }
        planTap(restore, in: app)
        let archive = app.buttons["native.plan.archive"]
        lifeReveal(archive, in: app)
        XCTAssertTrue(archive.waitForExistence(timeout: shellTimeout), "Restore offers Archive again.")
        XCTAssertTrue(archived.waitForNonExistence(timeout: shellTimeout), "Restore clears the archive state.")
        let reopen = app.buttons["native.plan.status.reopen"]
        revealInForm(reopen, in: window, upward: true, attempts: 16) { visible.insetBy(dx: 0, dy: 44) }
        XCTAssertTrue(reopen.exists && reopen.isHittable, "A restored completed plan can reopen again.")
        reopen.tap()
        XCTAssertTrue(app.textFields["native.plan.status.reason"].waitForExistence(timeout: shellTimeout))
    }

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

        restartShell(app)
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

    func testScenarioKeepsItsInputsAcrossARelaunchAndAppliesItsOption() {
        let app = launchLifeExample()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Relocation", estimate: "", button: "native.plans.new.expense", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)
        addStage("Booking", amount: "120.50", in: app)
        addOption("Repair", cost: "100", in: app)

        planTap(app.buttons["native.plan.scenario.add"], in: app)
        lifeType("Early move", into: app.textFields["native.plan.scenario.name"], in: app)
        let picker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Option")).firstMatch
        lifeChoose(picker, option: NSPredicate(format: "label == %@ AND identifier == ''", "Repair"), in: app)
        nudge(to: app.textFields["native.plan.scenario.receipt.name"], in: app)
        lifeType("Bonus", into: app.textFields["native.plan.scenario.receipt.name"], in: app)
        nudge(to: app.textFields["native.plan.scenario.receipt.amount"], in: app)
        lifeType("500", into: app.textFields["native.plan.scenario.receipt.amount"], in: app)
        nudge(to: app.buttons["native.plan.scenario.receipt.add"], in: app)
        lifeTap(app.buttons["native.plan.scenario.receipt.add"], in: app, inSheet: true)
        let receipt = app.cells.containing(.staticText, identifier: "Bonus").firstMatch
        XCTAssertTrue(receipt.waitForExistence(timeout: shellTimeout), "The expected money joins the list.")
        let exampleDay = receipt.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "Sep", "24")
        ).firstMatch
        XCTAssertTrue(exampleDay.exists, "New expected money starts on the example day, 24 September 2026.")
        assertScenarioFigures(in: app)
        scenarioFigure("partial", "Partial", in: app)
        saveEditor(in: app)
        lifeRetain("Plan with a saved scenario", in: app)

        restartShell(app)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)
        planTap(app.buttons["native.plan.scenario.Early move"], in: app)
        lifeWaitValue(app.textFields["native.plan.scenario.name"], equals: "Early move", "The name survives.")
        XCTAssertTrue(app.staticTexts["Bonus"].waitForExistence(timeout: shellTimeout), "The receipt survives.")
        assertScenarioFigures(in: app)
        nudge(to: app.buttons["native.plan.scenario.apply"], in: app)
        lifeTap(app.buttons["native.plan.scenario.apply"], in: app, inSheet: true)
        let confirms = app.buttons.matching(identifier: "native.plan.scenario.apply.confirm")
        XCTAssertTrue(confirms.firstMatch.waitForExistence(timeout: shellTimeout), "Apply asks before it revises.")
        let confirm = confirms.allElementsBoundByIndex.first { $0.isHittable }
        XCTAssertNotNil(confirm, "The confirmation shows its Apply button.")
        confirm?.tap()
        XCTAssertTrue(
            app.buttons["native.plan.scenario.apply"].waitForNonExistence(timeout: shellTimeout),
            "Apply closes the sheet.")
        let option = app.buttons["native.plan.option.Repair"]
        lifeReveal(option, in: app)
        lifeWaitLabel(option, contains: "Selected", "Apply chooses the option of the scenario.")
    }

    private func nudge(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            if element.exists, element.isHittable { return }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
        }
    }

    private func assertScenarioFigures(in app: XCUIApplication) {
        scenarioFigure("start", "€12,677.50", in: app)
        scenarioFigure("minimum", "€12,677.50", in: app)
        scenarioFigure("end", "€12,997.83", in: app)
    }

    private func scenarioFigure(_ id: String, _ value: String, in app: XCUIApplication) {
        let element = app.shellElement("native.plan.scenario.\(id)")
        nudge(to: element, in: app)
        lifeWaitLabel(element, contains: value, "The scenario \(id) must read \(value).")
    }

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

        restartShell(app, base)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Relocation", in: app), in: app)
        figure("paid", "€0.00", in: app)
        figure("still", "€120.50", in: app)
    }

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

    private func planTap(_ button: XCUIElement, in app: XCUIApplication) {
        lifeReveal(button, in: app)
        lifeTap(button, in: app)
    }

    private func history(_ text: String, in app: XCUIApplication) {
        let row = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "native.plan.history", text)
        ).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "The history must show \(text).")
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
}

extension NativePlansTests {
    private func createPlan(_ name: String, estimate: String, button: String, in app: XCUIApplication) {
        lifeTap(app.buttons[button], in: app)
        lifeType(name, into: app.textFields["native.plans.form.name"], in: app)
        let field = button == "native.plans.new.purchase" ? "native.plans.form.price" : "native.plans.form.estimate"
        if !estimate.isEmpty { lifeType(estimate, into: app.textFields[field], in: app) }
        lifeTap(app.buttons["native.plans.form.save"], in: app, inSheet: true)
        XCTAssertTrue(
            app.buttons["native.plans.form.save"].waitForNonExistence(timeout: shellTimeout),
            "The plan form must save. Error: \(app.shellElement("native.plans.form.failed").label)")
        XCTAssertTrue(lifeRow("native.plans.row.", containing: name, in: app).waitForExistence(timeout: shellTimeout))
    }

    func testAViewerSeesNoWayToStartAPlan() {
        let store = UUID().uuidString
        launchPreparedShell(.sharedSource, store: store, ShellLaunch.english).terminate()
        let app = launchShell(ShellLaunch.english + ["-native-test-store", store, "-native-test-shared-viewer"])
        XCTAssertTrue(app.shellElement("native.access.banner").waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        XCTAssertTrue(app.shellElement("native.plans.empty").waitForExistence(timeout: shellTimeout))
        for control in ["native.plans.new.purchase", "native.plans.new.expense", "native.plans.checkEmpty"] {
            XCTAssertFalse(app.buttons[control].exists, "\(control) shows for a Viewer.")
        }
        lifeRetain("Plans of a Viewer", in: app)
    }

    func testASavedPlanShowsWhenASearchHidesEachPlan() {
        let app = launchLifeExample()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Road bike", estimate: "900", button: "native.plans.new.purchase", in: app)
        XCTAssertTrue(
            app.buttons["native.plans.filters"].waitForExistence(timeout: shellTimeout),
            "The tools come after the first plan.")
        let search = app.searchFields.firstMatch
        if !search.exists { app.swipeDown() }
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout), "Plans must offer Search.")
        search.tap()
        search.typeText("zzz\n")
        let empty = app.shellElement("native.plans.empty.filtered")
        XCTAssertTrue(empty.waitForExistence(timeout: shellTimeout), "No plan matches the search.")
        createPlan("Desk lamp", estimate: "40", button: "native.plans.new.purchase", in: app)
        XCTAssertFalse(empty.exists, "The saved plan replaces the empty result.")
        XCTAssertTrue(
            lifeRow("native.plans.row.", containing: "Road bike", in: app).waitForExistence(timeout: shellTimeout),
            "The search ends, so that the saved plan is in the list.")
    }

    func testLargestPlansTitleStaysWholeWhileASearchScrolls() {
        let book = ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(ShellLaunch.english + book)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Road bike", estimate: "900", button: "native.plans.new.purchase", in: app)
        restartShell(app, ShellLaunch.english + ShellLaunch.largestText + book)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)

        let bar = app.navigationBars["Plans"]
        let title = bar.staticTexts["Plans"].firstMatch
        let field = app.searchFields.firstMatch
        if !field.exists { app.swipeDown() }
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout), "Plans must offer Search.")
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout))
        let resting = title.frame.height
        field.tap()
        field.typeText("zzz\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.plans.empty.filtered").waitForExistence(timeout: shellTimeout))

        let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        start.press(
            forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -60)),
            withVelocity: .default, thenHoldForDuration: 0.2)
        lifeRetain("Largest Plans search after a short drag", in: app)
        XCTAssertEqual(field.value as? String, "zzz")
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout), "The search must keep the title of the page.")
        XCTAssertGreaterThanOrEqual(
            title.frame.minY, bar.frame.minY, "The search title must not rest cut under the status bar.")
        XCTAssertLessThanOrEqual(title.frame.maxY, field.frame.minY, "The title must stay above the search field.")
        let back = bar.buttons["BackButton"]
        XCTAssertTrue(back.isHittable, "The Back button must stay available during a search.")
        XCTAssertFalse(title.frame.intersects(back.frame), "The title must not go under the Back button.")

        app.navigationBars.buttons.matching(NSPredicate(format: "label ==[c] %@", "close")).firstMatch.tap()
        XCTAssertTrue(back.waitForExistence(timeout: shellTimeout))
        app.swipeDown()
        XCTAssertEqual(title.frame.height, resting, accuracy: 1, "The large title must return after the search.")
    }

    func testTheFirstTemplateComesFromAPlan() {
        let app = launchLifeExample()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        let more = app.toolbarOverflow
        XCTAssertFalse(more.exists, "A book with no plan has no template to open.")
        createPlan("Road bike", estimate: "900", button: "native.plans.new.purchase", in: app)
        lifeTap(more, in: app)
        lifeTap(app.buttons["Templates"].firstMatch, in: app)
        XCTAssertTrue(app.shellElement("native.plans.templates.none").waitForExistence(timeout: shellTimeout))
        lifeRetain("Templates with no templates", in: app)
        lifeTap(app.buttons["native.plans.templates.source.Road bike"], in: app)
        lifeTap(app.buttons["native.plan.editor.save"], in: app, inSheet: true)
        XCTAssertTrue(
            app.shellElement("native.plans.template.Road bike").waitForExistence(timeout: shellTimeout),
            "The sheet lists the new template.")
        XCTAssertFalse(app.shellElement("native.plans.templates.none").exists)
        lifeRetain("The first template", in: app)
    }

    func testPlanCancelAsksOnlyAfterAnEditAndPreservesTheDraft() {
        let app = launchLifeExample()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        let add = app.buttons["native.plans.new.expense"]
        lifeTap(add, in: app)
        let name = app.textFields["native.plans.form.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: shellTimeout))
        lifeTap(add, in: app)
        lifeType("Bike repair", into: name, in: app)
        app.buttons["Cancel"].firstMatch.tap()
        let keep = app.buttons["Keep editing"]
        XCTAssertTrue(keep.waitForExistence(timeout: shellTimeout))
        keep.tap()
        XCTAssertEqual(name.value as? String, "Bike repair")
        app.buttons["Cancel"].firstMatch.tap()
        app.buttons["Discard changes"].tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.plans.empty").waitForExistence(timeout: shellTimeout))
    }

    func testPlanCostShowsInMoneyAndInLifeTime() {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Plan cash", opening: "500"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let args = app.launchArguments
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Move", estimate: "", button: "native.plans.new.expense", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Move", in: app), in: app)
        addCost("Van", price: "400", in: app)
        figure("estimated", "€400.00", in: app)

        restartShell(app, args)
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Move", in: app), in: app)
        figure("estimated", "20 hours", in: app)
        XCTAssertFalse(app.shellElement("native.plan.figure.estimated").label.contains("€"))
    }
}

extension NativePlansTests {
    func testHiddenScenarioFloorOnlyShowsNewInputWhileFocused() {
        let app = launchLifeExample()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: "1")
        app.buttons["shell.sheet.close"].tap()
        openPlanningLink("native.plans.open", page: "native.plans", in: app)
        createPlan("Move", estimate: "", button: "native.plans.new.expense", in: app)
        lifeTap(lifeRow("native.plans.row.", containing: "Move", in: app), in: app)
        planTap(app.buttons["native.plan.scenario.add"], in: app)
        let name = app.textFields["native.plan.scenario.name"]
        let floor = app.textFields["native.plan.scenario.floor"]
        lifeType("Early move", into: name, in: app)
        lifeType("91250", into: floor, in: app)
        lifeWaitValue(floor, equals: "91250", "Only the digits just typed are visible.")
        name.tap()
        assertPrivateFloor(floor)
        saveEditor(in: app)
        planTap(app.buttons["native.plan.scenario.Early move"], in: app)
        XCTAssertTrue(floor.waitForExistence(timeout: shellTimeout))
        assertPrivateFloor(floor)
        floor.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        assertPrivateFloor(floor)
        floor.typeText("87321")
        lifeWaitValue(floor, equals: "87321", "The new value replaces the saved value.")
        name.tap()
        assertPrivateFloor(floor)
        let end = app.shellElement("native.plan.scenario.end")
        nudge(to: end, in: app)
        XCTAssertTrue(end.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.plan.scenario.shortfall").exists)
    }

    private func assertPrivateFloor(_ field: XCUIElement) {
        let text = field.label + (field.value as? String ?? "")
        XCTAssertFalse(text.contains(where: { $0.isNumber }), "A saved floor must have no visible or spoken digits.")
    }
}
