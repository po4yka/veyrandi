import UIKit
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
        for _ in 0..<4 { guard !median.exists else { break }; app.swipeDown() }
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
        app.buttons["native.purchases.check.price.done"].tap()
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

        app.terminate(); app.launchArguments = launch + ["-native-test-no-animation"]; app.launch()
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

    func testTheOfferAndTheRussianProfilePassTheAuditAtTheLargestTextSize() throws {
        let offer = launchShell(arguments(offerWithRate + ShellLaunch.largestText))
        turnOnTime(in: offer)
        XCTAssertTrue(offer.buttons["native.longevity.offer.skip"].waitForExistence(timeout: shellTimeout))
        try offer.performAccessibilityAudit(for: ShellAccessibilityTests.enforced)
        attach("Profile offer at the largest text size", app: offer)
        offer.terminate()
        let app = launchShell(
            arguments(
                ["-native-test-life-profile", "DE", "1990"] + ShellLaunch.largestText, language: ShellLaunch.russian))
        openLongevity(in: app)
        let count = element("native.longevity.count", in: app)
        XCTAssertTrue(count.waitForExistence(timeout: shellTimeout))
        try app.performAccessibilityAudit(for: ShellAccessibilityTests.enforced)
        attach("Life-time estimate in Russian at the largest text size", app: app)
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
        pick("Projected (cohort table)", in: "native.longevity.basis", app: app)
        saveBirthYear("1990", in: app)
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
        lifeReveal(save, in: app, inSheet: true)
        save.tap()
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
    private var offerWithRate: [String] { ["-native-test-life-offer", "-native-test-pay-rate", "20", "EUR"] }

    @discardableResult private func turnOnTime(in app: XCUIApplication) -> XCUIElement {
        let time = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.longevity.offer.skip"].exists, "The launch offers no profile.")
        time.tap()
        return time
    }

    func testSkipTheOfferOfTheTimeUnit() {
        let launch = arguments(offerWithRate)
        let app = launchShell(launch)
        let time = turnOnTime(in: app)
        let skip = app.buttons["native.longevity.offer.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: shellTimeout), "The first use of Time must offer the profile.")
        XCTAssertFalse(app.switches.firstMatch.exists, "The offer asks for no optional input.")
        attach("Profile offer of the Time unit", app: app)
        skip.tap()
        XCTAssertTrue(skip.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(time.isSelected, "Skip keeps the Time unit.")
        attach("Time unit after Skip", app: app)
        let money = app.buttons["shell.unitSwitch.money"]
        money.tap()
        XCTAssertTrue(money.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        app.terminate(); app.launchArguments = launch + ["-native-test-no-animation"]; app.launch()
        turnOnTime(in: app)
        XCTAssertTrue(time.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        XCTAssertFalse(skip.waitForExistence(timeout: 2), "The offer shows once.")
        openLongevity(in: app)
        XCTAssertFalse(element("native.longevity.median", in: app).exists, "Skip saves no profile.")
    }

    func testASwipeAnswersTheOffer() {
        let app = launchShell(arguments(offerWithRate))
        let time = turnOnTime(in: app)
        let skip = app.buttons["native.longevity.offer.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: shellTimeout))
        let bar = app.navigationBars.containing(.button, identifier: "native.longevity.offer.skip").firstMatch
        bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
            forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        XCTAssertTrue(skip.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(time.isSelected)
        app.buttons["shell.unitSwitch.money"].tap()
        time.tap()
        XCTAssertTrue(time.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        XCTAssertFalse(skip.waitForExistence(timeout: 2), "The offer shows once.")
    }

    func testAcceptTheOfferAfterTheFirstEarningBasis() {
        let app = launchShell(arguments(["-native-test-life-offer"]))
        let time = turnOnTime(in: app)
        let rate = app.textFields["native.earningBasis.rate"]
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout))
        app.buttons["shell.unitSwitch.basis.close"].tap()
        XCTAssertTrue(rate.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(
            app.buttons["native.longevity.offer.skip"].waitForExistence(timeout: 2), "No basis gives no offer.")
        XCTAssertTrue(app.buttons["shell.unitSwitch.money"].isSelected)
        time.tap()
        lifeType("20", into: rate, in: app)
        app.buttons["native.earningBasis.save"].tap()
        let field = app.textFields["native.longevity.birthYear"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout), "The saved basis turns on Time and its offer.")
        field.tap()
        field.typeText("1990")
        app.buttons["native.longevity.offer.save"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(time.isSelected)
        openLongevity(in: app)
        XCTAssertTrue(element("native.longevity.median", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(element("native.longevity.count", in: app).exists)
    }
}
