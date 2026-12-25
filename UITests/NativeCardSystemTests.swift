import XCTest

@MainActor
final class NativeCardSystemTests: XCTestCase {
    func testEnglishLightShowsTheSentencesAndTitleChips() async throws {
        try await walk(ShellLaunch.english, appearance: .light, name: "EN light")
    }

    func testRussianDarkAtLargerTextShowsTheSentencesAndTitleChips() async throws {
        try await walk(
            ShellLaunch.russian + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"],
            appearance: .dark, name: "RU dark xxxL")
    }

    func testCapitalShowsTheChangeComponentsOnDemand() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.capital, in: app)
        let change = app.shellElement("native.capital.sentence")
        XCTAssertTrue(change.waitForExistence(timeout: shellTimeout))
        let valuation = app.staticTexts["Valuation change"]
        XCTAssertFalse(valuation.exists)
        change.tap()
        XCTAssertTrue(valuation.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Cash flow"].exists)
        change.tap()
        XCTAssertTrue(valuation.waitForNonExistence(timeout: shellTimeout))
    }

    func testHiddenModeKeepsTheSentencesWithoutAmounts() async throws {
        let app = launchShell(
            ShellLaunch.english + ShellLaunch.fullOverview
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
        selectShellRoot(.capital, in: app)
        let worth = app.shellElement("native.capital.sentence")
        lifeReveal(worth, in: app)
        XCTAssertTrue(worth.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(worth.label.hasPrefix("Net worth: amounts as of "), worth.label)
        XCTAssertFalse(worth.label.contains("€"), worth.label)
        attach(app, "Hidden net worth")
        selectShellRoot(.overview, in: app)
        let card = app.buttons["native.overview.trip.card"]
        revealNativeOverview(card, in: app)
        card.tap()
        let trip = app.shellElement("native.overview.trip.sentence")
        XCTAssertTrue(trip.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(trip.label, "Amounts of this trip or event are hidden.")
        attach(app, "Hidden trip")
    }

    func testPlanningLeadStatesTheFirstBudget() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        await createBudget(in: app)
        let lead = app.shellElement("native.planning.lead.sentence")
        lifeReveal(lead, in: app)
        XCTAssertTrue(lead.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lead.label.hasPrefix("You spent "), lead.label)
        XCTAssertTrue(lead.label.contains(" of your €400.00 limit through "), lead.label)
        attach(app, "Planning lead")
    }

    func testPlanningLeadStatesTheBudgetInLifeTime() async {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
            ])
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        await createBudget(in: app)
        let lead = app.shellElement("native.planning.lead.sentence")
        lifeReveal(lead, in: app)
        let inTime = NSPredicate(format: "label CONTAINS %@", " of your 20\u{2011}hour limit through ")
        await fulfillment(of: [expectation(for: inTime, evaluatedWith: lead)], timeout: shellTimeout)
        XCTAssertFalse(lead.label.contains("€"), lead.label)
        let figure = app.shellElement("native.planning.lead.remaining")
        let time = figure.label.range(of: "[0-9] (minutes?|hours?|work days?)", options: .regularExpression)
        XCTAssertNotNil(time, figure.label)
        attach(app, "Planning lead, life time")
    }

    func testPlanningReserveSelectsADayAndStatesItsValue() async throws {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-motion"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        await createBudget(in: app)
        let reserve = app.shellElement("native.planning.lead.reserve")
        lifeReveal(reserve, in: app)
        XCTAssertTrue(reserve.waitForExistence(timeout: shellTimeout))
        centerChart(reserve, in: app)
        let screen = app.windows.firstMatch.frame
        XCTAssertTrue(screen.insetBy(dx: 0, dy: screen.height * 0.2).contains(reserve.frame))
        XCTAssertEqual(reserve.label, "Cumulative spending")
        let today = try XCTUnwrap(reserve.value as? String)
        XCTAssertTrue(today.hasPrefix("Spent "), today)
        XCTAssertTrue(today.contains(" of the 400.00 euros limit through "), today)
        XCTAssertFalse(today.contains("nan"), today)
        let figure = app.shellElement("native.planning.lead.remaining")
        let remaining = figure.label
        reserve.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.3)).tap()
        let day = NSPredicate(format: "NOT (value BEGINSWITH %@)", "Spent ")
        await fulfillment(of: [expectation(for: day, evaluatedWith: reserve)], timeout: shellTimeout)
        let selected = try XCTUnwrap(reserve.value as? String)
        XCTAssertTrue(selected.contains(" left") || selected.contains("Over "), selected)
        XCTAssertNotEqual(figure.label, remaining, "The figure states the selected day.")
        attach(app, "Planning reserve with a selected day")
        reserve.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.3)).tap()
        let rest = NSPredicate(format: "value BEGINSWITH %@", "Spent ")
        await fulfillment(of: [expectation(for: rest, evaluatedWith: reserve)], timeout: shellTimeout)
        XCTAssertEqual(figure.label, remaining)
        let start = reserve.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.3))
        let end = reserve.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.3))
        start.press(forDuration: 0.4, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        let trace = app.shellElement("native.test.scrub")
        XCTAssertTrue(trace.waitForExistence(timeout: shellTimeout))
        let values = try XCTUnwrap(trace.value as? String).split(separator: "|")
        let early = try XCTUnwrap(values.first).components(separatedBy: ", ")
        let later = try XCTUnwrap(values.last).components(separatedBy: ", ")
        XCTAssertTrue(early.first?.hasPrefix("September ") == true)
        XCTAssertTrue(later.first?.hasPrefix("September ") == true)
        XCTAssertNotEqual(early.first, later.first, "The selected date changes under the finger.")
        let firstAmount = try XCTUnwrap(early.first { $0.contains(" euros") })
        let lastAmount = try XCTUnwrap(later.first { $0.contains(" euros") })
        XCTAssertNotEqual(firstAmount, lastAmount, "Spending changes across the next grocery expense.")
        XCTAssertTrue(reserve.isHittable, "A scrub stays on the reserve.")
        XCTAssertEqual(reserve.value as? String, today)
        XCTAssertEqual(figure.label, remaining, "Release restores the current amount.")
    }

    func testADragFromTheReserveScrollsPlanning() async throws {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let reserve = app.shellElement("native.planning.lead.reserve")
        XCTAssertTrue(reserve.waitForExistence(timeout: shellTimeout))
        let scope = app.buttons["native.planning.lead.scope"]
        let rest = reserve.value as? String
        for part in [0.25, 0.75] {
            let before = scope.frame.minY
            let start = reserve.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: part))
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -160)),
                withVelocity: .default, thenHoldForDuration: 0.1)
            XCTAssertLessThan(scope.frame.minY, before - 80, "The page must follow a drag from \(part) of the reserve.")
            XCTAssertEqual(reserve.value as? String, rest, "A scroll selects no day.")
            let back = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.35))
            back.press(forDuration: 0.05, thenDragTo: back.withOffset(CGVector(dx: 0, dy: 300)))
        }
    }

    func testAnExpenseOverTheLimitGrowsTheReserveAfterTheSheetCloses() async throws {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let reserve = app.shellElement("native.planning.lead.reserve")
        lifeReveal(reserve, in: app)
        XCTAssertTrue(reserve.waitForExistence(timeout: shellTimeout))
        await raiseTheFirstEnvelope(byPrefix: "1", in: app)
        let within = NSPredicate(format: "value MATCHES %@", ".* of the 1.?400\\.00 euros limit through .*")
        await fulfillment(of: [expectation(for: within, evaluatedWith: reserve)], timeout: shellTimeout)
        XCTAssertFalse((reserve.value as? String)?.contains("Over ") == true)
        attach(app, "Reserve within the raised limit")
        await saveGroceries("2000", in: app)
        for frame in 0..<14 {
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = "Ink bleed frame \(frame)"
            shot.lifetime = .keepAlways
            add(shot)
        }
        let over = NSPredicate(format: "value CONTAINS %@", "Over ")
        await fulfillment(of: [expectation(for: over, evaluatedWith: reserve)], timeout: shellTimeout)
        attach(app, "Reserve over the limit")
    }

    private func raiseTheFirstEnvelope(byPrefix digit: String, in app: XCUIApplication) async {
        let scope = app.buttons["native.planning.lead.scope"]
        lifeReveal(scope, in: app)
        scope.tap()
        let edit = app.buttons["native.planning.scope.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        edit.tap()
        let limit = app.textFields.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", "native.budget.envelope.", ".limit")
        ).firstMatch
        for _ in 0..<8 where !limit.exists { app.swipeUp() }
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        lifeReveal(limit, in: app, inSheet: true)
        limit.tap()
        limit.typeText(digit)
        await finishInput(in: app)
        let save = app.buttons["native.budget.save"]
        lifeReveal(save, in: app, inSheet: true)
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        let done = app.buttons["native.budget.done"]
        if done.waitForExistence(timeout: 2), done.isHittable { done.tap() }
        let close = app.buttons["Done"]
        if close.waitForExistence(timeout: 5), close.isHittable { close.tap() }
    }

    private func saveGroceries(_ amount: String, in app: XCUIApplication) async {
        let open = app.shellElement("shell.toolbar.add")
        let openReady = await waitForNativeAction(open, in: app)
        XCTAssertTrue(openReady)
        open.tap()
        app.openEntryMethods()
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        manual.tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        let everyday = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Everyday")).firstMatch
        XCTAssertTrue(everyday.waitForExistence(timeout: shellTimeout))
        everyday.tap()
        let category = app.shellElement("native.entry.category")
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        category.tap()
        app.buttons.matching(
            NSPredicate(
                format: "label == %@ AND NOT (identifier BEGINSWITH %@)", "Groceries", "native.entry.categoryChip.")
        ).firstMatch.tap()
        let field = app.textFields["native.entry.amount"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText(amount)
        let ready = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(ready)
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
    }

    private func createBudget(in app: XCUIApplication) async {
        let create = revealRootMoreItem("native.budget.new", in: app)
        let ready = await waitForNativeAction(create, in: app)
        XCTAssertTrue(ready)
        create.tap()
        let field = app.textFields["native.budget.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText("Food")
        await finishInput(in: app)
        app.shellElement("native.budget.currency").tap()
        let euro = app.descendants(matching: .any).matching(identifier: "native.budget.currency.EUR").firstMatch
        XCTAssertTrue(euro.waitForExistence(timeout: shellTimeout)); euro.tap()
        let add = app.buttons["native.budget.envelope.add"]
        lifeReveal(add, in: app, inSheet: true)
        add.tap()
        let option = app.buttons.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND label == %@", "native.budget.envelope.category.", "Groceries")
        ).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: shellTimeout)); option.tap()
        let limit = app.textFields.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", "native.budget.envelope.", ".limit")
        ).firstMatch
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        lifeReveal(limit, in: app, inSheet: true)
        limit.tap(); limit.typeText("250")
        await finishInput(in: app)
        let save = app.buttons["native.budget.save"]
        lifeReveal(save, in: app, inSheet: true)
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        XCTAssertTrue(rootMoreItemExists("native.budget.new", root: .planning, in: app))
    }

    private func finishInput(in app: XCUIApplication) async {
        let done = app.buttons["native.budget.inputDone"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(done, in: app)
        XCTAssertTrue(ready)
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
    }

    private func walk(_ language: [String], appearance: XCUIDevice.Appearance, name: String) async throws {
        let driver = try ShellSystemAppearance()
        defer { driver.restore() }
        try driver.set(appearance)
        let app = launchShell(
            language + ShellLaunch.fullOverview + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))

        let category = app.buttons["native.categories.recordLink.0"]
        revealNativeOverview(category, in: app)
        category.tap()
        XCTAssertTrue(app.shellElement("native.category.gather").waitForExistence(timeout: shellTimeout), name)
        attach(app, "\(name) category page")
        app.navigationBars.buttons.firstMatch.tap()

        let card = app.buttons["native.overview.trip.card"]
        revealNativeOverview(card, in: app)
        card.tap()
        let trip = app.shellElement("native.overview.trip.sentence")
        XCTAssertTrue(trip.waitForExistence(timeout: shellTimeout), "The trip page must state its sentence.")
        attach(app, "\(name) trip page")
        app.navigationBars.buttons.firstMatch.tap()
        let insight = app.buttons["native.overview.insight.open"]
        revealNativeOverview(insight, in: app)
        insight.tap()
        let work = app.shellElement("native.overview.insight.sentence")
        lifeReveal(work, in: app)
        XCTAssertTrue(work.waitForExistence(timeout: shellTimeout), "The insight detail must state its sentence.")
        attach(app, "\(name) work insight")
        app.navigationBars.buttons.firstMatch.tap()

        selectShellRoot(.capital, in: app)
        let worth = app.shellElement("native.capital.sentence")
        lifeReveal(worth, in: app)
        XCTAssertTrue(worth.waitForExistence(timeout: shellTimeout), "Capital must state the net worth sentence.")
        attach(app, "\(name) net worth")
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        lifeReveal(account, in: app)
        account.tap()
        try expectTitleChip(in: app, name: "\(name) account page")
        app.navigationBars.buttons.firstMatch.tap()

        selectShellRoot(.planning, in: app)
        let subscription = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.subscription.row.")
        ).firstMatch
        lifeReveal(subscription, in: app)
        subscription.tap()
        try expectTitleChip(in: app, name: "\(name) subscription page")
    }

    private func expectTitleChip(in app: XCUIApplication, name: String) throws {
        let chip = app.shellElement("native.title.chip")
        XCTAssertTrue(chip.waitForExistence(timeout: shellTimeout), "\(name) must show the title chip.")
        XCTAssertFalse(chip.label.isEmpty, name)
        attach(app, name)
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = name
        capture.lifetime = .keepAlways
        add(capture)
    }
}
