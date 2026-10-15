import CoreGraphics
import XCTest

/// Drives SpringBoard to inspect the real app-switcher snapshot of the installed application.
@MainActor
final class ShellPrivacyCoverTests: XCTestCase {
    func testRootPrivacyCoverInTheAppSwitcher() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        let visible = try captureCard(checkpoint: "Overview with amounts shown")
        XCTAssertTrue(
            visible.phrases.contains("Overview"),
            "The positive control must read the app image, not its external label.")
        restore(app)
        let amounts = shellContextItem(.overview, in: app)
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Show amounts"))

        for cycle in 1...2 {
            try captureCard(checkpoint: "Overview with amounts hidden · cycle \(cycle)").assertCover()
            restore(app)
            XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Show amounts"))
            XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
        }
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Hide amounts"))
        let uncovered = try captureCard(checkpoint: "Overview after amounts are shown again")
        XCTAssertTrue(uncovered.phrases.contains("Overview"))
        restore(app)
        XCTAssertTrue(amounts.isHittable)
    }

    func testSettingsPrivacyCoverInTheAppSwitcher() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let visible = try captureCard(checkpoint: "Settings with amounts shown")
        XCTAssertTrue(
            visible.phrases.contains("Hide amounts"), "The positive control must read the actual Settings form.")
        restore(app)
        let toggle = app.switches.matching(identifier: "shell.settings.amounts").firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(toggle.value as? String, "0")
        setShellSwitch(toggle, to: "1")

        for cycle in 1...2 {
            try captureCard(checkpoint: "Settings with amounts hidden · cycle \(cycle)").assertCover()
            restore(app)
            XCTAssertTrue(app.shellElement("shell.sheet.close").waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(waitForShell(toggle, property: "value", equals: "1"))
        }
        setShellSwitch(toggle, to: "0")
        let uncovered = try captureCard(checkpoint: "Settings after amounts are shown again")
        XCTAssertTrue(uncovered.phrases.contains("Hide amounts"))
        restore(app)
        XCTAssertTrue(toggle.isHittable)
        XCTAssertTrue(waitForShell(toggle, property: "value", equals: "0"))
        closeShellSheet(in: app)
        XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
    }

    /// The system card AX frame excludes SpringBoard's app-name label above the snapshot. Its identifier includes
    /// the app bundle and a scene identifier, so neither another card nor the external title can satisfy the query.
    /// The cover also applies to an inactive scene. The app switcher does not require XCTest to report the app as
    /// background, so capture waits for the actual system container and visible card instead of an app-state enum.
    private func captureCard(checkpoint: String) throws -> SwitcherImageInspection {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let start = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.99))
        let end = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: 250, thenHoldForDuration: 0.5)
        attachSwitcher(springboard, checkpoint: checkpoint)
        let content = springboard.otherElements.matching(identifier: "AppSwitcherContentView").firstMatch
        XCTAssertTrue(content.waitForExistence(timeout: shellTimeout), "The actual app switcher must be open.")
        let cards = content.otherElements.matching(
            identifier: "card:dev.po4yka.veyrandi:sceneID:dev.po4yka.veyrandi-default"
        )
        var card = cards.firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
        for _ in 0..<3 {
            let viewport = content.frame
            if viewport.contains(card.frame) { break }
            let movingLeft = card.frame.midX > viewport.midX
            let start = content.coordinate(withNormalizedOffset: CGVector(dx: movingLeft ? 0.75 : 0.25, dy: 0.5))
            let end = content.coordinate(withNormalizedOffset: CGVector(dx: movingLeft ? 0.25 : 0.75, dy: 0.5))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: 250, thenHoldForDuration: 0.5)
            let framedCard = cards.firstMatch
            card = framedCard
            XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
            let contained = XCTNSPredicateExpectation(
                predicate: NSPredicate { _, _ in viewport.contains(framedCard.frame) }, object: nil)
            if XCTWaiter.wait(for: [contained], timeout: 2) == .completed { break }
        }
        attachSwitcher(springboard, checkpoint: checkpoint + " · after paging")
        XCTAssertTrue(card.isHittable, "The application card must be visible and tappable in the app switcher.")
        XCTAssertGreaterThan(card.frame.width, 0)
        XCTAssertGreaterThan(card.frame.height, 0)
        XCTAssertTrue(springboard.frame.contains(card.frame), "The whole card must be within the native screen frame.")
        let screenshot = card.screenshot()
        attach(screenshot, name: checkpoint + " · app card")
        let image = try XCTUnwrap(screenshot.image.cgImage)
        return try SwitcherImageInspection(image: image)
    }

    private func attachSwitcher(_ springboard: XCUIApplication, checkpoint: String) {
        let hierarchy = XCTAttachment(string: springboard.debugDescription)
        hierarchy.name = checkpoint + " · hierarchy"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        attach(XCUIScreen.main.screenshot(), name: checkpoint + " · screen")
    }

    private func restore(_ app: XCUIApplication) {
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("shell.privacy.cover").waitForNonExistence(timeout: shellTimeout))
    }

    private func attach(_ screenshot: XCUIScreenshot, name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
