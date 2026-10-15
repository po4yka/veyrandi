import XCTest

@MainActor
final class ShellNavigationTests: XCTestCase {
    func testAskAIPushesPageAndBackReturns() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        openAskAI(in: app)
        XCTAssertEqual(askAIContext(in: app).label, "Choose account context")
        XCTAssertTrue(app.navigationBars["Ask AI"].exists, "The page must show its title.")
        // Only an alert of the app shows here. A system permission prompt belongs to SpringBoard, so the review of
        // the diff covers it (design decision 16).
        XCTAssertEqual(app.alerts.count, 0, "No in-app alert may appear.")

        let back = app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch
        XCTAssertTrue(back.exists, "The page must show the system back control.")
        for identifier in ["shell.toolbar.avatar", "shell.toolbar.more", "shell.toolbar.add"] {
            XCTAssertTrue(
                app.shellElement(identifier).waitForNonExistence(timeout: shellTimeout),
                "The page must not inherit \(identifier)."
            )
        }

        back.tap()
        let root = app.navigationBars["Analytics"]
        XCTAssertTrue(root.waitForExistence(timeout: shellTimeout), "Back must show the Analytics root.")
        XCTAssertTrue(app.staticTexts["Cash flow"].exists, "Analytics must show its actual cash-flow content.")
        XCTAssertTrue(askAIContext(in: app).waitForNonExistence(timeout: shellTimeout), "The page must be gone.")
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    func testAskAIPageSurvivesATabChange() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        openAskAI(in: app)
        selectShellRoot(.overview, in: app)
        let overview = app.shellElement("native.accounts")
        XCTAssertTrue(overview.waitForExistence(timeout: shellTimeout), "Overview must show its root.")
        XCTAssertTrue(askAIContext(in: app).waitForNonExistence(timeout: shellTimeout), "Overview holds no page.")

        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(askAIContext(in: app).waitForExistence(timeout: shellTimeout), "The page must be on top again.")
    }

    func testAskAIPageSurvivesRotation() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }

        openAskAI(in: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true), "The window must turn to landscape.")
        XCTAssertTrue(askAIContext(in: app).waitForExistence(timeout: shellTimeout), "Landscape must keep the page.")
        XCTAssertTrue(app.navigationBars["Ask AI"].exists)

        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitForShellWindow(in: app, landscape: false), "The window must turn back to portrait.")
        XCTAssertTrue(askAIContext(in: app).waitForExistence(timeout: shellTimeout), "Portrait must keep the page.")
        XCTAssertTrue(app.navigationBars["Ask AI"].exists)
    }

    func testAddSheetKeepsSelectionAndOpenPage() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        openAskAI(in: app)
        selectShellRoot(.planning, in: app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        closeShellSheet(in: app)

        XCTAssertTrue(shellTabButton(.planning, in: app).isSelected, "Planning must stay selected.")
        let planning = app.shellElement("shell.root.planning")
        XCTAssertTrue(planning.waitForExistence(timeout: shellTimeout), "Planning must show its root.")
        XCTAssertTrue(app.buttons["native.budget.new"].exists, "Planning must retain its real budget command.")

        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(askAIContext(in: app).waitForExistence(timeout: shellTimeout), "The page must stay open.")
    }

    func testRussianAskAIMessage() async {
        let app = await launchAcceptedShell(ShellLaunch.russian)

        openAskAI(in: app)
        XCTAssertEqual(askAIContext(in: app).label, "Выберите счета для анализа")
    }

    /// Selects Analytics, activates Ask AI, and waits for the page.
    private func openAskAI(in app: XCUIApplication) {
        selectShellRoot(.analytics, in: app)
        let askAI = shellContextItem(.analytics, in: app)
        XCTAssertTrue(askAI.waitForExistence(timeout: shellTimeout), "Ask AI must exist on Analytics.")
        askAI.tap()
        XCTAssertTrue(askAIContext(in: app).waitForExistence(timeout: shellTimeout), "The Ask AI page must open.")
        let readiness = app.staticTexts.matching(
            NSPredicate(
                format: "identifier IN %@", ["native.analysis.readiness", "native.analysis.modelRuntime"] as NSArray)
        ).firstMatch
        XCTAssertTrue(readiness.waitForExistence(timeout: shellTimeout), "The actual model readiness must be shown.")
    }

    /// The existing context header belongs to the real account-summary request page.
    private func askAIContext(in app: XCUIApplication) -> XCUIElement {
        app.shellText("native.analysis.context")
    }
}
