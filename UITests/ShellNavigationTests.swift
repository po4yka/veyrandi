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

    func testRussianAnalysisCommandsAtDefaultTextSize() async {
        await assertRussianAnalysisCommands(arguments: ShellLaunch.russian)
    }

    func testRussianAnalysisCommandsAtLargestTextSize() async {
        await assertRussianAnalysisCommands(arguments: ShellLaunch.russian + ShellLaunch.largestText)
    }

    private func assertRussianAnalysisCommands(arguments: [String]) async {
        XCUIDevice.shared.orientation = .portrait
        addTeardownBlock { restoreShellPortrait() }
        let app = await launchAcceptedShell(arguments)
        selectShellRoot(.analytics, in: app)
        let askAI = shellContextItem(.analytics, in: app)
        XCTAssertTrue(askAI.waitForExistence(timeout: shellTimeout))
        askAI.tap()

        let language = app.shellElement("native.analysis.language")
        XCTAssertTrue(language.waitForExistence(timeout: shellTimeout))
        showAnalysisCommand(language, in: app)
        let languageReady = await waitForNativeAction(language, in: app)
        XCTAssertTrue(languageReady)
        // A Russian interface starts the analysis in Russian.
        XCTAssertTrue((language.label + " " + String(describing: language.value)).contains("Русский"))
        attachAnalysisCommand(language, named: "Russian analysis language before selection", in: app)
        language.tap()
        for title in ["Английский", "Русский"] {
            let choice = app.buttons.matching(NSPredicate(format: "label == %@", title))
            XCTAssertEqual(choice.count, 1, "Both analysis languages must use their complete Russian titles.")
            XCTAssertTrue(choice.firstMatch.isHittable)
            XCTAssertTrue(app.windows.firstMatch.frame.contains(choice.firstMatch.frame))
        }
        attachAnalysisCommand(app.buttons["Английский"], named: "Russian analysis language menu", in: app)
        app.buttons["Английский"].tap()
        let selectionReady = await waitForNativeAction(language, in: app)
        XCTAssertTrue(selectionReady)
        XCTAssertTrue((language.label + " " + String(describing: language.value)).contains("Английский"))

        let recheck = app.buttons.matching(NSPredicate(format: "label == %@", "Проверить ещё раз"))
        showAnalysisCommand(recheck.firstMatch, in: app)
        XCTAssertEqual(recheck.count, 1)
        let recheckReady = await waitForNativeAction(recheck.firstMatch, in: app)
        XCTAssertTrue(recheckReady)
        attachAnalysisCommand(recheck.firstMatch, named: "Russian analysis readiness command", in: app)
        let question = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Вопрос"))
        showAnalysisCommand(question.firstMatch, in: app)
        XCTAssertEqual(question.count, 1)
        XCTAssertFalse(question.firstMatch.label.contains("Question"))
        attachAnalysisCommand(question.firstMatch, named: "Russian analysis question command", in: app)
        let back = app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch
        XCTAssertTrue(back.isHittable)
        back.tap()
        XCTAssertTrue(shellTabButton(.analytics, in: app).isSelected)
        XCTAssertTrue(app.shellElement("shell.toolbar.askAI").waitForExistence(timeout: shellTimeout))
        assertRussianPhoneSelection(in: app)
    }

    private func assertRussianPhoneSelection(in app: XCUIApplication) {
        for landscape in [false, true] {
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
            XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape), "The native phone window must rotate.")
            selectShellRoot(.transactions, in: app)
            XCTAssertTrue(
                app.shellElement(ShellRoot.transactions.acceptedContentIdentifier).waitForExistence(
                    timeout: shellTimeout))
            assertNativeSelectionActions(russian: true, in: app)
        }
        restoreShellPortrait()
        XCTAssertTrue(waitForShellWindow(in: app, landscape: false), "The phone must return to canonical portrait.")
    }

    private func showAnalysisCommand(_ control: XCUIElement, in app: XCUIApplication) {
        let viewport = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100)
        for _ in 0..<8 {
            if control.exists && control.isHittable && viewport.contains(control.frame) { break }
            if control.exists && control.frame.midY < viewport.midY {
                app.swipeDown(velocity: .slow)
            } else {
                app.swipeUp(velocity: .slow)
            }
        }
        XCTAssertTrue(control.exists, "The actual analysis command must exist.")
        XCTAssertTrue(control.isHittable, "The actual analysis command must be reachable.")
        XCTAssertTrue(viewport.contains(control.frame), "The complete command must fit below native navigation.")
    }

    private func attachAnalysisCommand(_ control: XCUIElement, named name: String, in app: XCUIApplication) {
        let geometry = XCTAttachment(
            string: "label: \(control.label); value: \(String(describing: control.value)); "
                + "frame: \(control.frame); window: \(app.windows.firstMatch.frame)\n\n\(app.debugDescription)")
        geometry.name = name + " geometry"
        geometry.lifetime = .keepAlways
        add(geometry)
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = name
        capture.lifetime = .keepAlways
        add(capture)
        let title = XCTAttachment(screenshot: control.screenshot())
        title.name = name + " title"
        title.lifetime = .keepAlways
        add(title)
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
