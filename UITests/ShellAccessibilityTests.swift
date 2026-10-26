import UIKit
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

    /// The populated chooser retains native grabber expansion and all enforced audit types.
    func testPopulatedAddCanExpandUsingTheNativeGrabber() async throws {
        let app = launchShell(ShellLaunch.english)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.add", in: app)
        let recent = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.recent."))
            .firstMatch
        XCTAssertTrue(
            recent.waitForExistence(timeout: shellTimeout), "The actual populated chooser must remain present.")
        try await expandAddSheet(in: app)
        try auditPresentedSurface(in: app)
    }

    func testPopulatedMediumAddShowsAllRecentRowsAndPassesTheAudit() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = launchShell(ShellLaunch.english)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.add", in: app)
        let chooser = app.collectionViews["native.entry.chooser"]
        let grabber = app.buttons["Sheet Grabber"].firstMatch
        let navigation = app.navigationBars["Add"]
        XCTAssertTrue(chooser.exists && grabber.exists && navigation.exists)
        XCTAssertEqual(grabber.value as? String, "Half screen", "Retain the original native medium detent.")
        let viewport = CGRect(
            x: chooser.frame.minX, y: navigation.frame.maxY, width: chooser.frame.width,
            height: chooser.frame.maxY - navigation.frame.maxY)
        let recent = chooser.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.recent."))
        XCTAssertEqual(recent.count, 3, "Keep all three original recent operations.")
        XCTAssertEqual(
            Set(recent.allElementsBoundByIndex.map(\.label)),
            Set([
                "Expense, Everyday · EUR, €30.80", "Expense, Everyday · EUR, €12.47",
                "Expense, Everyday · EUR, €16.42",
            ]), "Keep the original complete account descriptions and exact amounts accessible.")
        XCTAssertTrue(app.buttons["shell.sheet.close"].isHittable)
        XCTAssertFalse(app.buttons["shell.toolbar.add"].isHittable)
        XCTAssertFalse(app.buttons["shell.space.menu"].isHittable)
        for root in ShellRoot.allCases {
            XCTAssertFalse(shellTabButton(root, in: app).isHittable, "Keep the presenting tabs inactive.")
        }
        for row in recent.allElementsBoundByIndex + [chooser.buttons["native.entry.manual"]] {
            XCTAssertTrue(
                row.exists && row.isHittable && viewport.contains(row.frame),
                "Every original action must fit in the medium content viewport: \(row.frame).")
        }
        let space = chooser.staticTexts["Personal"].firstMatch
        XCTAssertTrue(space.exists && viewport.contains(space.frame), "Keep the complete current-space text.")
        attachAddDetent(in: app, grabber: grabber, phase: "Complete populated medium chooser")
        let light = try await waitForShellCanvas(in: space, appearance: .light)
        XCTAssertTrue(light, "Measure the actual light medium chooser canvas.")
        try assertMediumAddCaptionContrast(in: chooser, viewport: viewport)
        try auditPresentedSurface(in: app)
        closeShellSheet(in: app)
        let menu = app.shellElement("shell.space.menu")
        let returned = await waitForNativeAction(menu, in: app)
        XCTAssertTrue(returned, "Closing the chooser must restore the original root Menu.")
        menu.tap()
        let settings = app.shellElement("shell.space.settings")
        XCTAssertTrue(settings.waitForExistence(timeout: shellTimeout))
        settings.tap()
        XCTAssertTrue(app.shellElement("native.settings.form").waitForExistence(timeout: shellTimeout))
        closeShellSheet(in: app)
        XCTAssertTrue(app.buttons["shell.toolbar.add"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["shell.toolbar.add"].isHittable)
    }

    private func assertMediumAddCaptionContrast(in chooser: XCUIElement, viewport: CGRect) throws {
        let recent = chooser.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.recent."))
        XCTAssertEqual(recent.count, 3, "Measure the account caption in every original recent operation.")
        var ratios: [Double] = []
        for (index, row) in recent.allElementsBoundByIndex.enumerated() {
            let captions = row.staticTexts.matching(NSPredicate(format: "label == %@", "Everyday · EUR"))
            let caption = try XCTUnwrap(
                captions.count == 1 ? captions.firstMatch : nil,
                "Each original operation must expose exactly one complete native account caption.")
            ratios.append(
                try mediumAddCaptionContrast(
                    caption, expected: "Everyday · EUR", viewport: viewport,
                    name: "Medium Add account caption \(index + 1)"))
        }
        let headers = chooser.staticTexts.matching(NSPredicate(format: "label == %@", "Repeat recent"))
        let header = try XCTUnwrap(
            headers.count == 1 ? headers.firstMatch : nil,
            "The meaningful native Repeat recent header must occur exactly once.")
        ratios.append(
            try mediumAddCaptionContrast(
                header, expected: "Repeat recent", viewport: viewport, name: "Medium Add Repeat recent header"))
        XCTAssertEqual(ratios.count, 4, "Retain three original captions and the meaningful section header.")
        XCTAssertTrue(
            ratios.allSatisfy { $0 >= 4.5 },
            "Every complete account caption and meaningful header must meet DESIGN.md 4.5:1: \(ratios)")
    }

    private func mediumAddCaptionContrast(
        _ caption: XCUIElement, expected: String, viewport: CGRect, name: String
    ) throws -> Double {
        XCTAssertEqual(caption.label, expected, "Measure the exact complete native caption leaf.")
        _ = try XCTUnwrap(
            caption.exists && viewport.contains(caption.frame) ? caption : nil,
            "The whole native caption must fit below the medium NavigationBar and inside the chooser.")
        let screenshot = caption.screenshot()
        let original = XCTAttachment(screenshot: screenshot)
        original.name = name + " complete native leaf before OCR"
        original.lifetime = .keepAlways
        add(original)
        let pixels = try XCTUnwrap(screenshot.image.cgImage)
        let glyphs = try NativeExactValuePixels.textLeaf(in: pixels)
        let measured = XCTAttachment(image: UIImage(cgImage: glyphs))
        measured.name = name + " measured complete native glyphs"
        measured.lifetime = .keepAlways
        add(measured)
        let ratio = try NativeExactValuePixels.contrast(glyphs)
        let reading = XCTAttachment(
            string: "Actual native glyph contrast: \(ratio); floor: 4.5; label: \(caption.label); "
                + "caption: \(caption.frame); viewport: \(viewport); source: \(name)")
        reading.name = name + " actual ratio and native geometry"
        reading.lifetime = .keepAlways
        add(reading)
        return ratio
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

    private func expandAddSheet(in app: XCUIApplication) async throws {
        let grabber = app.buttons["Sheet Grabber"].firstMatch
        XCTAssertTrue(grabber.waitForExistence(timeout: shellTimeout), "The real native sheet grabber must exist.")
        let window = app.windows.firstMatch.frame
        let initial = grabber.frame
        _ = try XCTUnwrap(
            grabber.isHittable && !initial.isEmpty && window.contains(initial)
                && initial.midY > window.minY + window.height * 0.4 ? initial : nil,
            "The chooser must begin at its actual medium detent before the native drag.")
        attachAddDetent(in: app, grabber: grabber, phase: "Before large-detent drag")
        let start = grabber.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let target = app.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: initial.midX - app.frame.minX, dy: window.minY + window.height * 0.12 - app.frame.minY))
        start.press(forDuration: 0.1, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.1)
        let expanded = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                guard grabber.exists else { return false }
                let frame = grabber.frame
                return !frame.isEmpty && window.contains(frame)
                    && frame.midY < window.minY + window.height * 0.25
                    && frame.midY < initial.midY - 44
            }
        }
        let reached = await XCTWaiter.fulfillment(
            of: [XCTNSPredicateExpectation(predicate: expanded, object: nil)], timeout: shellTimeout)
        attachAddDetent(in: app, grabber: grabber, phase: "After large-detent drag")
        XCTAssertEqual(reached, .completed, "The one native drag must expand the chooser before the unchanged audit.")
        _ = try XCTUnwrap(reached == .completed ? grabber : nil, "The actual large detent must be confirmed.")
    }

    private func attachAddDetent(in app: XCUIApplication, grabber: XCUIElement, phase: String) {
        let geometry = XCTAttachment(
            string: "window: \(app.windows.firstMatch.frame); grabber: \(grabber.frame); "
                + "value: \(String(describing: grabber.value)); "
                + "presenting Add hittable: \(app.buttons["shell.toolbar.add"].isHittable); "
                + "presenting Menu hittable: \(app.buttons["shell.space.menu"].isHittable)\n"
                + app.debugDescription)
        geometry.name = "Add detent " + phase; geometry.lifetime = .keepAlways; add(geometry)
        let pixels = XCTAttachment(screenshot: app.screenshot())
        pixels.name = "Add detent " + phase; pixels.lifetime = .keepAlways; add(pixels)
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

    /// Opens native Add, the Settings sheet, the More menu, and the space menu in turn and audits each one.
    private func auditSheetsAndMenus(launching arguments: [String]) async throws {
        let app = await launchAcceptedShell(arguments)
        selectShellRoot(.overview, in: app)

        openNativeAdd(in: app)
        try auditPresentedSurface(in: app)
        closeShellSheet(in: app)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        captureSettingsAudit(in: app, checkpoint: "Before audit")
        try app.performAccessibilityAudit(for: Self.enforced) { issue in
            self.captureSettingsIssue(issue, in: app)
            return false
        }
        closeShellSheet(in: app)

        let item = openShellMoreMenu(root: .overview, in: app)
        try auditPresentedSurface(in: app)
        dismissShellMenu(item, root: .overview, in: app)

        let spaceMenu = app.shellElement("shell.space.menu")
        XCTAssertTrue(spaceMenu.waitForExistence(timeout: shellTimeout), "The space menu must exist.")
        spaceMenu.tap()
        let settings = app.shellElement("shell.space.settings")
        XCTAssertTrue(settings.waitForExistence(timeout: shellTimeout), "The space menu must open.")
        try auditPresentedSurface(in: app)
    }

    /// Retains each real issue without filtering it from the enforced audit.
    private func auditPresentedSurface(in app: XCUIApplication) throws {
        try app.performAccessibilityAudit(for: Self.enforced) { issue in
            let element = issue.element
            let details = XCTAttachment(
                string: "type: \(issue.auditType.rawValue); compact: \(issue.compactDescription); "
                    + "details: \(issue.detailedDescription)\n"
                    + (element?.debugDescription ?? "No associated accessibility element"))
            details.name = "Unhandled native sheet or menu accessibility issue"
            details.lifetime = .keepAlways
            self.add(details)
            if let element, element.exists {
                let pixels = XCTAttachment(screenshot: element.screenshot())
                pixels.name = "Unhandled native accessibility issue element"
                pixels.lifetime = .keepAlways
                self.add(pixels)
            }
            let hierarchy = XCTAttachment(string: app.debugDescription)
            hierarchy.name = "Native sheet or menu hierarchy at audit failure"
            hierarchy.lifetime = .keepAlways
            self.add(hierarchy)
            let screen = XCTAttachment(screenshot: app.screenshot())
            screen.name = "Native sheet or menu at audit failure"
            screen.lifetime = .keepAlways
            self.add(screen)
            return false
        }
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

    private func openNativeAdd(in app: XCUIApplication) {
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
        tree.name = "Add original hierarchy and native presentation geometry before audit"
        tree.lifetime = .keepAlways
        add(tree)
        XCTAssertTrue(scale.isFinite)
        XCTAssertGreaterThan(scale, 0)
        XCTAssertFalse(window.isEmpty)
        XCTAssertFalse(rootFrame.isEmpty)
        XCTAssertFalse(bar.isEmpty)
        let windowPixels = ShellTextReading.pixelFrame(window, scale: scale)
        let barPixels = ShellTextReading.pixelFrame(bar, scale: scale)
        XCTAssertEqual(windowPixels, ShellTextReading.pixelFrame(rootWindow, scale: scale))
        XCTAssertTrue(windowPixels.contains(barPixels), "The complete Add navigation bar must fit the app window.")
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
