import XCTest

@MainActor
final class NativePersonalFactsTests: XCTestCase {
    func testPrivacyOpensTheSmallPersonalFactsHub() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        openPersonalFacts(in: app)
        let equivalents = app.shellElement("native.personalFacts.equivalents")
        XCTAssertTrue(equivalents.waitForExistence(timeout: shellTimeout), "The hub must offer the equivalents.")
        attach("Personal facts hub", app: app)
        let rows = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.personalFacts.")
        ).allElementsBoundByIndex.map(\.identifier)
        XCTAssertEqual(
            Set(rows),
            [
                "native.personalFacts.equivalents", "native.personalFacts.income", "native.personalFacts.independence",
                "native.personalFacts.longevity", "native.personalFacts.saved", "native.personalFacts.sources",
                "native.personalFacts.timeRate",
            ],
            "The hub must show the equivalents, the rate, independence, the life-time estimate, and the statistics.")
        equivalents.tap()
        XCTAssertTrue(app.navigationBars["Purchase decisions"].waitForExistence(timeout: shellTimeout))
        attach("Equivalents from Personal facts", app: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(equivalents.waitForExistence(timeout: shellTimeout), "Back must return to the hub.")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(
            app.shellElement("native.settings.personalFacts").waitForExistence(timeout: shellTimeout),
            "Back must return to Privacy.")
        returnToSettingsRoot(in: app)
        closeShellSheet(in: app)

        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(app.segmentedControls["native.analytics.range"].waitForExistence(timeout: shellTimeout))
        for _ in 0..<12 { app.swipeUp() }
        XCTAssertFalse(app.staticTexts["Personal facts"].exists, "Analytics must not show Personal facts.")
    }

    func testPersonalFactsHubInRussianAtTheLargestTextSize() {
        let app = launchShell(
            ShellLaunch.russian + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
                + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openPersonalFacts(in: app)
        let equivalents = app.shellElement("native.personalFacts.equivalents")
        XCTAssertTrue(equivalents.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(equivalents.label.contains("Эквиваленты заработка и накоплений"), equivalents.label)
        XCTAssertTrue(equivalents.isHittable, "The row must stay reachable at the largest text size.")
        attach("Personal facts hub in Russian at the largest text size", app: app)
    }

    func testMoneyAndTimeTakesTheRateAndShowsTheTimeOfCosts() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        openPersonalFacts(in: app)
        app.shellElement("native.personalFacts.timeRate").tap()
        let basis = app.shellElement("native.timeRate.basis")
        let exchange = app.shellElement("native.timeRate.time")
        XCTAssertTrue(basis.waitForExistence(timeout: shellTimeout), "The page must offer the hourly rate.")
        XCTAssertFalse(exchange.exists, "The page must show no time without a rate.")
        attach("Money and time with no rate", app: app)

        basis.tap()
        let rate = app.textFields["native.earningBasis.rate"]
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout))
        rate.tap()
        rate.typeText("20")
        app.buttons["native.earningBasis.save"].tap()
        XCTAssertTrue(exchange.waitForExistence(timeout: shellTimeout), "A save must return to the page.")
        let latest = exchange.label
        XCTAssertTrue(latest.contains("of your life"), latest)
        attach("Money and time with a rate", app: app)

        let amount = app.textFields["native.timeRate.amount"]
        amount.tap()
        amount.typeText("1250")
        XCTAssertTrue(exchange.label.contains("7.8 work days of your life"), exchange.label)
        attach("Money and time of a typed amount", app: app)

        app.buttons["native.timeRate.cost"].firstMatch.tap()
        XCTAssertEqual(exchange.label, latest, "A cost must replace the entered amount.")
    }

    func testMoneyAndTimeShowsNoValueWhileAmountsAreHidden() {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
            ])
        app.buttons["shell.toolbar.amounts"].firstMatch.tap()
        openPersonalFacts(in: app)
        app.shellElement("native.personalFacts.timeRate").tap()
        let rate = app.shellElement("native.timeRate.perHour")
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout), "The hourly rate page must stay available.")
        XCTAssertFalse(rate.label.contains("20"), rate.label)
        for part in ["time", "amount", "minutes", "cost", "perDay", "perUnit"] {
            XCTAssertFalse(app.shellElement("native.timeRate.\(part)").exists, "Hidden amounts must remove \(part).")
        }
        attach("Money and time with hidden amounts", app: app)
    }

    private func openPersonalFacts(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        let row = app.shellElement("native.settings.personalFacts")
        for _ in 0..<8 { guard !(row.exists && row.isHittable) else { break }; app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "Privacy must offer Personal facts.")
        attach("Privacy with Personal facts", app: app)
        row.tap()
    }

    private func attach(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
