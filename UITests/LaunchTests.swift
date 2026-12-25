import XCTest

@MainActor
final class LaunchTests: XCTestCase {
    func testEnglishLaunchShowsFiveTabsInOrder() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        assertShellTabs(["Overview", "Transactions", "Planning", "Capital", "Analytics"], selected: .overview, in: app)
        XCTAssertTrue(app.navigationBars["Overview"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            app.navigationBars["Overview"].staticTexts["Overview"].exists,
            "The large title must read Overview."
        )
    }

    func testRussianLaunchShowsRussianShell() async {
        let app = await launchAcceptedShell(ShellLaunch.russian)

        assertShellTabs(["Обзор", "Операции", "Планирование", "Капитал", "Аналитика"], selected: .overview, in: app)

        let add = app.shellElement("shell.toolbar.add")
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(add.label, "Добавить")

        let avatar = app.shellElement("shell.toolbar.avatar")
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(avatar.label, "Настройки · Личное")

        XCTAssertFalse(app.shellElement("shell.space.menu").exists, "No space name shows below the large title.")
        let period = app.buttons["native.overview.period"]
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout), "Overview shows the period row.")
        XCTAssertFalse((period.value as? String ?? "").isEmpty, "The selected period carries its name as the value.")

        add.tap()
        let close = app.shellElement("shell.sheet.close")
        XCTAssertTrue(close.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(close.label, "Закрыть", "The system Close control must have its Russian label, not Close.")
    }

    func testATabTapBeforeTheBookOpensKeepsTheTab() {
        let app = XCUIApplication(bundleIdentifier: "dev.po4yka.veyrandi")
        app.launchArguments =
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        app.launch()
        addTeardownBlock { app.terminate() }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.53, dy: 0.94)).tap()
        XCTAssertTrue(
            app.shellElement("shell.root.planning").waitForExistence(timeout: shellTimeout),
            "A tap on Planning while the example loads must open Planning.")
    }
}
