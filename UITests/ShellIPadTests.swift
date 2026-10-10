import XCTest

/// Installed-app coverage for the adaptive shell. The ipad lane runs these on an iPad; the normal UI and full
/// gates also run them on a phone. Every scenario uses the native navigation controls of its actual device.
@MainActor
final class ShellIPadTests: XCTestCase {
    func testEveryNativeDestinationAndItsChromeSurviveRotation() {
        let app = launchShell(ShellLaunch.english)
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }

        for landscape in [false, true] {
            rotate(app, landscape: landscape)
            for root in ShellRoot.allCases {
                selectShellRoot(root, in: app)
                XCTAssertTrue(app.shellText(root.emptyIdentifier).waitForExistence(timeout: shellTimeout))
                assertNativeChrome(root, addLabel: "Add", in: app)
                attach(app, name: "Native \(root) \(landscape ? "landscape" : "portrait")")
            }
            assertShellTabs(ShellRoot.allCases.map { $0.titles[0] }, selected: .analytics, in: app)
        }
    }

    func testAnalyticsStackSurvivesNativeNavigationRotationAndSheets() {
        let app = launchShell(ShellLaunch.english)
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }

        rotate(app, landscape: false)
        selectShellRoot(.analytics, in: app)
        shellContextItem(.analytics, in: app).tap()
        let page = app.shellText("shell.askAI.unavailable")
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout))
        rotate(app, landscape: true)
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout), "Rotation must keep the open Analytics page.")

        selectShellRoot(.planning, in: app)
        for opener in ["shell.toolbar.add", "shell.toolbar.avatar"] {
            openShellSheet(from: opener, in: app)
            closeShellSheet(in: app)
            XCTAssertTrue(shellTabButton(.planning, in: app).isSelected, "Closing a sheet must keep Planning.")
            XCTAssertTrue(app.shellText(ShellRoot.planning.emptyIdentifier).exists)
        }
        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout), "The independent Analytics stack must remain.")
        rotate(app, landscape: false)
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout))
        attach(app, name: "Analytics page retained across native container changes")
        app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch.tap()
        XCTAssertTrue(app.shellText(ShellRoot.analytics.emptyIdentifier).waitForExistence(timeout: shellTimeout))
    }

    func testNativeChromeAndSheetsAtLargestRussianTextSize() {
        let app = launchShell(ShellLaunch.russian + ShellLaunch.largestText)
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }

        for landscape in [false, true] {
            rotate(app, landscape: landscape)
            for root in ShellRoot.allCases {
                selectShellRoot(root, in: app)
                XCTAssertTrue(app.shellText(root.emptyIdentifier).waitForExistence(timeout: shellTimeout))
                assertNativeChrome(root, addLabel: "Добавить", in: app)
                attach(app, name: "Largest Russian \(root) \(landscape ? "landscape" : "portrait")")
            }
        }
        selectShellRoot(.planning, in: app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let message = app.shellText("shell.add.unavailable")
        XCTAssertTrue(message.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(message.label, "Добавление операций пока недоступно")
        XCTAssertTrue(app.windows.firstMatch.frame.contains(message.frame), "The complete Add title must fit.")
        attach(app, name: "Largest Russian Add sheet")
        closeShellSheet(in: app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let toggle = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(toggle.isHittable)
        setShellSwitch(toggle, to: "1")
        attach(app, name: "Largest Russian Settings sheet")
        closeShellSheet(in: app)
        XCTAssertTrue(shellTabButton(.planning, in: app).isSelected)
        XCTAssertEqual(shellContextItem(.planning, in: app).label, "Показать суммы")
    }

    private func rotate(_ app: XCUIApplication, landscape: Bool) {
        XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
        XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape), "The native window must rotate.")
    }

    private func assertNativeChrome(_ root: ShellRoot, addLabel: String, in app: XCUIApplication) {
        for identifier in ["shell.toolbar.avatar", root.contextIdentifier, "shell.toolbar.more", "shell.toolbar.add"] {
            let control = app.shellElement(identifier)
            XCTAssertTrue(control.waitForExistence(timeout: shellTimeout), "\(identifier) must remain on \(root).")
            XCTAssertTrue(control.isHittable, "\(identifier) must be reachable without system overflow on \(root).")
            XCTAssertTrue(app.windows.firstMatch.frame.contains(control.frame), "\(identifier) must fit the window.")
        }
        XCTAssertEqual(app.shellElement("shell.toolbar.add").label, addLabel)
    }

    /// Attach actual app pixels, including the native bars and buttons. These are evidence candidates for review;
    /// they are separate from the hosted image comparisons that omit the system chrome.
    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
