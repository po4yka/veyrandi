import XCTest

/// Runs the system accessibility audit on the installed app. The audit is the engine of the Accessibility Inspector
/// audit. It does not speak. VoiceOver speech, the reading order by ear, and the focus return after a sheet need a
/// person with VoiceOver.
///
/// The tests enforce the four semantic audit types: element detection, hit region, element description, and trait.
/// They do not enforce contrast, Dynamic Type, and clipped text on every screen. On this shell those three report only
/// text that the system draws. These are the toolbar items (the system caps their text size), the secondary text of the
/// Settings form, and the `ContentUnavailableView` of the empty states. A measurement of the live text size and the
/// screenshots show that the empty-state text scales and does not clip. So those reports are not defects of the shell
/// (see `evidence.md`, task 16.9). Contrast and text size have their own checks: the snapshot cases and the manual
/// look review. The Add sheet has its own frame check at the largest text size in `ShellSheetTests`, because it once
/// opened with its message cut off. The clipped-text audit is not used for it: it reports the English message of the
/// sheet while the whole text is visible.
@MainActor
final class ShellAccessibilityTests: XCTestCase {
    private static let enforced: XCUIAccessibilityAuditType = [
        .elementDetection, .hitRegion, .sufficientElementDescription, .trait,
    ]

    func testEveryRootPassesTheAudit() throws {
        let app = launchShell(ShellLaunch.english)

        try auditEveryRoot(of: app)
    }

    func testEveryRootPassesTheAuditAtTheLargestTextSize() throws {
        let app = launchShell(ShellLaunch.english + ShellLaunch.largestText)

        try auditEveryRoot(of: app)
    }

    func testSheetsAndMenusPassTheAudit() throws {
        try auditSheetsAndMenus(launching: ShellLaunch.english)
    }

    func testSheetsAndMenusPassTheAuditAtTheLargestTextSize() throws {
        try auditSheetsAndMenus(launching: ShellLaunch.english + ShellLaunch.largestText)
    }

    func testRussianSheetsAndMenusPassTheAuditAtTheLargestTextSize() throws {
        try auditSheetsAndMenus(launching: ShellLaunch.russian + ShellLaunch.largestText)
    }

    func testPopulatedOverviewAndCustomizationPassTheAudit() throws {
        try auditPopulatedOverview(launching: ShellLaunch.english, showingAction: "Show amounts")
    }

    func testRussianPopulatedOverviewAndCustomizationPassTheAuditAtTheLargestTextSize() throws {
        try auditPopulatedOverview(
            launching: ShellLaunch.russian + ShellLaunch.largestText, showingAction: "Показать суммы")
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

    /// Opens the Add sheet, the Settings sheet, the More menu, and the space menu in turn and audits each one.
    private func auditSheetsAndMenus(launching arguments: [String]) throws {
        let app = launchShell(arguments)

        openShellSheet(from: "shell.toolbar.add", in: app)
        try app.performAccessibilityAudit(for: Self.enforced)
        closeShellSheet(in: app)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        try app.performAccessibilityAudit(for: Self.enforced)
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

    /// Selects each root in turn, waits for its empty state, and audits it.
    private func auditEveryRoot(of app: XCUIApplication) throws {
        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let emptyState = app.shellElement(root.emptyIdentifier)
            XCTAssertTrue(emptyState.waitForExistence(timeout: shellTimeout), "\(root) must show its state.")
            try app.performAccessibilityAudit(for: Self.enforced)
        }
    }
}
