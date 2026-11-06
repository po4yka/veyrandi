import UIKit
import XCTest

/// Phone 17 compact and Phone 18 Pro Max wide navigation. Rotation is not Duo fold evidence.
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
        app.terminate()
        app.launchArguments += ShellLaunch.largestText
        app.launch()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        selectShellRoot(.transactions, in: app)
        let search = app.shellElement("shell.toolbar.search")
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        dismissKeyboardTip(in: app)
        field.typeText("retained query")
        XCTAssertEqual(field.value as? String, "retained query")
        let results = app.shellElement("native.transactions.results")
        XCTAssertTrue(results.waitForExistence(timeout: shellTimeout))
        let window = app.windows.firstMatch
        let content = results.frame.intersection(window.frame)
        let top = max(content.minY, app.navigationBars["Transactions"].frame.maxY)
        let bottom = min(content.maxY, app.keyboards.firstMatch.frame.minY)
        let viewport = CGRect(x: content.minX, y: top, width: content.width, height: bottom - top)
        XCTAssertGreaterThan(viewport.width, 0)
        XCTAssertGreaterThan(viewport.height, 0)
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(
            CGVector(
                dx: viewport.midX - window.frame.minX, dy: viewport.minY + viewport.height * 0.75 - window.frame.minY))
        let end = origin.withOffset(
            CGVector(
                dx: viewport.midX - window.frame.minX, dy: viewport.minY + viewport.height * 0.25 - window.frame.minY))
        start.press(forDuration: 0.1, thenDragTo: end)
        XCTAssertEqual(field.value as? String, "retained query")
        let title = app.navigationBars.staticTexts["Transactions"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout))
        let sidebar = app.shellSidebarToggle()
        let geometry = XCTAttachment(
            string: "window: \(app.windows.firstMatch.frame); title: \(title.frame); "
                + "sidebar: \(sidebar.exists ? String(describing: sidebar.frame) : "absent")\n"
                + app.debugDescription)
        geometry.name = "Largest search native title geometry"
        geometry.lifetime = .keepAlways
        add(geometry)
        let screenshot = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        screenshot.name = "Largest search native title"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTAssertGreaterThan(title.frame.width, 0)
        XCTAssertGreaterThan(title.frame.height, 0)
        let windowFrame = app.windows.firstMatch.frame
        XCTAssertEqual(field.value as? String, "retained query")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        XCTAssertTrue(field.isHittable)
        XCTAssertTrue(windowFrame.contains(field.frame), "The complete native search field must fit the window.")
        if !app.tabBars.firstMatch.exists {
            XCTAssertTrue(
                sidebar.waitForExistence(timeout: shellTimeout), "The native sidebar control must be identifiable.")
        }
        if sidebar.exists {
            XCTAssertTrue(windowFrame.contains(title.frame), "The complete search title must fit the window.")
            XCTAssertGreaterThan(sidebar.frame.width, 0)
            XCTAssertGreaterThan(sidebar.frame.height, 0)
            XCTAssertFalse(
                title.frame.intersects(sidebar.frame), "The search title must clear the native sidebar control.")
        } else {
            XCTAssertLessThanOrEqual(
                title.frame.maxY, app.navigationBars["Transactions"].frame.minY,
                "Scrolling compact search must collapse the native large title above its navigation bar.")
        }
        let close = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Close"))
        XCTAssertTrue(close.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(close.count, 1)
        let action = try XCTUnwrap(close.count == 1 ? close.firstMatch : nil)
        XCTAssertTrue(action.isHittable)
        XCTAssertTrue(windowFrame.contains(action.frame), "The complete native Close must fit the window.")
        action.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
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
            if #available(iOS 27.0, *), UIDevice.current.userInterfaceIdiom == .phone {
                // This installed-app regression has an explicit wide-phone destination. Do not infer
                // the app window traits from the separate XCTest runner scene.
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
