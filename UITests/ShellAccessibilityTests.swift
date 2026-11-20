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
    static let enforced: XCUIAccessibilityAuditType = [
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

    /// The populated chooser opens at medium, expands with the native grabber, and passes all enforced audit types.
    func testPopulatedAddCanExpandUsingTheNativeGrabber() async throws {
        let app = launchShell(ShellLaunch.english)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.add", in: app)
        XCTAssertTrue(
            app.buttons["native.entry.manual"].waitForExistence(timeout: shellTimeout), "The actual chooser must open.")
        try await expandAddSheet(in: app)
        let recent = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.recent."))
            .firstMatch
        XCTAssertTrue(
            recent.waitForExistence(timeout: shellTimeout), "The large chooser must show its populated recent records.")
        try auditPresentedSurface(in: app)
    }

    /// The With AI methods make the populated chooser longer than the medium detent, so the recent records are
    /// checked after the native grabber expands it to large.
    func testPopulatedLargeAddShowsAllRecentRowsAndPassesTheAudit() async throws {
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
        XCTAssertTrue(app.buttons["shell.sheet.close"].isHittable)
        XCTAssertFalse(app.buttons["shell.toolbar.add"].isHittable)
        XCTAssertFalse(app.buttons["shell.space.menu"].isHittable)
        for root in ShellRoot.allCases {
            XCTAssertFalse(shellTabButton(root, in: app).isHittable, "Keep the presenting tabs inactive.")
        }
        try await expandAddSheet(in: app)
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
        for row in recent.allElementsBoundByIndex + [chooser.buttons["native.entry.manual"]] {
            XCTAssertTrue(
                row.exists && row.isHittable && viewport.contains(row.frame),
                "Every original action must fit in the large content viewport: \(row.frame).")
        }
        let space = chooser.staticTexts["Personal"].firstMatch
        XCTAssertTrue(space.exists && viewport.contains(space.frame), "Keep the complete current-space text.")
        attachAddDetent(in: app, grabber: grabber, phase: "Complete populated large chooser")
        let light = try await waitForShellCanvas(in: space, appearance: .light)
        XCTAssertTrue(light, "Measure the actual light large chooser canvas.")
        try assertAddCaptionContrast(in: chooser, viewport: viewport)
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

    private func assertAddCaptionContrast(in chooser: XCUIElement, viewport: CGRect) throws {
        let recent = chooser.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.recent."))
        XCTAssertEqual(recent.count, 3, "Measure the account caption in every original recent operation.")
        var ratios: [Double] = []
        for (index, row) in recent.allElementsBoundByIndex.enumerated() {
            let captions = row.staticTexts.matching(NSPredicate(format: "label == %@", "Everyday · EUR"))
            let caption = try XCTUnwrap(
                captions.count == 1 ? captions.firstMatch : nil,
                "Each original operation must expose exactly one complete native account caption.")
            ratios.append(
                try addCaptionContrast(
                    caption, expected: "Everyday · EUR", viewport: viewport,
                    name: "Add account caption \(index + 1)"))
        }
        let headers = chooser.staticTexts.matching(NSPredicate(format: "label == %@", "Repeat recent"))
        let header = try XCTUnwrap(
            headers.count == 1 ? headers.firstMatch : nil,
            "The meaningful native Repeat recent header must occur exactly once.")
        ratios.append(
            try addCaptionContrast(
                header, expected: "Repeat recent", viewport: viewport, name: "Add Repeat recent header"))
        XCTAssertEqual(ratios.count, 4, "Retain three original captions and the meaningful section header.")
        XCTAssertTrue(
            ratios.allSatisfy { $0 >= 4.5 },
            "Every complete account caption and meaningful header must meet DESIGN.md 4.5:1: \(ratios)")
    }

    private func addCaptionContrast(
        _ caption: XCUIElement, expected: String, viewport: CGRect, name: String
    ) throws -> Double {
        XCTAssertEqual(caption.label, expected, "Measure the exact complete native caption leaf.")
        _ = try XCTUnwrap(
            caption.exists && viewport.contains(caption.frame) ? caption : nil,
            "The whole native caption must fit below the NavigationBar and inside the chooser.")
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
        if ProcessInfo.processInfo.environment["VEYRANDI_SETTINGS_BASELINE_VOICEOVER"] == "1" {
            try await auditSettingsBaselineVoiceOver()
            return
        }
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
        try app.performAccessibilityAudit(for: Self.enforced) { issue in
            self.captureSettingsIssue(issue, in: app)
            return false
        }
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
        if ProcessInfo.processInfo.environment["VEYRANDI_SETTINGS_STAGED_SCROLL"] == "1" {
            try await auditStagedSettings(launching: arguments)
            return
        }
        let app = await launchAcceptedShell(arguments)
        selectShellRoot(.overview, in: app)

        openNativeAdd(in: app)
        try auditPresentedSurface(in: app)
        closeShellSheet(in: app)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        captureSettingsAudit(in: app, checkpoint: "Before audit")
        let foregroundScroll = ProcessInfo.processInfo.environment["VEYRANDI_SETTINGS_FOREGROUND_SCROLL"] == "1"
        if ProcessInfo.processInfo.environment["VEYRANDI_SETTINGS_INSPECTOR_PAUSE"] == "1" || foregroundScroll {
            try await auditSettingsForInspector(in: app, foregroundScroll: foregroundScroll)
        } else {
            try app.performAccessibilityAudit(for: Self.enforced) { issue in
                self.captureSettingsIssue(issue, in: app)
                return false
            }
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

    func openNativeAdd(in app: XCUIApplication) {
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

private extension ShellAccessibilityTests {
    func auditSettingsForInspector(in app: XCUIApplication, foregroundScroll: Bool) async throws {
        let previousContinuation = continueAfterFailure
        continueAfterFailure = true
        defer { continueAfterFailure = previousContinuation }
        var originalIssues: [String] = []
        var originalError: (any Error)?
        do {
            try app.performAccessibilityAudit(for: Self.enforced) { issue in
                originalIssues.append(self.captureSettingsIssue(issue, in: app))
                return false
            }
        } catch {
            originalError = error
        }
        var diagnosticError: (any Error)?
        if foregroundScroll {
            do {
                try auditSettingsAfterForegroundScroll(in: app)
            } catch {
                diagnosticError = error
            }
        } else if !originalIssues.isEmpty, let ready = settingsInspectorReadiness(in: app, issues: originalIssues) {
            let attachment = XCTAttachment(string: ready)
            attachment.name = "Settings Inspector original failure readiness"
            attachment.lifetime = .keepAlways
            add(attachment)
            print(ready)
            do {
                try await Task.sleep(for: .seconds(300))
            } catch {
                diagnosticError = error
            }
        }
        if let originalError { throw originalError }
        if let diagnosticError { throw diagnosticError }
    }

    func auditSettingsAfterForegroundScroll(in app: XCUIApplication) throws {
        let forms = app.collectionViews.matching(identifier: "native.settings.form")
        let bars = app.navigationBars.matching(identifier: "Settings")
        let closes = app.buttons.matching(identifier: "shell.sheet.close")
        let windows = app.windows.containing(.collectionView, identifier: "native.settings.form")
            .containing(.navigationBar, identifier: "Settings").containing(.button, identifier: "shell.sheet.close")
        let rows = forms.firstMatch.buttons.matching(identifier: "native.settings.payees")
        let pid: (String) -> Int32? = { header in
            guard let marker = header.range(of: "pid: ") else { return nil }
            return Int32(header[marker.upperBound...].prefix(while: \.isNumber))
        }
        let finite: (CGRect) -> Bool = { frame in
            !frame.isNull && !frame.isEmpty && !frame.isInfinite
                && [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite)
        }
        guard forms.count == 1, bars.count == 1, closes.count == 1, windows.count == 1, rows.count == 1,
            let originalPID = pid(String(app.debugDescription.prefix { $0 != "\n" })), originalPID > 0
        else {
            captureSettingsAudit(in: app, checkpoint: "Foreground comparison owner unavailable")
            XCTFail("One current Settings window, Form, bar, Close and observed Payees row must own the comparison.")
            return
        }
        let window = windows.firstMatch, form = forms.firstMatch
        let before = [window.frame, form.frame, bars.firstMatch.frame, closes.firstMatch.frame, rows.firstMatch.frame]
        let body = before[1].intersection(before[0])
        let top = max(body.minY, before[2].maxY)
        let clear = CGRect(x: body.minX, y: top, width: body.width, height: max(0, body.maxY - top))
        captureSettingsAudit(in: app, checkpoint: "Foreground comparison before one scroll")
        guard before.allSatisfy(finite), finite(clear), clear.height > 88,
            before[0].contains(before[1]), before[0].contains(before[2]), before[2].contains(before[3]),
            clear.intersects(before[4]), form.isHittable, !app.keyboards.firstMatch.exists
        else {
            XCTFail("The measured Settings body and original row must support one clear native foreground drag.")
            return
        }
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(
            CGVector(dx: clear.midX - before[0].minX, dy: clear.minY + clear.height * 0.75 - before[0].minY))
        let end = origin.withOffset(
            CGVector(dx: clear.midX - before[0].minX, dy: clear.minY + clear.height * 0.25 - before[0].minY))
        start.press(forDuration: 0.05, thenDragTo: end)
        captureSettingsAudit(in: app, checkpoint: "Foreground comparison after one scroll")
        guard forms.count == 1, bars.count == 1, closes.count == 1, windows.count == 1, rows.count == 1,
            pid(String(app.debugDescription.prefix { $0 != "\n" })) == originalPID, !app.keyboards.firstMatch.exists
        else {
            XCTFail("The same Settings owners and application PID must remain after the one foreground scroll.")
            return
        }
        let after = [window.frame, form.frame, bars.firstMatch.frame, closes.firstMatch.frame, rows.firstMatch.frame]
        guard after.allSatisfy(finite), before.prefix(4) == after.prefix(4), clear.intersects(after[4]),
            after[4].minY < before[4].minY, after[4].minX == before[4].minX,
            after[4].size == before[4].size
        else {
            XCTFail("Only the identified foreground row may move upward; the Settings host geometry must stay fixed.")
            return
        }
        try XCTContext.runActivity(named: "Settings foreground-scroll diagnostic: second unhandled audit") { _ in
            try app.performAccessibilityAudit(for: Self.enforced) { issue in
                self.captureSettingsIssue(issue, in: app)
                return false
            }
        }
    }

    func settingsInspectorReadiness(in app: XCUIApplication, issues: [String]) -> String? {
        let application = String(app.debugDescription.prefix { $0 != "\n" })
        guard let marker = application.range(of: "pid: "),
            let appPID = Int32(application[marker.upperBound...].prefix(while: \.isNumber)), appPID > 0
        else {
            let attachment = XCTAttachment(string: "Application PID unavailable; no Inspector pause.\n" + application)
            attachment.name = "Settings Inspector readiness unavailable"
            attachment.lifetime = .keepAlways
            add(attachment)
            return nil
        }
        let checkpoint =
            ProcessInfo.processInfo.environment["VEYRANDI_SETTINGS_INSPECTOR_SOURCE_CHECKPOINT"]
            ?? "not supplied"
        return "SETTINGS_INSPECTOR_READY app_pid=\(appPID) pause_seconds=300 issues=\(issues.count)\n"
            + "route checkpoint: original Add audit -> Close -> Settings original audit finding\n"
            + "fixture source: \(#fileID):\(#line); source checkpoint: \(checkpoint)\n"
            + "application snapshot: \(application)\n" + issues.joined(separator: "\n---\n")
    }

}

private extension ShellAccessibilityTests {
    func auditStagedSettings(launching arguments: [String]) async throws {
        let environment = ProcessInfo.processInfo.environment
        guard environment["VEYRANDI_SETTINGS_INSPECTOR_PAUSE"] != "1",
            environment["VEYRANDI_SETTINGS_FOREGROUND_SCROLL"] != "1"
        else {
            XCTFail("The staged Settings diagnostic must not share another diagnostic flag.")
            return
        }
        let continuation = continueAfterFailure
        defer { continueAfterFailure = continuation }
        var originalError: (any Error)?
        var shiftedError: (any Error)?
        for stage in SettingsScrollStage.allCases {
            let app = await launchAcceptedShell(arguments)
            selectShellRoot(.overview, in: app)
            openNativeAdd(in: app)
            do {
                try app.performAccessibilityAudit(for: Self.enforced)
            } catch {
                shiftedError = shiftedError ?? error
                app.terminate()
                continue
            }
            closeShellSheet(in: app)
            openShellSheet(from: "shell.toolbar.avatar", in: app)
            continueAfterFailure = true
            do {
                try stagedSettingsAudit(in: app, checkpoint: "\(stage) baseline")
            } catch {
                originalError = originalError ?? error
            }
            if arrangeSettingsStage(stage, in: app) {
                do {
                    try stagedSettingsAudit(in: app, checkpoint: "\(stage) shifted")
                } catch {
                    shiftedError = shiftedError ?? error
                }
            }
            app.terminate()
        }
        if let originalError { throw originalError }
        if let shiftedError { throw shiftedError }
    }

    func stagedSettingsAudit(in app: XCUIApplication, checkpoint: String) throws {
        captureSettingsAudit(in: app, checkpoint: "Staged \(checkpoint)")
        var count = 0
        defer {
            let facts = XCTAttachment(string: "stage checkpoint: \(checkpoint); unhandled issue count: \(count)")
            facts.name = "Settings staged audit count: \(checkpoint)"
            facts.lifetime = .keepAlways
            add(facts)
        }
        try XCTContext.runActivity(named: "Settings staged localization: \(checkpoint)") { _ in
            try app.performAccessibilityAudit(for: Self.enforced) { issue in
                count += 1
                self.captureSettingsIssue(issue, in: app)
                return false
            }
        }
    }

    func arrangeSettingsStage(_ stage: SettingsScrollStage, in app: XCUIApplication) -> Bool {
        guard let initial = settingsStageObservation(in: app), let target = initial.target(stage),
            initial.targets.allSatisfy({ frame in frame.map { initial.clear.contains($0) } == true })
        else {
            captureSettingsAudit(in: app, checkpoint: "Staged \(stage) original owners unavailable")
            XCTFail("The staged comparison needs unique, finite and fully visible original Settings anchors.")
            return false
        }
        var current = initial
        var unconsumed: CGFloat = 0
        for movement in 0...4 {
            let travel = initial.row.minY - current.row.minY
            let projected = target.offsetBy(dx: 0, dy: -travel)
            captureSettingsStage(
                in: app, stage: stage, movement: movement,
                facts: "initial: \(initial)\ncurrent: \(current)\nprojected target: \(projected)\n"
                    + "actual target: \(String(describing: current.target(stage)))\n"
                    + "observed travel: \(travel); preceding unconsumed travel: \(unconsumed)")
            guard current.matches(initial, travel: travel),
                current.target(stage).map({ ShellFrameContainment.equivalentFrame($0, projected) }) ?? true
            else {
                XCTFail("The two actual Settings anchors must agree on travel, shapes, PID and native owners.")
                return false
            }
            if projected.maxY <= current.clear.minY {
                let retained = current.retainsFollowing(stage, from: initial, travel: travel)
                XCTAssertTrue(retained, "The stage must keep every required following footer/header fully visible.")
                return retained
            }
            guard movement < 4 else { break }
            let requested = min(projected.maxY - current.clear.minY + unconsumed, current.clear.height / 2)
            guard requested.isFinite, requested > 0, requested <= current.clear.height / 2 else { break }
            let origin = app.windows.containing(.collectionView, identifier: "native.settings.form")
                .firstMatch.coordinate(withNormalizedOffset: .zero)
            let startY = current.clear.minY + current.clear.height * 0.75
            var panFacts = "requested: \(requested); start/end Y: \(startY)/\(startY - requested)"
            let laneX = current.panX(from: startY, to: startY - requested, facts: &panFacts)
            captureSettingsStage(in: app, stage: stage, movement: movement, facts: panFacts)
            guard let laneX else {
                XCTFail("The staged drag needs a measured clear Form lane outside every current realized cell.")
                return false
            }
            let start = origin.withOffset(
                CGVector(
                    dx: laneX - current.hosts[0].minX,
                    dy: startY - current.hosts[0].minY))
            let end = origin.withOffset(
                CGVector(
                    dx: laneX - current.hosts[0].minX,
                    dy: startY - requested - current.hosts[0].minY))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
            guard let next = settingsStageObservation(in: app) else {
                captureSettingsAudit(in: app, checkpoint: "Staged \(stage) moved owners unavailable")
                XCTFail("The moved Settings anchors must remain unique and measurable.")
                return false
            }
            let observed = current.row.minY - next.row.minY
            unconsumed = max(0, requested - observed)
            captureSettingsStage(
                in: app, stage: stage, movement: movement + 1,
                facts: "requested: \(requested); observed: \(observed); unconsumed: \(unconsumed)")
            guard observed.isFinite, observed > 0 else {
                XCTFail("Each measured Settings drag must move the same actual row upward.")
                return false
            }
            current = next
        }
        XCTFail("Four measured native drags must establish the exact staged boundary.")
        return false
    }

    func captureSettingsStage(in app: XCUIApplication, stage: SettingsScrollStage, movement: Int, facts: String) {
        let attachment = XCTAttachment(string: facts)
        attachment.name = "Settings staged geometry: \(stage) movement \(movement)"
        attachment.lifetime = .keepAlways
        add(attachment)
        captureSettingsAudit(in: app, checkpoint: "Staged \(stage) movement \(movement)")
    }

    func settingsStageObservation(in app: XCUIApplication) -> SettingsStageObservation? {
        let forms = app.collectionViews.matching(identifier: "native.settings.form")
        let bars = app.navigationBars.matching(identifier: "Settings")
        let closes = app.buttons.matching(identifier: "shell.sheet.close")
        let windows = app.windows.containing(.collectionView, identifier: "native.settings.form")
            .containing(.navigationBar, identifier: "Settings").containing(.button, identifier: "shell.sheet.close")
        let form = forms.firstMatch
        let scopes = form.staticTexts.matching(identifier: "native.settings.scope.space")
        let headers = form.cells.containing(.staticText, identifier: "native.settings.scope.space")
        let rows = form.buttons.matching(identifier: "native.settings.payees")
        let toggles = form.switches.matching(identifier: "shell.settings.amounts")
        let footer = "Hides amounts across the app. The setting resets when the app restarts."
        let footers = form.staticTexts.matching(identifier: footer)
        let application = String(app.debugDescription.prefix { $0 != "\n" })
        guard forms.count == 1, bars.count == 1, closes.count == 1, windows.count == 1,
            scopes.count == 1, headers.count == 1, rows.count == 1, toggles.count <= 1, footers.count <= 1,
            app.staticTexts.matching(identifier: "native.settings.scope.space").count == scopes.count,
            app.buttons.matching(identifier: "native.settings.payees").count == rows.count,
            app.switches.matching(identifier: "shell.settings.amounts").count == toggles.count,
            app.staticTexts.matching(identifier: footer).count == footers.count,
            let marker = application.range(of: "pid: "),
            let pid = Int32(application[marker.upperBound...].prefix(while: { $0.isNumber })), pid > 0,
            form.isHittable, !app.keyboards.firstMatch.exists
        else { return nil }
        let hosts = [windows.firstMatch.frame, form.frame, bars.firstMatch.frame, closes.firstMatch.frame]
        let body = hosts[0].intersection(hosts[1])
        let top = max(body.minY, hosts[2].maxY)
        let clear = CGRect(x: body.minX, y: top, width: body.width, height: body.maxY - top)
        let observation = SettingsStageObservation(
            pid: pid, hosts: hosts, clear: clear, cells: form.cells.allElementsBoundByIndex.map(\.frame),
            toggle: toggles.count == 1 ? toggles.firstMatch.frame : nil,
            footer: footers.count == 1 ? footers.firstMatch.frame : nil,
            scope: headers.firstMatch.frame, row: rows.firstMatch.frame)
        return observation.valid ? observation : nil
    }
}

private enum SettingsScrollStage: Int, CaseIterable {
    case toggle, footer, scope
}

private struct SettingsStageObservation {
    let pid: Int32
    let hosts: [CGRect]
    let clear: CGRect
    let cells: [CGRect]
    let toggle: CGRect?
    let footer: CGRect?
    let scope: CGRect
    let row: CGRect

    var targets: [CGRect?] { [toggle, footer, scope] }

    var valid: Bool {
        let frames = hosts + [clear, scope, row] + cells + targets.compactMap { $0 }
        return !cells.isEmpty
            && frames.allSatisfy { frame in
                !frame.isNull && !frame.isInfinite && !frame.isEmpty
                    && [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy { $0.isFinite }
            } && clear.height > 88 && hosts[0].contains(hosts[1]) && hosts[0].contains(hosts[2])
            && hosts[2].contains(hosts[3]) && clear.intersects(row)
    }

    func target(_ stage: SettingsScrollStage) -> CGRect? { targets[stage.rawValue] }

    func panX(from startY: CGFloat, to endY: CGFloat, facts: inout String) -> CGFloat? {
        facts += "\nOwned current Form cells: \(cells); Form/clear viewport: \(hosts[1])/\(clear)"
        guard let edge = cells.map(\.minX).min(), edge > clear.minX else { return nil }
        let laneX = clear.minX + (edge - clear.minX) / 2
        let start = CGPoint(x: laneX, y: startY), end = CGPoint(x: laneX, y: endY)
        let low = min(startY, endY), high = max(startY, endY)
        let outside = cells.allSatisfy {
            laneX < $0.minX || laneX > $0.maxX || high < $0.minY || low > $0.maxY
        }
        let inside =
            clear.contains(start) && clear.contains(end)
            && hosts[1].contains(start) && hosts[1].contains(end)
        facts +=
            "\nLeading strip: \(clear.minX)..\(edge); X: \(laneX); start/end: \(start)/\(end); "
            + "inside Form/clear viewport: \(inside); outside every realized cell: \(outside)"
        guard laneX.isFinite, startY.isFinite, endY.isFinite,
            laneX > clear.minX, laneX < edge, inside, outside
        else { return nil }
        return laneX
    }

    func retainsFollowing(_ stage: SettingsScrollStage, from initial: Self, travel: CGFloat) -> Bool {
        zip(targets, initial.targets).dropFirst(stage.rawValue + 1).allSatisfy { current, original in
            guard let current, let original else { return false }
            return clear.contains(current)
                && ShellFrameContainment.equivalentFrame(current, original.offsetBy(dx: 0, dy: -travel))
        }
    }

    func matches(_ initial: Self, travel: CGFloat) -> Bool {
        pid == initial.pid && hosts.count == initial.hosts.count && travel.isFinite && travel >= 0
            && zip(hosts, initial.hosts).allSatisfy { ShellFrameContainment.equivalentFrame($0, $1) }
            && ShellFrameContainment.equivalentFrame(clear, initial.clear)
            && ShellFrameContainment.equivalentFrame(scope, initial.scope.offsetBy(dx: 0, dy: -travel))
            && ShellFrameContainment.equivalentFrame(row, initial.row.offsetBy(dx: 0, dy: -travel))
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
