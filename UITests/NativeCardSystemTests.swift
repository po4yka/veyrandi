import XCTest

/// The summary sentences and the title chips of task 4.6 on the example book, with screenshots for the design
/// inspection in each appearance, language and text size.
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

    /// Hidden mode keeps each sentence and names its subject without an amount.
    func testHiddenModeKeepsTheSentencesWithoutAmounts() async throws {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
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

    /// The main budget block of Planning states the spending, the limit, the date and the days left.
    func testPlanningLeadStatesTheFirstBudget() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        await createBudget(in: app)
        let lead = app.shellElement("native.planning.lead.sentence")
        lifeReveal(lead, in: app)
        XCTAssertTrue(lead.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lead.label.hasPrefix("You spent "), lead.label)
        // The lead states the first budget of the book, which is the 400 euro budget of the example book.
        XCTAssertTrue(lead.label.contains(" of your €400.00 limit through "), lead.label)
        attach(app, "Planning lead")
    }

    private func createBudget(in app: XCUIApplication) async {
        let create = revealRootMoreItem("native.budget.new", in: app)
        let ready = await waitForNativeAction(create, in: app)
        XCTAssertTrue(ready)
        create.tap()
        let field = app.textFields["native.budget.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText("Food")
        finishInput(in: app)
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
        finishInput(in: app)
        let save = app.buttons["native.budget.save"]
        lifeReveal(save, in: app, inSheet: true)
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        // New budget is a command of the More menu, so it exists only while the menu is open.
        XCTAssertTrue(rootMoreItemExists("native.budget.new", root: .planning, in: app))
    }

    private func finishInput(in app: XCUIApplication) {
        let done = app.buttons["native.budget.inputDone"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout)); done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
    }

    private func walk(_ language: [String], appearance: XCUIDevice.Appearance, name: String) async throws {
        let driver = try ShellSystemAppearance()
        defer { driver.restore() }
        try driver.set(appearance)
        let app = launchShell(language + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        // At accessibility sizes the Overview mode is not segmented, so the example book label marks the load.
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))

        // Overview: a category row opens its page with the category as the title chip.
        // The example categories keep their typed English names in every language.
        let housing = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Housing")).firstMatch
        revealNativeOverview(housing, in: app)
        housing.tap()
        try expectTitleChip(in: app, name: "\(name) category page")
        app.navigationBars.buttons.firstMatch.tap()

        // The trip page and the work insight state their sentence.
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

        // Capital: the net worth sentence, then an account page with its title chip.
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

        // Planning: a subscription page with its title chip.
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
