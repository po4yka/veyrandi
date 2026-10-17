import XCTest

/// Installed-app coverage for the adaptive shell. The ipad lane runs these on an iPad; the normal UI and full
/// gates also run them on a phone. Every scenario uses the native navigation controls of its actual device.
@MainActor
final class ShellIPadTests: XCTestCase {
    func testEveryNativeDestinationAndItsChromeSurviveRotation() async {
        restoreShellPortrait()
        let app = await launchAcceptedShell(ShellLaunch.english)
        addTeardownBlock { restoreShellPortrait() }

        for landscape in [false, true] {
            rotate(app, landscape: landscape)
            for root in ShellRoot.allCases {
                selectShellRoot(root, in: app)
                XCTAssertTrue(app.shellElement(root.acceptedContentIdentifier).waitForExistence(timeout: shellTimeout))
                attach(name: "Native \(root) \(landscape ? "landscape" : "portrait")")
                assertNativeChrome(root, addLabel: "Add", in: app)
            }
            assertShellTabs(ShellRoot.allCases.map { $0.titles[0] }, selected: .analytics, in: app)
        }
    }

    func testAnalyticsStackSurvivesNativeNavigationRotationAndSheets() async {
        restoreShellPortrait()
        let app = await launchAcceptedShell(ShellLaunch.english)
        addTeardownBlock { restoreShellPortrait() }

        rotate(app, landscape: false)
        selectShellRoot(.analytics, in: app)
        shellContextItem(.analytics, in: app).tap()
        let page = app.shellText("native.analysis.context")
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(page.label, "Choose account context")
        XCTAssertTrue(app.navigationBars["Ask AI"].exists)
        rotate(app, landscape: true)
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout), "Rotation must keep the open Analytics page.")

        selectShellRoot(.planning, in: app)
        for opener in ["shell.toolbar.add", "shell.toolbar.avatar"] {
            openShellSheet(from: opener, in: app)
            closeShellSheet(in: app)
            XCTAssertTrue(shellTabButton(.planning, in: app).isSelected, "Closing a sheet must keep Planning.")
            XCTAssertTrue(app.shellElement(ShellRoot.planning.acceptedContentIdentifier).exists)
        }
        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout), "The independent Analytics stack must remain.")
        rotate(app, landscape: false)
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout))
        attach(name: "Analytics page retained across native container changes")
        app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch.tap()
        XCTAssertTrue(
            app.shellElement(ShellRoot.analytics.acceptedContentIdentifier).waitForExistence(timeout: shellTimeout))
        _ = assertNativeSpaceHeader(.analytics, russian: false, in: app)
    }

    func testNativeChromeAndSheetsAtLargestRussianTextSize() async {
        restoreShellPortrait()
        let app = await launchAcceptedShell(ShellLaunch.russian + ShellLaunch.largestText)
        addTeardownBlock { restoreShellPortrait() }

        for landscape in [false, true] {
            rotate(app, landscape: landscape)
            for root in ShellRoot.allCases {
                selectShellRoot(root, in: app)
                XCTAssertTrue(app.shellElement(root.acceptedContentIdentifier).waitForExistence(timeout: shellTimeout))
                attach(name: "Largest Russian \(root) \(landscape ? "landscape" : "portrait")")
                assertNativeChrome(root, addLabel: "Добавить", in: app)
            }
        }
        selectShellRoot(.planning, in: app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let message = app.buttons["native.entry.manual"]
        XCTAssertTrue(message.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(message.label, "Вручную")
        XCTAssertTrue(message.isHittable)
        XCTAssertTrue(app.windows.firstMatch.frame.contains(message.frame), "The complete Manual control must fit.")
        attach(name: "Largest Russian Manual chooser")
        closeShellSheet(in: app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let toggle = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(toggle.isHittable)
        setShellSwitch(toggle, to: "1")
        attach(name: "Largest Russian Settings sheet")
        closeShellSheet(in: app)
        XCTAssertTrue(shellTabButton(.planning, in: app).isSelected)
        XCTAssertEqual(shellContextItem(.planning, in: app).label, "Показать суммы")
    }

    private func rotate(_ app: XCUIApplication, landscape: Bool) {
        XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
        XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape), "The native window must rotate.")
    }

    private func assertNativeChrome(_ root: ShellRoot, addLabel: String, in app: XCUIApplication) {
        guard assertNativeSpaceHeader(root, russian: addLabel != "Add", in: app) else { return }
        for identifier in ["shell.toolbar.avatar", root.contextIdentifier, "shell.toolbar.more", "shell.toolbar.add"] {
            let control = app.shellElement(identifier)
            XCTAssertTrue(control.waitForExistence(timeout: shellTimeout), "\(identifier) must remain on \(root).")
            XCTAssertTrue(control.isHittable, "\(identifier) must be reachable without system overflow on \(root).")
            XCTAssertTrue(app.windows.firstMatch.frame.contains(control.frame), "\(identifier) must fit the window.")
        }
        XCTAssertEqual(app.navigationBars.buttons.matching(identifier: "shell.toolbar.add").count, 1)
        XCTAssertEqual(app.shellElement("shell.toolbar.add").label, addLabel)
        XCTAssertFalse(
            app.navigationBars.buttons.matching(identifier: "OverflowBarButtonItem").firstMatch.exists,
            "Every root action must fit without a native toolbar overflow button."
        )
        if root == .transactions {
            assertNativeSelectionActions(russian: addLabel != "Add", in: app)
            let searchLabel = addLabel == "Add" ? "Search" : "Поиск"
            let triggers = app.navigationBars.buttons.matching(NSPredicate(format: "label ==[c] %@", searchLabel))
            XCTAssertEqual(triggers.count, 1, "Transactions must have one native toolbar Search trigger.")
            app.shellElement("shell.toolbar.search").tap()
            XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(app.shellElement("shell.space.menu").waitForNonExistence(timeout: shellTimeout))
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout), "Search must be active.")
            let result = app.staticTexts[addLabel == "Add" ? "No matching records" : "Подходящих операций нет"]
            XCTAssertTrue(result.waitForExistence(timeout: shellTimeout))
            let closeLabel = addLabel == "Add" ? "close" : "Закрыть"
            let closeButtons = app.navigationBars.buttons.matching(NSPredicate(format: "label ==[c] %@", closeLabel))
            let cancel = closeButtons.firstMatch
            XCTAssertTrue(cancel.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(cancel.label.caseInsensitiveCompare(closeLabel), .orderedSame)
            XCTAssertEqual(closeButtons.count, 1)
            if UIDevice.current.userInterfaceIdiom == .pad && !app.tabBars.firstMatch.exists {
                XCTAssertEqual(cancel.identifier, "shell.search.close")
            }
            XCTAssertTrue(cancel.isHittable)
            cancel.tap()
            XCTAssertTrue(app.shellElement(root.acceptedContentIdentifier).waitForExistence(timeout: shellTimeout))
            _ = assertNativeSpaceHeader(root, russian: addLabel != "Add", in: app)
        }
    }

    /// Attach actual app pixels, including the native bars and buttons. These are evidence candidates for review;
    /// they are separate from the hosted image comparisons that omit the system chrome.
    private func attach(name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
