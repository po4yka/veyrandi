import XCTest

@MainActor
final class ShellNavigationTests: XCTestCase {
    func testAskAIPushesPageAndBackReturns() {
        let app = launchShell(ShellLaunch.english)

        openAskAI(in: app)
        XCTAssertEqual(askAIMessage(in: app).label, "Analysis is not available yet")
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
        let root = app.shellText(ShellRoot.analytics.emptyIdentifier)
        XCTAssertTrue(root.waitForExistence(timeout: shellTimeout), "Back must show the Analytics root.")
        XCTAssertTrue(askAIMessage(in: app).waitForNonExistence(timeout: shellTimeout), "The page must be gone.")
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    func testAskAIPageSurvivesATabChange() {
        let app = launchShell(ShellLaunch.english)

        openAskAI(in: app)
        selectShellRoot(.overview, in: app)
        let overview = app.shellText(ShellRoot.overview.emptyIdentifier)
        XCTAssertTrue(overview.waitForExistence(timeout: shellTimeout), "Overview must show its root.")
        XCTAssertTrue(askAIMessage(in: app).waitForNonExistence(timeout: shellTimeout), "Overview holds no page.")

        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(askAIMessage(in: app).waitForExistence(timeout: shellTimeout), "The page must be on top again.")
    }

    func testAskAIPageSurvivesRotation() {
        let app = launchShell(ShellLaunch.english)
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }

        openAskAI(in: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true), "The window must turn to landscape.")
        XCTAssertTrue(askAIMessage(in: app).waitForExistence(timeout: shellTimeout), "Landscape must keep the page.")
        XCTAssertTrue(app.navigationBars["Ask AI"].exists)

        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitForShellWindow(in: app, landscape: false), "The window must turn back to portrait.")
        XCTAssertTrue(askAIMessage(in: app).waitForExistence(timeout: shellTimeout), "Portrait must keep the page.")
        XCTAssertTrue(app.navigationBars["Ask AI"].exists)
    }

    func testAddSheetKeepsSelectionAndOpenPage() {
        let app = launchShell(ShellLaunch.english)

        openAskAI(in: app)
        selectShellRoot(.planning, in: app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        closeShellSheet(in: app)

        XCTAssertTrue(shellTabButton(.planning, in: app).isSelected, "Planning must stay selected.")
        let planning = app.shellText(ShellRoot.planning.emptyIdentifier)
        XCTAssertTrue(planning.waitForExistence(timeout: shellTimeout), "Planning must show its root.")

        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(askAIMessage(in: app).waitForExistence(timeout: shellTimeout), "The page must stay open.")
    }

    func testRussianAskAIMessage() {
        let app = launchShell(ShellLaunch.russian)

        openAskAI(in: app)
        XCTAssertEqual(askAIMessage(in: app).label, "Анализ пока недоступен")
    }

    /// Selects Analytics, activates Ask AI, and waits for the page.
    private func openAskAI(in app: XCUIApplication) {
        selectShellRoot(.analytics, in: app)
        let askAI = shellContextItem(.analytics, in: app)
        XCTAssertTrue(askAI.waitForExistence(timeout: shellTimeout), "Ask AI must exist on Analytics.")
        askAI.tap()
        XCTAssertTrue(askAIMessage(in: app).waitForExistence(timeout: shellTimeout), "The Ask AI page must open.")
    }

    /// The message text of the page, read from `staticTexts`, because on iOS 26.5 the first element with the
    /// identifier is its image.
    private func askAIMessage(in app: XCUIApplication) -> XCUIElement {
        app.shellText("shell.askAI.unavailable")
    }
}
