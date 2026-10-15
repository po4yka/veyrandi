import XCTest

/// Runs the system accessibility audit on the installed app. The audit is the engine of the Accessibility Inspector
/// audit. It does not speak. VoiceOver speech, the reading order by ear, and the focus return after a sheet need a
/// person with VoiceOver.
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

    func testSheetsAndMenusPassTheAudit() throws {
        try auditSheetsAndMenus(launching: ShellLaunch.english)
    }

    func testSheetsAndMenusPassTheAuditAtTheLargestTextSize() throws {
        try auditSheetsAndMenus(launching: ShellLaunch.english + ShellLaunch.largestText)
    }

    func testRussianSheetsAndMenusPassTheAuditAtTheLargestTextSize() throws {
        try auditSheetsAndMenus(launching: ShellLaunch.russian + ShellLaunch.largestText)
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
