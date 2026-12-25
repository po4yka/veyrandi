import XCTest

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
        let portraitFitsWord = app.windows.firstMatch.frame.width >= Self.proMaxWidth
        let (add, wordWidth) = collapse(.overview, in: app)
        assertAdd(add, showsWord: portraitFitsWord, wordWidth: wordWidth, "in portrait")

        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true))
        assertAdd(add, showsWord: !portraitFitsWord, wordWidth: wordWidth, "in landscape")
        XCTAssertFalse(app.shellElement("shell.toolbar.avatar").isHittable, "The bar must stay collapsed.")

        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitForShellWindow(in: app, landscape: false))
        assertAdd(add, showsWord: portraitFitsWord, wordWidth: wordWidth, "in portrait again")
    }

    private static let proMaxWidth: CGFloat = 440

    private func assertAdd(_ add: XCUIElement, showsWord: Bool, wordWidth: CGFloat, _ pose: String) {
        let reached = pollUntil {
            showsWord ? abs(add.frame.width - wordWidth) <= 1 : add.frame.width < wordWidth - 1
        }
        XCTAssertEqual(
            reached, .completed,
            "Add must show \(showsWord ? "its word" : "its symbol only") \(pose): "
                + "\(add.frame.width), with the word \(wordWidth).")
    }

    private func collapse(_ root: ShellRoot, in app: XCUIApplication) -> (add: XCUIElement, wordWidth: CGFloat) {
        selectShellRoot(root, in: app)
        let container = app.shellElement(root.containerIdentifier)
        XCTAssertTrue(container.waitForExistence(timeout: shellTimeout), "\(root) must show its content.")
        let add = app.buttons["shell.toolbar.add"]
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        let wordWidth = add.frame.width
        let avatar = app.shellElement("shell.toolbar.avatar")
        for _ in 0..<6 {
            guard avatar.exists && avatar.isHittable else { break }
            container.swipeUp(velocity: .slow)
        }
        XCTAssertFalse(avatar.exists && avatar.isHittable, "The bar of \(root) must collapse.")
        return (add, wordWidth)
    }
}
