import XCTest

@MainActor
final class NativeLongevityTests: XCTestCase {
    private func arguments(_ extra: [String] = [], language: [String] = ShellLaunch.english) -> [String] {
        language + ["-native-test-store", UUID().uuidString, "-native-test-demo"] + extra
    }

    private func openLongevity(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        let facts = app.shellElement("native.settings.personalFacts")
        for _ in 0..<8 { guard !(facts.exists && facts.isHittable) else { break }; app.swipeUp() }
        XCTAssertTrue(facts.waitForExistence(timeout: shellTimeout), "Privacy must offer Personal facts.")
        facts.tap()
        let row = app.shellElement("native.personalFacts.longevity")
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "Personal facts must offer the life-time estimate.")
        row.tap()
        XCTAssertTrue(app.shellElement("native.longevity.save").waitForExistence(timeout: shellTimeout))
    }

    private func attach(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func text(_ value: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", value)).firstMatch
    }

    private func toggleCount(in app: XCUIApplication) {
        let toggle = app.switches["native.longevity.showsCount"]
        lifeReveal(toggle, in: app, inSheet: true)
        let inner = toggle.switches.firstMatch
        if inner.exists { inner.tap() } else { toggle.tap() }
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func saveBirthYear(_ year: String, in app: XCUIApplication) {
        let field = app.textFields["native.longevity.birthYear"]
        lifeType(year, into: field, in: app)
        let save = app.buttons["native.longevity.save"]
        lifeReveal(save, in: app, inSheet: true)
        save.tap()
    }

    func testCreateHideRestoreAndDeleteTheProfile() {
        let launch = arguments()
        let app = launchShell(launch)
        openLongevity(in: app)
        XCTAssertFalse(element("native.longevity.count", in: app).exists)
        XCTAssertFalse(element("native.longevity.median", in: app).exists)
        saveBirthYear("1990", in: app)

        let count = element("native.longevity.count", in: app)
        for _ in 0..<4 { guard !count.exists else { break }; app.swipeDown() }
        XCTAssertTrue(count.waitForExistence(timeout: shellTimeout), "A saved profile must show the day count.")
        let spoken = count.label
        XCTAssertNotNil(
            spoken.range(
                of: #"^about [0-9]{1,2},[0-9]{3} days\. Range [0-9]+ to [0-9]+ years, calculated .+$"#,
                options: .regularExpression), spoken)
        XCTAssertFalse(spoken.contains(":"), "The counter has no clock time: \(spoken)")
        let median = element("native.longevity.median", in: app)
        XCTAssertTrue(median.label.range(of: #"[0-9]+ years"#, options: .regularExpression) != nil, median.label)
        let group = element("native.longevity.group", in: app)
        XCTAssertTrue(group.label.contains("United States"), group.label)
        XCTAssertTrue(group.label.contains("not a personal forecast"), group.label)
        attach("Life-time estimate with the day count", app: app)

        element("native.longevity.detail", in: app).tap()
        XCTAssertTrue(element("native.longevity.attribution", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(text("World Population Prospects 2024", in: app).exists)
        XCTAssertTrue(text("Adapted data", in: app).exists)
        XCTAssertTrue(element("native.longevity.terms", in: app).label.contains("CC BY 3.0 IGO"))
        attach("Sources and method", app: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()

        toggleCount(in: app)
        XCTAssertTrue(count.waitForNonExistence(timeout: shellTimeout), "The switch must hide the count.")
        XCTAssertTrue(median.exists, "The group estimate stays with a hidden count.")

        app.terminate(); app.launchArguments = launch + ["-native-test-no-animation"]; app.launch()
        openLongevity(in: app)
        XCTAssertTrue(element("native.longevity.median", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(
            element("native.longevity.count", in: app).exists, "The hidden count stays hidden after a relaunch.")
        toggleCount(in: app)
        for _ in 0..<4 { guard !element("native.longevity.count", in: app).exists else { break }; app.swipeDown() }
        XCTAssertTrue(element("native.longevity.count", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(element("native.longevity.count", in: app).label, spoken, "The count continues from its date.")

        let delete = app.buttons["native.longevity.delete"]
        lifeReveal(delete, in: app, inSheet: true)
        delete.tap()
        let confirm = app.buttons.matching(identifier: "native.longevity.delete.confirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(element("native.longevity.median", in: app).waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(element("native.longevity.count", in: app).exists)
        XCTAssertFalse(app.buttons["native.longevity.delete"].exists)
        attach("Life-time estimate after deletion", app: app)
    }

    func testAFutureBirthYearIsNotSaved() {
        let app = launchShell(arguments())
        openLongevity(in: app)
        saveBirthYear("2090", in: app)
        let invalid = element("native.longevity.invalid", in: app)
        XCTAssertTrue(invalid.waitForExistence(timeout: shellTimeout), "A future birth year must name the input.")
        XCTAssertEqual(invalid.label, "Enter a birth year that gives an age from 0 to 110.")
        XCTAssertFalse(element("native.longevity.median", in: app).exists)
        XCTAssertFalse(app.buttons["native.longevity.delete"].exists, "An invalid input saves no profile.")
    }

    func testTheProfileInRussian() {
        let app = launchShell(arguments(["-native-test-life-profile", "DE", "1990"], language: ShellLaunch.russian))
        openLongevity(in: app)
        let count = element("native.longevity.count", in: app)
        XCTAssertTrue(count.waitForExistence(timeout: shellTimeout))
        let pattern = #"^примерно [0-9]{1,2}.[0-9]{3} (день|дня|дней)\. Диапазон от [0-9]+ до [0-9]+ лет, расчёт .+$"#
        XCTAssertNotNil(count.label.range(of: pattern, options: .regularExpression), count.label)
        XCTAssertTrue(element("native.longevity.group", in: app).label.contains("Германия"))
        attach("Life-time estimate in Russian", app: app)
        element("native.longevity.detail", in: app).tap()
        XCTAssertTrue(text("Данные адаптированы", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(text("World Population Prospects 2024", in: app).exists)
        attach("Sources and method in Russian", app: app)
    }

    func testSkipTheFirstLaunchOffer() {
        let launch = arguments(["-native-test-life-offer"])
        let app = launchShell(launch)
        let skip = app.buttons["native.longevity.offer.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: shellTimeout), "The first launch must offer the profile.")
        XCTAssertFalse(app.switches.firstMatch.exists, "The offer asks for no optional input.")
        attach("First-launch offer", app: app)
        skip.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openLongevity(in: app)
        XCTAssertFalse(element("native.longevity.median", in: app).exists, "Skip saves no profile.")
        app.terminate(); app.launchArguments = launch + ["-native-test-no-animation"]; app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.longevity.offer.skip"].exists, "The offer shows once.")
    }

    func testAcceptTheFirstLaunchOffer() {
        let app = launchShell(arguments(["-native-test-life-offer"]))
        let field = app.textFields["native.longevity.birthYear"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText("1990")
        app.buttons["native.longevity.offer.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openLongevity(in: app)
        XCTAssertTrue(element("native.longevity.median", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(element("native.longevity.count", in: app).exists)
    }

    func testTheAcknowledgementsShowTheLifeTableAttribution() {
        let app = launchShell(arguments())
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("about", in: app)
        let row = app.buttons["native.settings.about.lifeTables"]
        lifeReveal(row, in: app, inSheet: true)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "About must list the life table data.")
        row.tap()
        XCTAssertTrue(text("World Population Prospects 2024", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(text("Adapted data", in: app).exists)
        XCTAssertTrue(element("native.longevity.terms", in: app).label.contains("CC BY 3.0 IGO"))
        attach("Life table attribution in About", app: app)
    }

    private func checkPurchase(_ price: String, in app: XCUIApplication) {
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let check = app.buttons["native.purchases.check"]
        lifeReveal(check, in: app)
        check.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        lifeType("Synthetic purchase", into: app.textFields["native.purchases.check.name"], in: app)
        lifeType(price, into: app.textFields["native.purchases.check.price"], in: app)
    }

    func testALargeCostShowsItsShareAndHiddenAmountsHideIt() {
        let app = launchShell(
            arguments(["-native-test-pay-rate", "20", "EUR", "-native-test-life-profile", "US", "1990"]))
        checkPurchase("87660", in: app)
        let time = text("of your life", in: app)
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        let share = element("native.lifeShare", in: app)
        XCTAssertTrue(share.waitForExistence(timeout: shellTimeout), "A large cost must show its life-time share.")
        let pattern = #"[0-9]\.[0-9]+% to [0-9]\.[0-9]+%"#
        XCTAssertNotNil(share.label.range(of: pattern, options: .regularExpression), share.label)
        attach("Purchase check with the life-time share", app: app)
    }

    func testHiddenAmountsHideTheWorkTimeAndTheShare() {
        let app = launchShell(
            arguments(["-native-test-pay-rate", "20", "EUR", "-native-test-life-profile", "US", "1990"]))
        let toggle = app.buttons["shell.toolbar.amounts"]
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout))
        toggle.tap()
        checkPurchase("87660", in: app)
        XCTAssertTrue(text("Amounts are hidden", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(element("native.lifeShare", in: app).exists, "Hidden amounts must hide the share.")
        XCTAssertFalse(text("of your life", in: app).exists, "Hidden amounts must hide the work time.")
        XCTAssertFalse(text("% to", in: app).exists, "Hidden amounts must leave no percent.")
        attach("Purchase check with hidden amounts", app: app)
    }

    func testASmallCostShowsItsWorkTimeWithNoPercent() {
        let app = launchShell(
            arguments(["-native-test-pay-rate", "20", "EUR", "-native-test-life-profile", "US", "1990"]))
        checkPurchase("120", in: app)
        let time = app.staticTexts["6 hours of your life"]
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(element("native.lifeShare", in: app).exists, "A small cost shows no life-time percent.")
    }

    func testNoProfileShowsTheWorkTimeWithNoShare() {
        let app = launchShell(arguments(["-native-test-pay-rate", "20", "EUR"]))
        checkPurchase("87660", in: app)
        XCTAssertTrue(text("of your life", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(element("native.lifeShare", in: app).exists, "No profile gives no life-time share.")
    }
}
