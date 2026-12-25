import UIKit
import XCTest

@MainActor
final class ShellAdaptiveNavigationTests: XCTestCase {
    func testLargestNativeCustomizationCommandsRemainReachable() async {
        let app = launchShell(
            ShellLaunch.russian + ShellLaunch.largestText
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        let editor = app.shellElement("native.overview.customization")
        XCTAssertTrue(editor.waitForExistence(timeout: shellTimeout))
        let cancel = app.buttons.matching(identifier: "native.overview.customize.cancel")
        let done = app.buttons.matching(identifier: "native.overview.customize.done")
        let receipt = XCTAttachment(string: app.debugDescription)
        receipt.name = "Largest native customization commands AX"; receipt.lifetime = .keepAlways; add(receipt)
        let pixels = XCTAttachment(screenshot: app.screenshot())
        pixels.name = "Largest native customization commands pixels"; pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertEqual(cancel.count, 1)
        XCTAssertEqual(done.count, 1)
        guard cancel.count == 1, done.count == 1 else { return }
        XCTAssertEqual(cancel.firstMatch.label, "Отменить")
        XCTAssertEqual(done.firstMatch.label, "Готово")
        for command in [cancel.firstMatch, done.firstMatch] {
            let ready = await waitForNativeAction(command, in: app)
            XCTAssertTrue(ready)
            XCTAssertTrue(app.windows.firstMatch.frame.contains(command.frame))
        }
        cancel.firstMatch.tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        XCTAssertTrue(editor.waitForExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(done.firstMatch, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        done.firstMatch.tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.accounts").exists)
    }

    func testLargestSearchTitleClearsNativeSidebarControl() async throws {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let app = await launchAcceptedShell(ShellLaunch.english)
        restartShell(app, app.launchArguments + ShellLaunch.largestText)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        selectShellRoot(.transactions, in: app)
        let search = app.shellElement("shell.toolbar.search")
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        dismissKeyboardTip(in: app)
        field.typeText("retained query\n")
        let keyboard = app.keyboards.firstMatch
        let results = app.shellElement("native.transactions.results")
        XCTAssertTrue(results.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(keyboard.waitForNonExistence(timeout: shellTimeout))
        for distance: CGFloat in [100, 300] {
            dragSearchResults(by: distance, in: app)
            assertSearchTitleIsWhole("keyboard closed, drag of \(distance)", in: app)
        }
        results.swipeDown()
        field.tap()
        XCTAssertTrue(keyboard.waitForExistence(timeout: shellTimeout))
        for distance: CGFloat in [100, 300] {
            dragSearchResults(by: distance, in: app)
            assertSearchTitleIsWhole("keyboard open, drag of \(distance)", in: app)
        }
        XCTAssertTrue(keyboard.exists)
        let windowFrame = app.windows.firstMatch.frame
        let close = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Close"))
        XCTAssertTrue(close.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(close.count, 1)
        let action = try XCTUnwrap(close.count == 1 ? close.firstMatch : nil)
        XCTAssertTrue(action.isHittable)
        XCTAssertTrue(windowFrame.contains(action.frame), "The complete native Close must fit the window.")
        action.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    private func dragSearchResults(by distance: CGFloat, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let content = app.shellElement("native.transactions.results").frame.intersection(window.frame)
        let top = max(content.minY, app.navigationBars["Transactions"].frame.maxY)
        let covers = [app.keyboards.firstMatch, app.tabBars.firstMatch]
            .filter(\.exists).map(\.frame.minY).filter { $0 > top }
        let start = covers.reduce(content.maxY, min) - 24
        let end = max(start - distance, top + 8)
        XCTAssertGreaterThan(start - end, 80, "The results must have room for the drag.")
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let column = content.midX - window.frame.minX
        origin.withOffset(CGVector(dx: column, dy: start - window.frame.minY)).press(
            forDuration: 0.1, thenDragTo: origin.withOffset(CGVector(dx: column, dy: end - window.frame.minY)),
            withVelocity: .default, thenHoldForDuration: 0.2)
    }

    private func assertSearchTitleIsWhole(_ state: String, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let field = app.searchFields.firstMatch
        let title = app.navigationBars.staticTexts["Transactions"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout), state)
        let sidebar = app.shellSidebarToggle()
        let geometry = XCTAttachment(
            string: "window: \(window.frame); title: \(title.frame); "
                + "sidebar: \(sidebar.exists ? String(describing: sidebar.frame) : "absent")\n"
                + app.debugDescription)
        geometry.name = "Largest search native title geometry, \(state)"
        geometry.lifetime = .keepAlways
        add(geometry)
        let screenshot = XCTAttachment(screenshot: window.screenshot())
        screenshot.name = "Largest search native title, \(state)"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTAssertEqual(field.value as? String, "retained query", state)
        XCTAssertTrue(field.isHittable, state)
        XCTAssertTrue(
            window.frame.contains(field.frame), "The complete native search field must fit the window: \(state).")
        XCTAssertGreaterThan(title.frame.width, 0, state)
        XCTAssertGreaterThan(title.frame.height, 0, state)
        XCTAssertTrue(
            window.frame.contains(title.frame), "The complete search title must fit the window: \(state).")
        XCTAssertGreaterThanOrEqual(
            title.frame.minY, app.navigationBars["Transactions"].frame.minY,
            "The search title must not rest cut under the status bar: \(state).")
        XCTAssertFalse(
            title.frame.intersects(field.frame), "The search title must clear the search field: \(state).")
        if !app.tabBars.firstMatch.exists {
            XCTAssertTrue(
                sidebar.waitForExistence(timeout: shellTimeout), "The native sidebar control must be identifiable.")
        }
        if sidebar.exists {
            XCTAssertGreaterThan(sidebar.frame.width, 0, state)
            XCTAssertGreaterThan(sidebar.frame.height, 0, state)
            XCTAssertFalse(
                title.frame.intersects(sidebar.frame),
                "The search title must clear the native sidebar control: \(state).")
        }
    }

    func testSearchKeepsOneCloseAcrossWidthChangesAndClearsTheQuery() async throws {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let app = await launchAcceptedShell(ShellLaunch.english)
        selectShellRoot(.transactions, in: app)

        for landscape in [false, true, false] {
            let search = app.shellElement("shell.toolbar.search")
            XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
            search.tap()
            let field = app.searchFields.firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
            dismissKeyboardTip(in: app)
            field.typeText("retained query")
            XCTAssertEqual(field.value as? String, "retained query", "A new search must start with an empty query.")
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
            XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape))
            XCTAssertEqual(field.value as? String, "retained query", "Resizing must preserve active search input.")
            XCTAssertFalse(app.shellElement("shell.toolbar.add").exists)
            let close = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Close"))
            XCTAssertTrue(close.firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(close.count, 1, "The native search must expose exactly one Close action.")
            let action = try XCTUnwrap(close.count == 1 ? close.firstMatch : nil)
            XCTAssertTrue(action.isHittable)
            action.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
            XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(app.shellElement("native.transactions.results").exists)
        }
    }

    func testWidthChangesKeepTheAnalyticsPageAndAllDestinations() async throws {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let app = await launchAcceptedShell(ShellLaunch.english)
        selectShellRoot(.analytics, in: app)
        shellContextItem(.analytics, in: app).tap()
        let page = app.shellElement("native.analysis.scope")
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout))

        for landscape in [false, true, false] {
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
            XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape))
            XCTAssertTrue(page.waitForExistence(timeout: shellTimeout), "The Analytics task must survive resizing.")
            if UIDevice.current.userInterfaceIdiom == .phone {
                let model = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"]
                if landscape && model == "iPhone19,3" {
                    let toggle = app.shellSidebarToggle()
                    let overview = app.cells.matching(NSPredicate(format: "label == %@", "Overview")).firstMatch
                    if !overview.isHittable {
                        XCTAssertTrue(
                            toggle.waitForExistence(timeout: shellTimeout), "Regular-width phones need a sidebar.")
                        guard toggle.exists else { return }
                        toggle.tap()
                    }
                    for root in ShellRoot.allCases {
                        let cell = app.cells.matching(NSPredicate(format: "label == %@", root.titles[0])).firstMatch
                        XCTAssertTrue(cell.waitForExistence(timeout: shellTimeout))
                        XCTAssertTrue(cell.isHittable, "Every destination must remain available in the native sidebar.")
                    }
                } else if model == "iPhone18,3" || (!landscape && model == "iPhone19,3") {
                    XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: shellTimeout))
                }
            }
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = "Adaptive native navigation · \(landscape ? "landscape" : "portrait")"
            screenshot.lifetime = .keepAlways
            add(screenshot)
            for root in ShellRoot.allCases where root != .analytics {
                selectShellRoot(root, in: app)
                XCTAssertTrue(app.shellElement(root.acceptedContentIdentifier).waitForExistence(timeout: shellTimeout))
            }
            selectShellRoot(.analytics, in: app)
            XCTAssertTrue(
                page.waitForExistence(timeout: shellTimeout), "Each destination must retain its independent stack.")
        }
    }
}
