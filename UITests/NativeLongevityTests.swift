import UIKit
import XCTest

@MainActor
final class NativeLongevityTests: XCTestCase {
    private func arguments(_ extra: [String] = [], language: [String] = ShellLaunch.english) -> [String] {
        language + ["-native-test-store", UUID().uuidString, "-native-test-demo"] + extra
    }

    private func openPersonalFacts(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        let facts = app.shellElement("native.settings.personalFacts")
        for _ in 0..<8 { guard !(facts.exists && facts.isHittable) else { break }; app.swipeUp() }
        XCTAssertTrue(facts.waitForExistence(timeout: shellTimeout), "Privacy must offer Personal facts.")
        facts.tap()
    }

    private func openLongevity(in app: XCUIApplication) {
        openPersonalFacts(in: app)
        let row = app.shellElement("native.personalFacts.longevity")
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "Personal facts must offer the life-time estimate.")
        row.tap()
        XCTAssertTrue(app.shellElement("native.longevity").waitForExistence(timeout: shellTimeout))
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

    private func saveBirthYear(_ year: String, country: String? = "US", in app: XCUIApplication) {
        if let country { lifeCountry(country, in: app) }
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
        for _ in 0..<4 { guard !median.exists else { break }; app.swipeDown() }
        XCTAssertTrue(median.exists, "The group estimate stays with a hidden count.")

        restartShell(app, launch + ["-native-test-no-animation"])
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
        let field = app.textFields["native.longevity.birthYear"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        lifeReveal(field, in: app, inSheet: true)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 1)).withOffset(CGVector(dx: 8, dy: 8)).tap()
        XCTAssertTrue(
            app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout),
            "A tap below the birth year must start the entry.")
        XCTAssertTrue(field.exists, "A tap below the birth year must not open the country list.")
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
        let pattern =
            #"^примерно [0-9]{1,2}.[0-9]{3} (день|дня|дней)\. Диапазон от [0-9]+ до [0-9]+ (года|лет), расчёт .+$"#
        XCTAssertNotNil(count.label.range(of: pattern, options: .regularExpression), count.label)
        XCTAssertTrue(element("native.longevity.group", in: app).label.contains("Германия"))
        attach("Life-time estimate in Russian", app: app)
        element("native.longevity.detail", in: app).tap()
        XCTAssertTrue(text("Данные адаптированы", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(text("World Population Prospects 2024", in: app).exists)
        attach("Sources and method in Russian", app: app)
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
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let pay = app.buttons["native.settings.about.averagePay"]
        lifeReveal(pay, in: app, inSheet: true)
        pay.tap()
        let credit = element("native.settings.about.averagePay.text", in: app)
        XCTAssertTrue(credit.waitForExistence(timeout: shellTimeout), "About must credit the average pay sources.")
        XCTAssertTrue(credit.label.contains("DSD_EARNINGS@AV_AN_WAGE") && credit.label.contains("Geostat"))
        attach("Average pay attribution in About", app: app)
    }

    func testTheFormShowsTheAveragePayOfTheSelectedCountry() {
        let app = launchShell(arguments())
        openLongevity(in: app)
        let pay = element("native.longevity.averagePay", in: app)
        let missing = element("native.longevity.averagePay.unavailable", in: app)
        lifeReveal(app.buttons["native.longevity.save"], in: app, inSheet: true)
        XCTAssertFalse(pay.exists || missing.exists, "A form with no country has no average pay.")
        for (country, label, value, source) in [
            ("GB", "Average pay a year", "£46,511", "OECD, 2025. Full-time work, before tax."),
            ("GE", "Average pay a month", "GEL\u{a0}2,165", "Geostat, 2025. All employees."),
        ] {
            lifeCountry(country, in: app)
            let footer = element("native.longevity.averagePay.source", in: app)
            lifeReveal(footer, in: app, inSheet: true)
            XCTAssertTrue(pay.label.contains(label) && pay.label.contains(value), pay.label)
            XCTAssertEqual(footer.label, source)
            attach("Average pay of \(country)", app: app)
            let card = app.buttons["native.longevity.country"]
            for _ in 0..<4 { guard !(card.exists && card.isHittable) else { break }; app.swipeDown() }
            XCTAssertFalse(
                element("native.longevity.median", in: app).exists, "A selection must not change the profile.")
        }
        lifeCountry("CY", in: app)
        lifeReveal(missing, in: app, inSheet: true)
        XCTAssertTrue(missing.label.contains("No approved data covers this country"), missing.label)
        XCTAssertFalse(pay.exists, "A country with no row has no value.")
        attach("Average pay of a country with no data", app: app)
    }

    private func assertNoShare(under time: XCUIElement, in app: XCUIApplication, _ message: String) {
        revealInSheet(app.staticTexts["Similar purchases in 90 days"], in: app)
        XCTAssertTrue(time.exists, "The Time row must stay on the screen with the last detail.")
        XCTAssertFalse(element("native.lifeShare", in: app).exists, message)
    }

    func testALargeCostShowsItsShareAndHiddenAmountsHideIt() {
        let app = launchShell(
            arguments(["-native-test-pay-rate", "20", "EUR", "-native-test-life-profile", "US", "1990"]))
        checkPurchase("87660", in: app)
        let time = text("of your life", in: app)
        revealInSheet(time, in: app)
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        let share = element("native.lifeShare", in: app)
        revealInSheet(share, in: app)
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
        let masked = app.staticTexts["Amounts are hidden"]
        revealInSheet(masked, in: app)
        XCTAssertTrue(masked.waitForExistence(timeout: shellTimeout))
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
        revealInSheet(time, in: app)
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        assertNoShare(under: time, in: app, "A small cost shows no life-time percent.")
    }

    func testNoProfileShowsTheWorkTimeWithNoShare() {
        let app = launchShell(arguments(["-native-test-pay-rate", "20", "EUR"]))
        checkPurchase("87660", in: app)
        let time = text("of your life", in: app)
        revealInSheet(time, in: app)
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        assertNoShare(under: time, in: app, "No profile gives no life-time share.")
    }

    private func openCustomization(in app: XCUIApplication) {
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForExistence(timeout: shellTimeout))
    }

    private func closeCustomization(_ button: String, in app: XCUIApplication) {
        app.buttons["native.overview.customize." + button].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
    }

    func testWithNoProfileTheDayCountBlockIsNotOffered() {
        let app = launchShell(arguments())
        openCustomization(in: app)
        let list = app.shellElement("native.overview.customization")
        for _ in 0..<6 { list.swipeUp() }
        XCTAssertTrue(app.buttons["native.overview.add.capital"].exists, "The list of blocks to add must be in view.")
        XCTAssertFalse(app.buttons["native.overview.add.dayCount"].exists, "No profile offers no day-count block.")
        XCTAssertFalse(app.buttons["native.overview.hide.dayCount"].exists)
        closeCustomization("cancel", in: app)
        for _ in 0..<6 { app.swipeUp() }
        XCTAssertFalse(element("native.overview.dayCount", in: app).exists)
    }

    func testTheDayCountBlockIsAddedOnceAndCanBeHiddenAndMoved() async {
        let launch = arguments(["-native-test-life-profile", "US", "1990"])
        let app = launchShell(launch)
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let block = element("native.overview.dayCount", in: app)
        lifeReveal(block, in: app)
        XCTAssertTrue(block.waitForExistence(timeout: shellTimeout), "The first estimate must add the block.")
        let pattern =
            #"^Life-time estimate\. about [0-9]{1,2},[0-9]{3} days\. Range [0-9]+ to [0-9]+ years, calculated .+$"#
        XCTAssertNotNil(block.label.range(of: pattern, options: .regularExpression), block.label)
        attach("Overview with the day-count block", app: app)
        for _ in 0..<8 { app.swipeDown() }

        openCustomization(in: app)
        let hide = app.buttons["native.overview.hide.dayCount"]
        lifeReveal(hide, in: app, inSheet: true)
        XCTAssertTrue(hide.waitForExistence(timeout: shellTimeout))
        hide.tap()
        closeCustomization("done", in: app)
        for _ in 0..<6 { app.swipeUp() }
        XCTAssertFalse(block.exists, "A hidden block leaves Overview.")

        restartShell(app, launch + ["-native-test-no-animation"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        for _ in 0..<6 { app.swipeUp() }
        XCTAssertFalse(block.exists, "The app must not add the block again after the person hides it.")
        for _ in 0..<8 { app.swipeDown() }

        openCustomization(in: app)
        let show = app.buttons["native.overview.show.dayCount"]
        lifeReveal(show, in: app, inSheet: true)
        XCTAssertTrue(show.waitForExistence(timeout: shellTimeout), "The hidden block stays in the layout.")
        show.tap()
        let row = app.shellElement("native.overview.customization").cells.containing(
            .button, identifier: "native.overview.hide.dayCount"
        ).firstMatch
        let menu = row.buttons["Move block"]
        lifeReveal(menu, in: app, inSheet: true)
        guard await waitForNativeAction(menu, in: app) else {
            XCTFail("The day-count row must expose its Move block menu")
            return
        }
        menu.tap()
        let moveToTop = app.buttons["Move to top"]
        if !moveToTop.waitForExistence(timeout: 5) { menu.tap() }
        XCTAssertTrue(moveToTop.waitForExistence(timeout: shellTimeout))
        moveToTop.tap()
        closeCustomization("done", in: app)
        lifeReveal(block, in: app)
        XCTAssertTrue(block.waitForExistence(timeout: shellTimeout), "The shown block returns to Overview.")
        block.tap()
        XCTAssertTrue(app.shellElement("native.longevity").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(element("native.longevity.count", in: app).exists)
    }

    func testACostOf120ShowsOneUnitInTheRowAndBothInTheDetailWithNoProfile() {
        let book = NativeTestBook(currency: "EUR").account("Main card", opening: "500").expense("120", note: "Shoes")
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-pay-rate", "20", "EUR"]
                + book.launchArguments)
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellRootControl(.transactions).tap()
        func row(_ fragment: String) -> XCUIElement {
            app.descendants(matching: .any).matching(
                NSPredicate(
                    format: "identifier BEGINSWITH %@ AND identifier != %@ AND identifier != %@ AND label CONTAINS %@",
                    "native.transaction.", "native.transaction.amount", "native.transaction.lifeTime", fragment)
            ).firstMatch
        }
        let money = row("120.00")
        XCTAssertTrue(money.waitForExistence(timeout: shellTimeout), "The money unit shows 120 in the row.")
        XCTAssertFalse(money.label.contains("hours"), money.label)
        money.tap()
        let time = element("native.transaction.lifeTime", in: app)
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(time.label, "6 hours of your life")
        XCTAssertTrue(text("120.00", in: app).exists, "The detail shows the amount.")
        XCTAssertFalse(element("native.lifeShare", in: app).exists, "No profile shows no percentage.")
        XCTAssertFalse(text("%", in: app).exists)
        attach("Record detail of 120 in the money unit, no profile", app: app)
        if UIDevice.current.userInterfaceIdiom == .phone { app.navigationBars.buttons.element(boundBy: 0).tap() }

        app.shellRootControl(.overview).tap()
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        app.shellRootControl(.transactions).tap()
        let hours = row("6 hours")
        XCTAssertTrue(hours.waitForExistence(timeout: shellTimeout), "The life-time unit shows 6 hours in the row.")
        XCTAssertFalse(hours.label.contains("120"), hours.label)
        hours.tap()
        let amount = element("native.transaction.amount", in: app)
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(amount.label.contains("120.00"), amount.label)
        XCTAssertFalse(element("native.lifeShare", in: app).exists)
        attach("Record detail of 120 in the life-time unit, no profile", app: app)
        if UIDevice.current.userInterfaceIdiom == .phone { app.navigationBars.buttons.element(boundBy: 0).tap() }

        app.shellRootControl(.overview).tap()
        for _ in 0..<6 { app.swipeUp() }
        XCTAssertFalse(element("native.overview.dayCount", in: app).exists, "No profile shows no counter.")
    }

    func testTheLeadSummaryStylesTheExpenseTimeAndSpeaksItOnce() {
        let app = launchShell(
            arguments(["-native-test-pay-rate", "20", "EUR", "-native-test-life-profile", "US", "1990"]))
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        let card = app.buttons["summary.difference"]
        let spoken = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", "of your life"), object: card)
        XCTAssertEqual(XCTWaiter.wait(for: [spoken], timeout: shellTimeout), .completed)
        XCTAssertEqual(card.label.components(separatedBy: "of your life").count, 2, card.label)
        attach("Overview lead with the period chip", app: app)
    }

    func testTheLifeTimeScreensPassTheAudit() throws {
        let app = launchShell(arguments(["-native-test-life-profile", "US", "1990"]))
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let block = element("native.overview.dayCount", in: app)
        lifeReveal(block, in: app)
        XCTAssertTrue(block.waitForExistence(timeout: shellTimeout))
        XCTAssertGreaterThanOrEqual(block.frame.height, 44)
        try app.performAccessibilityAudit(for: ShellAccessibilityTests.enforced)
        block.tap()
        XCTAssertTrue(app.shellElement("native.longevity").waitForExistence(timeout: shellTimeout))
        try app.performAccessibilityAudit(for: ShellAccessibilityTests.enforced)
        element("native.longevity.detail", in: app).tap()
        XCTAssertTrue(element("native.longevity.attribution", in: app).waitForExistence(timeout: shellTimeout))
        try app.performAccessibilityAudit(for: ShellAccessibilityTests.enforced)
    }

    func testTheRussianProfilePassesTheAuditAtTheLargestTextSize() throws {
        let app = launchShell(
            arguments(
                ["-native-test-life-profile", "DE", "1990"] + ShellLaunch.largestText, language: ShellLaunch.russian))
        openLongevity(in: app)
        let count = element("native.longevity.count", in: app)
        XCTAssertTrue(count.waitForExistence(timeout: shellTimeout))
        try app.performAccessibilityAudit(for: ShellAccessibilityTests.enforced)
        attach("Life-time estimate in Russian at the largest text size", app: app)
        lifeReveal(element("native.longevity.averagePay.source", in: app), in: app, inSheet: true)
        try app.performAccessibilityAudit(for: ShellAccessibilityTests.enforced)
        attach("Average pay in Russian at the largest text size", app: app)
    }
}

extension NativeLongevityTests {
    private func pick(_ option: String, in picker: String, app: XCUIApplication) {
        let control = element(picker, in: app)
        lifeReveal(control, in: app, inSheet: true)
        control.tap()
        let item = app.buttons[option].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout), "The \(picker) picker must offer \(option).")
        item.tap()
    }

    func testProjectedMortalityNamesTheProjectionYears() {
        let app = launchShell(arguments())
        openLongevity(in: app)
        lifeCountry("US", in: app)
        pick("Projected (cohort table)", in: "native.longevity.basis", app: app)
        saveBirthYear("1990", country: nil, in: app)
        let detail = element("native.longevity.detail", in: app)
        for _ in 0..<4 { guard !detail.exists else { break }; app.swipeDown() }
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout), "A saved profile must open its detail.")
        detail.tap()
        XCTAssertTrue(text("Projected (cohort table)", in: app).waitForExistence(timeout: shellTimeout))
        let cohort = element("native.longevity.cohort", in: app)
        lifeReveal(cohort, in: app, inSheet: true)
        XCTAssertTrue(cohort.label.contains("from 2024 to 2100"), cohort.label)
        attach("Sources and method with projected mortality", app: app)
    }

    func testANationalSourceAndANewerRetrievedTable() {
        let app = launchShell(
            arguments(["-native-test-life-profile", "DE", "1990", "-native-test-life-retrieval", "newer"]))
        openLongevity(in: app)
        pick("Eurostat", in: "native.longevity.source", app: app)
        let save = app.buttons["native.longevity.save"]
        lifeReveal(element("native.longevity.averagePay", in: app), in: app, inSheet: true)
        save.tap()
        XCTAssertTrue(save.wait(for: \.isEnabled, toEqual: false, timeout: shellTimeout), "The profile must be saved.")
        let detail = element("native.longevity.detail", in: app)
        for _ in 0..<4 { guard !detail.exists else { break }; app.swipeDown() }
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
        detail.tap()
        XCTAssertTrue(text("demo_mlifetable", in: app).waitForExistence(timeout: shellTimeout))
        let bundled = element("native.longevity.freshness", in: app)
        lifeReveal(bundled, in: app, inSheet: true)
        XCTAssertEqual(bundled.label, "Bundled with the app")
        let check = element("native.longevity.check", in: app)
        lifeReveal(check, in: app, inSheet: true)
        check.tap()
        let result = element("native.longevity.checkResult", in: app)
        XCTAssertTrue(result.waitForExistence(timeout: shellTimeout), "The check must state its result.")
        XCTAssertEqual(result.label, "A newer table is now in use.")
        let freshness = element("native.longevity.freshness", in: app)
        for _ in 0..<4 { guard !(freshness.exists && freshness.isHittable) else { break }; app.swipeDown() }
        XCTAssertTrue(freshness.label.hasPrefix("Retrieved on"), freshness.label)
        attach("Eurostat table after a newer release", app: app)
    }
}

extension NativeLongevityTests {
    private func setUpToTheLifeQuestions(rate: String? = nil, _ extra: [String] = []) async -> XCUIApplication {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-life-offer"] + extra)
        guard await chooseSetupCurrency("EUR", in: app), await typeSetupOpening("100", in: app) else { return app }
        app.buttons["native.setup.save"].tap()
        let next = app.buttons["native.setup.continue"]
        XCTAssertTrue(next.waitForExistence(timeout: shellTimeout), "The account must be saved.")
        revealSetup(next, in: app)
        next.tap()
        let field = app.textFields["native.setup.rate"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        if let rate {
            guard typeInSetup(rate, into: field, in: app) else { return app }
            next.tap()
            XCTAssertTrue(element("native.setup.price", in: app).waitForExistence(timeout: shellTimeout))
            waitForSetupPage(in: app)
            next.tap()
        } else {
            app.buttons["native.setup.skip"].doubleTap()
        }
        XCTAssertTrue(app.buttons["native.setup.country"].waitForExistence(timeout: shellTimeout))
        return app
    }

    func testTheExampleShowsNoLifeQuestions() {
        let app = launchShell(arguments(["-native-test-life-offer"]))
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.scrollViews["native.setup.page"].exists)
        XCTAssertFalse(app.buttons["native.setup.country"].exists)
    }

    func testSkipTheLifeQuestionsOfTheSetup() async {
        let app = await setUpToTheLifeQuestions(rate: "20")
        XCTAssertFalse(app.switches.firstMatch.exists, "The setup asks for no optional input.")
        attach("Country of the setup", app: app)
        app.buttons["native.setup.skip"].tap()
        XCTAssertEqual(
            pollUntil { app.staticTexts["native.setup.title"].label == "Your book is ready" }, .completed)
        app.buttons["native.setup.continue"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openLongevity(in: app)
        XCTAssertFalse(element("native.longevity.median", in: app).exists, "Skip saves no profile.")
        restartShell(app)
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.scrollViews["native.setup.page"].exists, "The setup asks once.")
        let time = app.buttons["shell.unitSwitch.time"]
        time.tap()
        XCTAssertTrue(time.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        XCTAssertFalse(
            app.buttons["native.setup.country"].waitForExistence(timeout: 2), "The Time unit asks no life question.")
        openPersonalFacts(in: app)
        app.shellElement("native.personalFacts.timeRate").tap()
        let hour = app.shellElement("native.timeRate.time")
        XCTAssertTrue(hour.waitForExistence(timeout: shellTimeout), "The setup must store the hourly rate.")
        XCTAssertTrue(hour.label.contains("20.00 euros") && hour.label.contains("1 hour"), hour.label)
    }

    func testATerritoryWithNoLifeTableSaysSoBeforeAndAfterSave() {
        let app = launchShell(arguments(["-native-test-life-profile", "US", "1990"]))
        openLongevity(in: app)
        let median = element("native.longevity.median", in: app)
        XCTAssertTrue(median.waitForExistence(timeout: shellTimeout))
        let note = element("native.longevity.noTable", in: app)
        XCTAssertFalse(note.exists, "A country with a life table needs no message.")
        lifeCountry("AQ", in: app)
        XCTAssertTrue(note.waitForExistence(timeout: shellTimeout), "The form must say it before Save.")
        XCTAssertEqual(note.label, "No estimate for this country.")
        let save = app.buttons["native.longevity.save"]
        lifeReveal(save, in: app, inSheet: true)
        save.tap()
        XCTAssertTrue(save.wait(for: \.isEnabled, toEqual: false, timeout: shellTimeout), "The profile must be saved.")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.shellElement("native.personalFacts.longevity").tap()
        XCTAssertTrue(note.waitForExistence(timeout: shellTimeout), "The message stays after Save.")
        XCTAssertFalse(median.exists, "Save removes the earlier estimate.")
        attach("Territory with no life table", app: app)
        lifeCountry("DE", in: app)
        XCTAssertTrue(note.waitForNonExistence(timeout: shellTimeout), "A country with a table removes the message.")
    }

    func testVoiceOverSpeaksThatACountryHasNoEstimate() throws {
        let app = launchShell(arguments())
        openLongevity(in: app)
        try expectSpokenNote(after: app.buttons["native.longevity.country"], in: app)
    }

    private func expectSpokenNote(after country: XCUIElement, in app: XCUIApplication) throws {
        country.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap()
        search.typeText("Antarctica")
        let row = app.buttons["native.longevity.country.AQ"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        let voiceOver = XCUIDevice.shared.voiceOverService
        try voiceOver.enable()
        defer { try? voiceOver.disable() }
        var spoken: [String] = []
        func hears(_ words: String?) -> Bool {
            let result = pollUntil {
                if let line = try? voiceOver.currentSpeech().utterance, line != spoken.last { spoken.append(line) }
                guard let words else { return !spoken.isEmpty }
                return spoken.last?.contains(words) == true
            }
            return result == .completed
        }
        XCTAssertTrue(hears(nil), "VoiceOver must run before the first touch.")
        row.tap()
        XCTAssertTrue(hears("Antarctica Button"), "The first touch must select the row: \(spoken)")
        row.doubleTap()
        XCTAssertTrue(
            hears("No estimate for this country"), "VoiceOver must speak the message after the selection: \(spoken)")
        XCTAssertTrue(country.exists, "The list must close.")
    }

    func testVoiceOverSpeaksThatACountryHasNoEstimateInTheSetup() async throws {
        let app = await setUpToTheLifeQuestions()
        try expectSpokenNote(after: app.buttons["native.setup.country"], in: app)
    }

    func testAnswerTheLifeQuestionsOfTheSetup() async {
        let app = await setUpToTheLifeQuestions()
        let next = app.buttons["native.setup.continue"]
        let reason = app.staticTexts["native.setup.continue.reason"]
        XCTAssertFalse(next.isEnabled)
        XCTAssertEqual(reason.label, "Select a country.")
        let row = app.buttons["native.setup.country"]
        XCTAssertTrue(waitForSettled([row, next]))
        let place = row.frame
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)).tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(
            search.waitForExistence(timeout: shellTimeout),
            "A tap in the free part of the card must open the country list.")
        search.tap(); search.typeText("Antarctica")
        let antarctica = app.buttons["native.longevity.country.AQ"].firstMatch
        XCTAssertTrue(antarctica.waitForExistence(timeout: shellTimeout))
        antarctica.tap()
        XCTAssertTrue(search.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(
            pollUntil { reason.exists && reason.label == "No estimate for this country." }, .completed,
            "The question must say it after the selection.")
        XCTAssertTrue(next.isEnabled, "The person can continue with this country.")
        XCTAssertTrue(waitForSettled([row, next]))
        XCTAssertEqual(row.frame, place, "The message must not move the page.")
        attach("Setup with a territory with no life table", app: app)
        row.tap()
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap(); search.typeText("Georgia")
        let georgia = app.buttons["native.longevity.country.GE"].firstMatch
        XCTAssertTrue(georgia.waitForExistence(timeout: shellTimeout))
        georgia.tap()
        XCTAssertTrue(search.waitForNonExistence(timeout: shellTimeout), "A selection must return to the question.")
        XCTAssertTrue(row.label.contains("Georgia"))
        XCTAssertFalse(reason.exists, "A selection must remove the message.")
        XCTAssertFalse(text("Average pay", in: app).exists, "The setup has no average pay.")
        next.tap()
        let birth = element("native.setup.birth", in: app)
        XCTAssertTrue(birth.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(reason.label, "Enter a birth year that gives an age from 0 to 110.")
        birth.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)).tap()
        let year = birth.value as? String
        XCTAssertTrue(next.isEnabled)
        app.buttons["native.setup.back"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Georgia"), "The way back keeps the country.")
        next.tap()
        XCTAssertTrue(birth.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(birth.value as? String, year, "The way back keeps the birth year.")
        next.tap()
        let title = app.staticTexts["native.setup.title"]
        XCTAssertEqual(pollUntil { title.label.hasSuffix("probably remain") }, .completed)
        attach("Estimate of the setup", app: app)
        next.tap()
        XCTAssertEqual(pollUntil { title.label == "Your book is ready" }, .completed)
        next.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openLongevity(in: app)
        XCTAssertTrue(element("native.longevity.median", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(element("native.longevity.count", in: app).exists)
    }

    func testTheSetupPagesPassTheAudit() async throws {
        try await auditSetup([], name: "Setup")
    }

    func testTheSetupPagesPassTheAuditAtTheLargestTextSize() async throws {
        try await auditSetup(ShellLaunch.largestText, name: "Setup at the largest text")
    }

    func testInLandscapeTheButtonOfTheSetupCoversNoAnswer() {
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-life-offer"])
        let title = app.staticTexts["native.setup.title"]
        let next = app.buttons["native.setup.continue"]
        XCTAssertTrue(next.waitForExistence(timeout: shellTimeout))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true), "The window must turn to landscape.")
        func expect(_ page: String, step: Int, _ button: XCUIElement) {
            XCTAssertEqual(pollUntil { title.label == page }, .completed, "\(page): \(title.label)")
            waitForSetupPage(in: app)
            attach("Setup in landscape: \(page)", app: app)
            XCTAssertEqual(app.shellElement("native.setup.progress").label, "\(step) of 11", page)
            let answers = app.scrollViews["native.setup.page"].frame
            XCTAssertFalse(button.frame.intersects(answers), "\(page): \(button.frame) covers \(answers)")
            XCTAssertTrue(button.isHittable, page)
        }
        expect("Choose your color", step: 1, next)
        next.tap()
        expect("Which currency do you use?", step: 2, next)
        app.buttons["EUR"].firstMatch.tap()
        next.tap()
        expect("Where is your money?", step: 3, next)
        app.buttons["native.setup.type.bank"].tap()
        next.tap()
        let save = app.buttons["native.setup.save"]
        guard typeInSetup("100", into: app.textFields["native.setup.opening"], in: app) else { return }
        expect("How much is there now?", step: 4, save)
        save.tap()
        expect("Bank is open", step: 5, next)
    }

    private func auditSetup(_ size: [String], name: String) async throws {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-life-offer"] + size)
        let title = app.staticTexts["native.setup.title"]
        let next = app.buttons["native.setup.continue"]
        var step = 0
        func audit(_ page: String) throws {
            XCTAssertEqual(pollUntil { title.label == page }, .completed, "\(page): \(title.label)")
            step += 1
            XCTAssertEqual(app.shellElement("native.setup.progress").label, "\(step) of 11", page)
            waitForSetupPage(in: app)
            attach("\(name): \(page)", app: app)
            try app.performAccessibilityAudit(for: ShellAccessibilityTests.enforced)
        }
        func advance() { revealSetup(next, in: app); next.tap() }
        try audit("Choose your color")
        advance()
        try audit("Which currency do you use?")
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        try audit("Where is your money?")
        guard await typeSetupOpening("100", in: app) else { return }
        try audit("How much is there now?")
        revealSetup(app.buttons["native.setup.save"], in: app)
        app.buttons["native.setup.save"].tap()
        try audit("Bank is open")
        advance()
        try audit("What do you earn in one hour?")
        let rate = app.textFields["native.setup.rate"]
        guard typeInSetup("20", into: rate, in: app) else { return }
        advance()
        XCTAssertTrue(element("native.setup.price", in: app).waitForExistence(timeout: shellTimeout))
        try audit(title.label)
        advance()
        try audit("Where do you live?")
        let country = app.buttons["native.setup.country"]
        revealSetup(country, in: app)
        country.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap(); search.typeText("Georgia")
        app.buttons["native.longevity.country.GE"].firstMatch.tap()
        XCTAssertTrue(search.waitForNonExistence(timeout: shellTimeout))
        advance()
        try audit("When were you born?")
        let birth = element("native.setup.birth", in: app)
        revealSetup(birth, in: app)
        birth.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)).tap()
        advance()
        XCTAssertEqual(pollUntil { title.label.hasSuffix("probably remain") }, .completed)
        try audit(title.label)
        app.buttons["native.setup.skip"].tap()
        try audit("Your book is ready")
    }
}
