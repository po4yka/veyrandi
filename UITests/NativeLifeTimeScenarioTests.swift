import CoreGraphics
import XCTest

@MainActor
final class NativeLifeTimeScenarioTests: XCTestCase {
    private let scenario = ["-native-test-independence", "24000", "20000", "100000", "4", "0", "EUR"]

    private func launch(_ extra: [String], language: [String] = ShellLaunch.english) -> XCUIApplication {
        let app = launchShell(language + ["-native-test-store", UUID().uuidString, "-native-test-demo"] + extra)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        return app
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func attach(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func openPersonalFacts(_ row: String, page: String, in app: XCUIApplication, hideAmounts: Bool = false) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        if hideAmounts {
            let amounts = app.shellElement("shell.settings.amounts")
            XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
            setShellSwitch(amounts, to: "1")
        }
        openSettingsPage("privacy", in: app)
        let facts = app.shellElement("native.settings.personalFacts")
        for _ in 0..<8 { guard !(facts.exists && facts.isHittable) else { break }; app.swipeUp() }
        XCTAssertTrue(facts.waitForExistence(timeout: shellTimeout), "Privacy must offer Personal facts.")
        facts.tap()
        let link = app.shellElement(row)
        lifeReveal(link, in: app, inSheet: true)
        XCTAssertTrue(link.waitForExistence(timeout: shellTimeout), "Personal facts must offer \(row).")
        link.tap()
        XCTAssertTrue(element(page, in: app).waitForExistence(timeout: shellTimeout), "\(page) must open.")
    }

    private func openPurchaseCheck(price: String, in app: XCUIApplication) {
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let check = app.buttons["native.purchases.check"]
        lifeReveal(check, in: app)
        check.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        lifeType("Bike", into: app.textFields["native.purchases.check.name"], in: app)
        lifeType(price, into: app.textFields["native.purchases.check.price"], in: app)
    }

    func testPersonalFactsShowsTheTargetTheTimeAndTheDelayOfACost() {
        let app = launch(scenario)
        openPersonalFacts("native.personalFacts.independence", page: "native.independence", in: app)
        let target = element("native.independence.target", in: app)
        XCTAssertTrue(target.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(target.label.contains("€600,000"), target.label)
        XCTAssertFalse(target.label.contains("600,000.00"), target.label)
        XCTAssertTrue(element("native.independence.time", in: app).label.contains("25.0 years"))
        XCTAssertEqual(app.textFields["native.independence.withdrawal"].value as? String, "4")
        lifeType("2000", into: app.textFields["native.independence.cost"], in: app)
        let delay = element("native.independence.delay", in: app)
        XCTAssertTrue(delay.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(delay.label.contains("37 days later"), delay.label)
        attach("Financial independence, delay of 2,000", app)
    }

    func testTheScenarioSpeaksRussian() {
        let app = launch(scenario, language: ShellLaunch.russian)
        openPersonalFacts("native.personalFacts.independence", page: "native.independence", in: app)
        let time = element("native.independence.time", in: app)
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(time.label.contains("25,0 года"), time.label)
        lifeType("2000", into: app.textFields["native.independence.cost"], in: app)
        let delay = element("native.independence.delay", in: app)
        XCTAssertTrue(delay.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(delay.label.contains("на 37 дней позже"), delay.label)
        attach("Financial independence, Russian", app)
    }

    func testThePurchaseCheckShowsTheDelayWithTheRates() {
        let app = launch(scenario)
        openPurchaseCheck(price: "2000", in: app)
        let line = element("native.purchases.check.independence", in: app)
        lifeReveal(line, in: app, inSheet: true)
        XCTAssertTrue(line.waitForExistence(timeout: shellTimeout))
        for fragment in ["37 days later", "Withdrawal rate 4%", "real return 0%"] {
            XCTAssertTrue(line.label.contains(fragment), "\(fragment) in \(line.label)")
        }
        for fragment in ["24,000", "20,000", "100,000"] {
            XCTAssertFalse(line.label.contains(fragment), "\(fragment) in \(line.label)")
        }
        attach("Purchase check, financial independence", app)
    }

    func testThePurchaseCheckShowsTheSharesAsRowsUnderTheTime() {
        let app = launch(["-native-test-pay-rate", "20", "EUR", "-native-test-life-profile", "DE", "1980"])
        openPurchaseCheck(price: "87660", in: app)
        let time = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "of your life")).firstMatch
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
        let share = element("native.lifeShare", in: app)
        let healthy = app.staticTexts["Share of remaining healthy years"]
        XCTAssertTrue(share.waitForExistence(timeout: shellTimeout))
        let keyboard = app.keyboards.firstMatch
        let window = app.windows.firstMatch
        let top = keyboard.exists ? keyboard.frame.minY : window.frame.maxY
        let start = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: window.frame.midX, dy: top - 60))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -260)),
            withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(healthy.waitForExistence(timeout: shellTimeout))
        XCTAssertGreaterThanOrEqual(share.frame.minY, time.frame.maxY, "The share must be a row under the Time row.")
        XCTAssertGreaterThanOrEqual(healthy.frame.minY, share.frame.maxY)
        attach("Purchase check, share rows", app)
    }

    func testThePurchaseCheckOpensTheScenarioWhenNoneIsSet() {
        let app = launch([])
        openPurchaseCheck(price: "2000", in: app)
        let button = app.buttons["native.purchases.check.setScenario"]
        lifeReveal(button, in: app, inSheet: true)
        XCTAssertTrue(button.waitForExistence(timeout: shellTimeout))
        button.tap()
        XCTAssertTrue(element("native.independence", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.textFields["native.independence.spending"].exists)
        attach("Purchase check, set a scenario", app)
    }

    func testShowAmountsFromTheHiddenPage() {
        let app = launch(scenario)
        openPersonalFacts(
            "native.personalFacts.independence", page: "native.independence", in: app, hideAmounts: true)
        let show = app.buttons["native.independence.showAmounts"]
        XCTAssertTrue(show.waitForExistence(timeout: shellTimeout))
        attach("Financial independence, hidden with Show amounts", app)
        show.tap()
        let target = element("native.independence.target", in: app)
        XCTAssertTrue(target.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(target.label.contains("€600,000"), target.label)
        XCTAssertFalse(element("native.independence.hidden", in: app).exists)
    }

    func testHideAKnownDelay() {
        let app = launch(scenario)
        openPersonalFacts(
            "native.personalFacts.independence", page: "native.independence", in: app, hideAmounts: true)
        XCTAssertTrue(element("native.independence.hidden", in: app).waitForExistence(timeout: shellTimeout))
        for identifier in ["native.independence.target", "native.independence.spending", "native.independence.cost"] {
            XCTAssertFalse(element(identifier, in: app).exists, identifier)
        }
        attach("Financial independence, hidden", app)
        app.shellElement("shell.sheet.close").tap()
        openPurchaseCheck(price: "2000", in: app)
        let line = element("native.purchases.check.independence", in: app)
        lifeReveal(line, in: app, inSheet: true)
        XCTAssertTrue(line.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(line.label.contains("Amounts are hidden"), line.label)
        for fragment in ["later", "Withdrawal", "24,000"] {
            XCTAssertFalse(line.label.contains(fragment), "\(fragment) in \(line.label)")
        }
        attach("Purchase check, hidden", app)
    }

    func testHealthyYearsShowForAnApprovedCountry() {
        let app = launch(["-native-test-life-profile", "DE", "1980"])
        openPersonalFacts("native.personalFacts.longevity", page: "native.longevity", in: app)
        let healthy = element("native.longevity.healthy", in: app)
        lifeReveal(healthy, in: app, inSheet: true)
        XCTAssertTrue(healthy.waitForExistence(timeout: shellTimeout))
        XCTAssertNotNil(healthy.label.range(of: #"[0-9]+ years"#, options: .regularExpression), healthy.label)
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Eurostat is not responsible"))
                .firstMatch.exists)
        attach("Healthy years, Germany", app)
    }

    func testHealthyYearsAreUnavailableWithoutASourceAndTheEstimateStays() {
        let app = launch(["-native-test-life-profile", "US", "1990"])
        openPersonalFacts("native.personalFacts.longevity", page: "native.longevity", in: app)
        let gap = element("native.longevity.healthy.unavailable", in: app)
        lifeReveal(gap, in: app, inSheet: true)
        XCTAssertTrue(gap.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(gap.label.contains("No approved data covers this country"), gap.label)
        XCTAssertTrue(element("native.longevity.median", in: app).exists)
        attach("Healthy years, unavailable", app)
    }
}
