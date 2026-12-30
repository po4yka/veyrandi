import XCTest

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
                if UIDevice.current.userInterfaceIdiom == .pad { assertOneMarginAtEachSide(root, in: app) }
                assertNativeChrome(root, addLabel: "Add", in: app)
            }
            assertShellTabs(ShellRoot.allCases.map { $0.titles[0] }, selected: .analytics, in: app)
            if UIDevice.current.userInterfaceIdiom == .pad {
                await assertOpenNativeSidebar(in: app, landscape: landscape)
            }
        }
        rotate(app, landscape: false)
        app.terminate()
        for (name, launch, addLabel) in [
            ("Arabic", ShellLaunch.arabic, "إضافة"),
            ("Largest Arabic", ShellLaunch.arabic + ShellLaunch.largestText, "إضافة"),
            ("Russian", ShellLaunch.russian, "Добавить"),
        ] {
            let translated = await launchAcceptedShell(launch)
            for root in ShellRoot.allCases {
                selectShellRoot(root, in: translated)
                attach(name: "\(name) \(root) portrait")
                assertRootToolbar(root, addLabel: addLabel, in: translated)
            }
            translated.terminate()
        }
        let indonesian = await launchAcceptedShell(
            ["-AppleLanguages", "(id)", "-AppleLocale", "id"] + ShellLaunch.largestText)
        attach(name: "Largest Indonesian overview portrait")
        assertRootToolbar(.overview, addLabel: "Tambah", in: indonesian)
    }

    func testRootsKeepOneMarginAtEachSideInPortrait() {
        assertRootsKeepOneMarginAtEachSide(landscape: false)
    }

    func testRootsKeepOneMarginAtEachSideInLandscape() {
        assertRootsKeepOneMarginAtEachSide(landscape: UIDevice.current.userInterfaceIdiom == .pad)
    }

    private func assertRootsKeepOneMarginAtEachSide(landscape: Bool) {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        for language in [ShellLaunch.english, ShellLaunch.arabic] {
            let app = launchPreparedShell(.shellFixture, language)
            if landscape { rotate(app, landscape: true) }
            let capital = app.cells.matching(NSPredicate(format: "label IN %@", ShellRoot.capital.titles)).firstMatch
            var sidebarIsOpen: Bool { capital.exists && capital.isHittable }
            for togglesSidebar in landscape ? [false, true] : [false] {
                let wasOpen = sidebarIsOpen
                if togglesSidebar {
                    app.shellSidebarToggle().tap()
                    XCTAssertEqual(pollUntil { sidebarIsOpen != wasOpen }, .completed, "The sidebar must change.")
                }
                for root in ShellRoot.allCases {
                    selectShellRoot(root, in: app)
                    assertOneMarginAtEachSide(root, in: app)
                }
            }
        }
    }

    func testAnalyticsStackSurvivesNativeNavigationRotationAndSheets() async {
        restoreShellPortrait()
        let app = await launchAcceptedShell(ShellLaunch.english)
        addTeardownBlock { restoreShellPortrait() }

        rotate(app, landscape: false)
        selectShellRoot(.analytics, in: app)
        shellContextItem(.analytics, in: app).tap()
        let page = app.shellElement("native.analysis.scope")
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout))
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
        _ = assertNativeAvatarOpensSettings(.analytics, russian: false, in: app)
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
        app.openEntryMethods()
        let message = app.buttons["native.entry.manual"]
        XCTAssertTrue(message.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(message.label, "Полная форма")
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

    private func assertOpenNativeSidebar(in app: XCUIApplication, landscape: Bool) async {
        let overview = app.cells.matching(NSPredicate(format: "label == %@", ShellRoot.overview.titles[0])).firstMatch
        let analytics = app.cells.matching(NSPredicate(format: "label == %@", ShellRoot.analytics.titles[0])).firstMatch
        let visible =
            overview.exists && analytics.exists && overview.isHittable && analytics.isHittable
            && analytics.frame.minY > overview.frame.maxY
        if !visible {
            let toggle = app.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "ToggleSidebar"))
            let control = toggle.firstMatch
            XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(toggle.count, 1)
            let ready = await waitForNativeAction(control, in: app)
            XCTAssertTrue(ready)
            control.tap()
        }
        var previousEdge = -CGFloat.infinity
        for root in ShellRoot.allCases {
            let matches = app.cells.matching(NSPredicate(format: "label == %@", root.titles[0]))
            let cell = matches.firstMatch
            XCTAssertTrue(cell.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(matches.count, 1, "The native sidebar must expose one cell per destination.")
            XCTAssertEqual(cell.elementType, .cell)
            XCTAssertEqual(cell.label, root.titles[0])
            XCTAssertTrue(cell.isEnabled)
            XCTAssertTrue(cell.isHittable)
            XCTAssertTrue(app.windows.firstMatch.frame.contains(cell.frame))
            XCTAssertEqual(cell.isSelected, root == .analytics)
            XCTAssertGreaterThan(cell.frame.minY, previousEdge, "Sidebar navigation must run top to bottom.")
            previousEdge = cell.frame.minY
        }
        attach(name: "Open native sidebar \(landscape ? "landscape" : "portrait")")
        let capital = app.cells.matching(NSPredicate(format: "label == %@", ShellRoot.capital.titles[0])).firstMatch
        capital.tap()
        XCTAssertTrue(
            app.shellElement(ShellRoot.capital.acceptedContentIdentifier).waitForExistence(timeout: shellTimeout))
        let selected = app.descendants(matching: .any).matching(
            NSPredicate(
                format: "label == %@ AND selected == true AND identifier != %@",
                ShellRoot.capital.titles[0], "BackButton"))
        XCTAssertTrue(selected.firstMatch.waitForExistence(timeout: shellTimeout))
    }

    private func rotate(_ app: XCUIApplication, landscape: Bool) {
        XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
        XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape), "The native window must rotate.")
    }

    private func assertNativeChrome(_ root: ShellRoot, addLabel: String, in app: XCUIApplication) {
        if root == .transactions || root == .analytics {
            let identifier = root == .transactions ? "native.transactions.month" : "native.analytics.period"
            let period = app.buttons[identifier]
            XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(period.isHittable)
            let sidebar = app.cells.matching(NSPredicate(format: "label IN %@", root.titles)).firstMatch
            if sidebar.exists && sidebar.isHittable {
                XCTAssertGreaterThanOrEqual(
                    period.frame.minX, sidebar.frame.maxX, "The sidebar must not cover the date.")
            }
        }
        guard assertNativeAvatarOpensSettings(root, russian: addLabel != "Add", in: app) else { return }
        assertRootToolbar(root, addLabel: addLabel, in: app)
        if root == .transactions {
            assertNativeSelectionActions(russian: addLabel != "Add", in: app)
            let searchLabel = addLabel == "Add" ? "Search" : "Поиск"
            let triggers = app.navigationBars.buttons.matching(NSPredicate(format: "label ==[c] %@", searchLabel))
            XCTAssertEqual(triggers.count, 1, "Transactions must have one native toolbar Search trigger.")
            app.shellElement("shell.toolbar.search").tap()
            let field = app.searchFields.firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
            let hiddenPeriod = app.shellElement("native.transactions.month")
                .waitForNonExistence(timeout: shellTimeout)
            XCTAssertTrue(hiddenPeriod, "The period row hides during Search.")
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout), "Search must be active.")
            let originalQuery = field.value as? String
            let emptyTitle = addLabel == "Add" ? "No records yet" : "Записей пока нет"
            let result = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", emptyTitle)).firstMatch
            XCTAssertTrue(field.exists, "Native Search must retain its original field before Close.")
            XCTAssertEqual(field.value as? String, originalQuery)
            XCTAssertTrue(shellTabButton(root, in: app).isSelected)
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
            guard positionNativeRootControl(result, root: root, in: app, towardEndWhenAbsent: true) else { return }
            XCTAssertTrue(result.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(result.label, emptyTitle, "A new book must say that it has no record.")
            captureNativeHeader(result, root: root, in: app, name: "Original empty Transactions after native Close")
            _ = assertNativeAvatarOpensSettings(root, russian: addLabel != "Add", in: app)
        }
    }

    private func assertRootToolbar(_ root: ShellRoot, addLabel: String, in app: XCUIApplication) {
        for identifier in ["shell.toolbar.avatar", root.contextIdentifier, "shell.toolbar.more", "shell.toolbar.add"] {
            let control = app.shellElement(identifier)
            XCTAssertTrue(control.waitForExistence(timeout: shellTimeout), "\(identifier) must remain on \(root).")
            XCTAssertTrue(control.isHittable, "\(identifier) must be reachable without system overflow on \(root).")
            XCTAssertTrue(app.windows.firstMatch.frame.contains(control.frame), "\(identifier) must fit the window.")
        }
        XCTAssertEqual(app.navigationBars.buttons.matching(identifier: "shell.toolbar.add").count, 1)
        XCTAssertEqual(app.shellElement("shell.toolbar.add").label, addLabel)
        XCTAssertFalse(
            app.toolbarOverflow.exists,
            "Every root action must fit without a native toolbar overflow button."
        )
    }

    private func attach(name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
