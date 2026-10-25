import XCTest

/// Runs the system accessibility audit on the installed app. The audit is the engine of the Accessibility Inspector
/// audit. It does not speak. A separate ShellSheetTests check reads current VoiceOver speech after Close on
/// iOS 27. Reviewing the reading order by ear still needs a person with VoiceOver.
///
/// Enforces the four existing semantic audit types. Contrast and complete native text pixels have separate
/// checks; this fixture keeps its audit scope unchanged while reaching the actual accepted screens.
@MainActor
final class ShellAccessibilityTests: XCTestCase {
    private static let enforced: XCUIAccessibilityAuditType = [
        .elementDetection, .hitRegion, .sufficientElementDescription, .trait,
    ]

    func testEveryRootPassesTheAudit() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)

        try auditEveryRoot(of: app)
    }

    func testEveryRootPassesTheAuditAtTheLargestTextSize() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english + ShellLaunch.largestText)

        try auditEveryRoot(of: app)
    }

    func testSheetsAndMenusPassTheAudit() async throws {
        try await auditSheetsAndMenus(launching: ShellLaunch.english)
    }

    func testSheetsAndMenusPassTheAuditAtTheLargestTextSize() async throws {
        try await auditSheetsAndMenus(launching: ShellLaunch.english + ShellLaunch.largestText)
    }

    func testRussianSheetsAndMenusPassTheAuditAtTheLargestTextSize() async throws {
        try await auditSheetsAndMenus(launching: ShellLaunch.russian + ShellLaunch.largestText)
    }

    func testPopulatedOverviewAndCustomizationPassTheAudit() throws {
        try auditPopulatedOverview(launching: ShellLaunch.english, showingAction: "Show amounts")
    }

    func testRussianPopulatedOverviewAndCustomizationPassTheAuditAtTheLargestTextSize() throws {
        try auditPopulatedOverview(
            launching: ShellLaunch.russian + ShellLaunch.largestText, showingAction: "Показать суммы")
    }

    func testCoreCatalogEditorsAndScopedPreferencesPassAudit() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let editors = [
            ("catalog", "native.catalog.category.new", "native.catalog.name"),
            ("payees", "native.rules.new", "native.rules.payee"),
            ("templates", "native.templates.new", "native.catalog.name"),
        ]
        for (page, creation, field) in editors {
            openSettingsPage(page, in: app)
            let add = app.buttons[creation]
            XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
            showCoreControl(add, in: app)
            try auditCorePage(app, checkpoint: "\(page) list")
            add.tap()
            let ready = app.shellElement(field)
            XCTAssertTrue(ready.waitForExistence(timeout: shellTimeout))
            try auditCorePage(app, checkpoint: "\(page) editor")
            app.buttons["Cancel"].firstMatch.tap()
            app.buttons["Discard changes"].firstMatch.tap()
            XCTAssertTrue(ready.waitForNonExistence(timeout: shellTimeout))
            returnToSettingsRoot(in: app)
        }
        for page in ["appearance", "entryMode", "account", "privacy"] {
            openSettingsPage(page, in: app)
            try auditCorePage(app, checkpoint: page)
            returnToSettingsRoot(in: app)
        }
    }

    private func auditCorePage(_ app: XCUIApplication, checkpoint: String) throws {
        captureCore(app, "Core accessibility \(checkpoint)")
        try app.performAccessibilityAudit(for: Self.enforced) { issue in
            self.captureSettingsIssue(issue, in: app)
            return false
        }
    }

    private func auditPopulatedOverview(launching arguments: [String], showingAction: String) throws {
        let app = launchShell(arguments + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        let banner = app.staticTexts["native.overview.demo.label"]
        XCTAssertTrue(banner.waitForExistence(timeout: shellTimeout), "The isolated accepted example must load.")
        try app.performAccessibilityAudit(for: Self.enforced)
        let amounts = shellContextItem(.overview, in: app)
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: showingAction))
        try app.performAccessibilityAudit(for: Self.enforced)
        app.buttons["shell.toolbar.more"].tap()
        let customize = app.buttons["native.overview.customize"]
        XCTAssertTrue(customize.waitForExistence(timeout: shellTimeout))
        customize.tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForExistence(timeout: shellTimeout))
        try app.performAccessibilityAudit(for: Self.enforced)
        app.buttons["native.overview.customize.cancel"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
    }

    /// Opens full-screen Add, the Settings sheet, the More menu, and the space menu in turn and audits each one.
    private func auditSheetsAndMenus(launching arguments: [String]) async throws {
        let app = await launchAcceptedShell(arguments)
        selectShellRoot(.overview, in: app)

        openFullScreenAdd(in: app)
        try app.performAccessibilityAudit(for: Self.enforced)
        closeShellSheet(in: app)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        captureSettingsAudit(in: app, checkpoint: "Before audit")
        try app.performAccessibilityAudit(for: Self.enforced) { issue in
            self.captureSettingsIssue(issue, in: app)
            return false
        }
        closeShellSheet(in: app)

        let item = openShellMoreMenu(root: .overview, in: app)
        try app.performAccessibilityAudit(for: Self.enforced)
        dismissShellMenu(item, root: .overview, in: app)

        let spaceMenu = app.shellElement("shell.space.menu")
        XCTAssertTrue(spaceMenu.waitForExistence(timeout: shellTimeout), "The space menu must exist.")
        spaceMenu.tap()
        let settings = app.shellElement("shell.space.settings")
        XCTAssertTrue(settings.waitForExistence(timeout: shellTimeout), "The space menu must open.")
        try app.performAccessibilityAudit(for: Self.enforced)
    }

    private func captureSettingsAudit(in app: XCUIApplication, checkpoint: String) {
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Settings original full screen: \(checkpoint)"
        pixels.lifetime = .keepAlways
        add(pixels)
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = "Settings original full hierarchy: \(checkpoint)"
        tree.lifetime = .keepAlways
        add(tree)
    }

    private func captureSettingsIssue(_ issue: XCUIAccessibilityAuditIssue, in app: XCUIApplication) {
        var facts =
            "audit type: \(issue.auditType.rawValue)\n"
            + "compact: \(issue.compactDescription)\ndetail: \(issue.detailedDescription)\n"
        if let element = issue.element {
            facts += "element frame: \(element.frame)\n" + element.debugDescription
        } else {
            facts += "element: nil"
        }
        let attachment = XCTAttachment(string: facts)
        attachment.name = "Settings original public audit issue"
        attachment.lifetime = .keepAlways
        add(attachment)
        captureSettingsAudit(in: app, checkpoint: "Reported issue")
    }

    private func openFullScreenAdd(in app: XCUIApplication) {
        let roots = app.navigationBars.containing(.button, identifier: "shell.toolbar.add")
        XCTAssertTrue(roots.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(roots.count, 1, "The originating Add control must have one native navigation owner.")
        let rootFrame = roots.firstMatch.frame
        let rootWindow = app.windows.firstMatch.frame
        openShellSheet(from: "shell.toolbar.add", in: app)
        let bars = app.navigationBars.containing(.button, identifier: "shell.sheet.close")
        XCTAssertTrue(bars.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(bars.count, 1, "The Add Close command must have one native navigation owner.")
        let bar = bars.firstMatch.frame
        let window = app.windows.firstMatch.frame
        let capture = XCUIScreen.main.screenshot()
        let scale = capture.image.scale
        let pixels = XCTAttachment(screenshot: capture)
        pixels.name = "Add original full screen before audit"
        pixels.lifetime = .keepAlways
        add(pixels)
        let tree = XCTAttachment(
            string: "root window: \(rootWindow); root bar: \(rootFrame); "
                + "Add window: \(window); Add bar: \(bar); capture scale: \(scale)\n" + app.debugDescription)
        tree.name = "Add original hierarchy and full-window geometry before audit"
        tree.lifetime = .keepAlways
        add(tree)
        XCTAssertTrue(scale.isFinite)
        XCTAssertGreaterThan(scale, 0)
        XCTAssertFalse(window.isEmpty)
        XCTAssertFalse(rootFrame.isEmpty)
        XCTAssertFalse(bar.isEmpty)
        let windowPixels = ShellTextReading.pixelFrame(window, scale: scale)
        let barPixels = ShellTextReading.pixelFrame(bar, scale: scale)
        let rootPixels = ShellTextReading.pixelFrame(rootFrame, scale: scale)
        XCTAssertEqual(windowPixels, ShellTextReading.pixelFrame(rootWindow, scale: scale))
        XCTAssertTrue(windowPixels.contains(barPixels), "The complete Add navigation bar must fit the app window.")
        XCTAssertEqual(barPixels.minX, windowPixels.minX, "Add must reach the leading app-window edge.")
        XCTAssertEqual(barPixels.maxX, windowPixels.maxX, "Add must reach the trailing app-window edge.")
        XCTAssertEqual(barPixels.minY, rootPixels.minY, "Add must use the originating native top safe-area anchor.")
    }

    /// Selects each root in turn, waits for its actual accepted content, and audits it.
    private func auditEveryRoot(of app: XCUIApplication) throws {
        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let content = app.shellElement(root.acceptedContentIdentifier)
            XCTAssertTrue(content.waitForExistence(timeout: shellTimeout), "\(root) must show its state.")
            try app.performAccessibilityAudit(for: Self.enforced)
        }
    }
}

@MainActor
final class SpaceMenuRegionDiagnosticTests: XCTestCase {
    func testEnglishNormalEffectiveRegion() async throws {
        try await measure(ShellLaunch.english)
    }

    func testRussianNormalEffectiveRegion() async throws {
        try await measure(ShellLaunch.russian)
    }

    func testEnglishLargestEffectiveRegion() async throws {
        try await measure(ShellLaunch.english + ShellLaunch.largestText)
    }

    func testRussianLargestEffectiveRegion() async throws {
        try await measure(ShellLaunch.russian + ShellLaunch.largestText)
    }

    private func measure(_ arguments: [String]) async throws {
        let app = await launchAcceptedShell(arguments)
        selectShellRoot(.overview, in: app)
        let menu = app.shellElement("shell.space.menu")
        XCTAssertTrue(menu.waitForExistence(timeout: shellTimeout))
        let frame = menu.frame
        let region = CGRect(x: frame.midX - 22, y: frame.midY - 22, width: 44, height: 44)
        let expectedTitle = ShellRoot.overview.titles[arguments.contains("(ru)") ? 1 : 0]
        let navigation = app.navigationBars[expectedTitle]
        XCTAssertTrue(navigation.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(navigation.identifier, expectedTitle)
        let titles = try navigation.snapshot().allDescendants.filter {
            $0.elementType == .staticText && $0.label == navigation.identifier
                && !$0.allDescendants.contains { $0.identifier == "shell.space.menu" }
        }
        attach(
            "Before activation", app: app,
            facts: "AX frame: \(frame); symmetric44: \(region); "
                + "title frames: \(titles.map(\.frame)); hittable: \(menu.isHittable)")
        XCTAssertTrue(app.windows.firstMatch.frame.contains(region))
        XCTAssertTrue(menu.isHittable)
        XCTAssertFalse(titles.isEmpty)

        // Standard center activation is always the first public boundary, before any coordinate probe.
        menu.tap()
        let after = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        after.name = "Immediately after standard center full screen"
        after.lifetime = .keepAlways
        add(after)
        attach("Immediately after standard center", app: app, facts: "AX center: \(frame.midX),\(frame.midY)")
        let appScreen = XCTAttachment(screenshot: app.screenshot())
        appScreen.name = "Immediately after standard center app screen"
        appScreen.lifetime = .keepAlways
        add(appScreen)
        let settings = app.shellElement("shell.space.settings")
        XCTAssertTrue(
            settings.waitForExistence(timeout: shellTimeout), "Standard center activation must open the menu.")
        attach("Standard center opened", app: app, facts: "center: \(frame.midX),\(frame.midY)")
        dismissShellMenu(settings, root: .overview, in: app)
        for title in titles {
            XCTAssertLessThanOrEqual(
                title.frame.maxY, region.minY, "The effective44pt target must not cover the visible native title.")
        }
        try app.performAccessibilityAudit(for: [.elementDetection, .hitRegion, .sufficientElementDescription, .trait])

        // Sample each outer half-point of the same44pt square symmetrically.
        // Never select a favorable sliver.
        for (index, offset) in [
            (-21.5, -21.5), (0.0, -21.5), (21.5, -21.5),
            (-21.5, 0.0), (21.5, 0.0),
            (-21.5, 21.5), (0.0, 21.5), (21.5, 21.5),
        ].enumerated() {
            let actual = menu.frame
            XCTAssertEqual(
                actual, frame, "Opening and dismissing the native menu must keep the measured target stable.")
            let point = CGPoint(x: frame.midX + offset.0, y: frame.midY + offset.1)
            attach("Before symmetric probe \(index)", app: app, facts: "point: \(point); symmetric44: \(region)")
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: point.x, dy: point.y)).tap()
            XCTAssertTrue(
                settings.waitForExistence(timeout: shellTimeout), "Symmetric44pt point \(point) must open the menu.")
            attach("Symmetric probe opened \(index)", app: app, facts: "point: \(point)")
            dismissShellMenu(settings, root: .overview, in: app)
        }
    }

    private func attach(_ name: String, app: XCUIApplication, facts: String) {
        let geometry = XCTAttachment(string: facts + "\n" + app.debugDescription)
        geometry.name = name + " geometry"
        geometry.lifetime = .keepAlways
        add(geometry)
        let screen = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screen.name = name + " screen"
        screen.lifetime = .keepAlways
        add(screen)
    }
}
