import XCTest

/// Task 4.4a: Personal facts open only from Settings › Privacy, and the hub holds only parts that work today.
@MainActor
final class NativePersonalFactsTests: XCTestCase {
    func testPrivacyOpensTheSmallPersonalFactsHub() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        openPersonalFacts(in: app)
        let equivalents = app.shellElement("native.personalFacts.equivalents")
        XCTAssertTrue(equivalents.waitForExistence(timeout: shellTimeout), "The hub must offer the equivalents.")
        attach("Personal facts hub", app: app)
        // The statistics session adds the income comparison, the saved facts, and the sources (85bf95a0).
        let rows = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.personalFacts.")
        ).allElementsBoundByIndex.map(\.identifier)
        XCTAssertEqual(
            Set(rows),
            [
                "native.personalFacts.equivalents", "native.personalFacts.income",
                "native.personalFacts.saved", "native.personalFacts.sources",
            ],
            "The hub must show the equivalents and the parts that read the statistics sources.")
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

        // Analytics has no Personal facts row.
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

    private func openPersonalFacts(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        let row = app.shellElement("native.settings.personalFacts")
        for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp() }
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
