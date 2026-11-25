import XCTest

/// The collapsed navigation bar of a root keeps its title in Russian at a large text size: Add gives its word up
/// when the word leaves no room for the title, and keeps it when it fits. A frame cannot show a cut title; the
/// screenshots of the change show the complete text.
@MainActor
final class ShellCollapsedTitleFitTests: XCTestCase {
    func testRussianLargeTextKeepsTheCollapsedTitleOnOverviewAndPlanning() {
        let app = launchShell(
            ShellLaunch.russian
                + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"]
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        for root in [ShellRoot.overview, .planning] {
            let (add, wordWidth) = collapse(root, in: app)
            let title = app.navigationBars[root.titles[1]].staticTexts[root.titles[1]].firstMatch
            XCTAssertTrue(
                title.waitForExistence(timeout: shellTimeout), "The collapsed bar of \(root) must show its title.")
            XCTAssertTrue(title.isHittable, "The collapsed title of \(root) must be on the screen.")
            XCTAssertGreaterThan(title.frame.width, 0)
            XCTAssertLessThan(
                abs(title.frame.midY - add.frame.midY), add.frame.height,
                "The title of \(root) must be the inline title, in the row of the toolbar items.")
            XCTAssertLessThanOrEqual(title.frame.maxX, app.shellElement(root.contextIdentifier).frame.minX)
            XCTAssertTrue(add.isHittable, "Add must stay in the collapsed bar of \(root).")
            XCTAssertEqual(add.label, "Добавить", "Add keeps its accessibility label without its word.")
            XCTAssertLessThan(add.frame.width, wordWidth, "Add must show its symbol only on \(root).")
        }
    }

    func testEnglishDefaultTextKeepsTheWordOfAddInTheCollapsedBar() {
        let app = launchShell(
            ShellLaunch.english
                + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let (add, wordWidth) = collapse(.overview, in: app)
        XCTAssertTrue(app.navigationBars["Overview"].staticTexts["Overview"].firstMatch.exists)
        XCTAssertEqual(add.frame.width, wordWidth, accuracy: 1, "Add must keep its word when the word fits.")
    }

    func testRotationGivesTheCollapsedAddItsFormAgain() {
        let app = launchShell(
            ShellLaunch.russian
                + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let (add, wordWidth) = collapse(.overview, in: app)
        XCTAssertLessThan(add.frame.width, wordWidth, "Portrait has no room for the word in Russian.")

        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true))
        let wide = NSPredicate { _, _ in abs(add.frame.width - wordWidth) <= 1 }
        expectation(for: wide, evaluatedWith: nil)
        waitForExpectations(timeout: shellTimeout)
        XCTAssertFalse(app.shellElement("shell.toolbar.avatar").isHittable, "The bar must stay collapsed.")

        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitForShellWindow(in: app, landscape: false))
        let narrow = NSPredicate { _, _ in add.frame.width < wordWidth - 1 }
        expectation(for: narrow, evaluatedWith: nil)
        waitForExpectations(timeout: shellTimeout)
    }

    /// Scrolls the root until the avatar leaves the bar. Returns Add and its width at the top of the root.
    private func collapse(_ root: ShellRoot, in app: XCUIApplication) -> (add: XCUIElement, wordWidth: CGFloat) {
        selectShellRoot(root, in: app)
        let container = app.shellElement(root.containerIdentifier)
        XCTAssertTrue(container.waitForExistence(timeout: shellTimeout), "\(root) must show its content.")
        let add = app.buttons["shell.toolbar.add"]
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        let wordWidth = add.frame.width
        let avatar = app.shellElement("shell.toolbar.avatar")
        for _ in 0..<6 where avatar.exists && avatar.isHittable { container.swipeUp(velocity: .slow) }
        XCTAssertFalse(avatar.exists && avatar.isHittable, "The bar of \(root) must collapse.")
        return (add, wordWidth)
    }
}
