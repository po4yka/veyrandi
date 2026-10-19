import CoreGraphics
import UIKit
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

    func testAddPrivacyCoverRetainsIncompleteDraftInTheAppSwitcher() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let visible = try captureCard(checkpoint: "Add chooser with amounts shown")
        // Vision can include the adjacent keyboard glyph in the same observation as Manual.
        XCTAssertTrue(
            visible.phrases.contains { $0.split(whereSeparator: \.isWhitespace).contains("Manual") },
            "The positive control must read the actual Add chooser.")
        restore(app)
        closeShellSheet(in: app)
        let amounts = shellContextItem(.overview, in: app)
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Show amounts"))
        openShellSheet(from: "shell.toolbar.add", in: app)
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        manual.tap()
        let form = app.shellElement("native.entry.form")
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        amount.typeText("12.")

        for cycle in 1...2 {
            try captureCard(checkpoint: "Add unfinished entry with amounts hidden · cycle \(cycle)").assertCover()
            restore(app)
            XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
            XCTAssertFalse(app.shellElement("native.entry.saved").exists)
            XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
        }
        app.buttons["native.entry.cancel"].tap()
        let pause = app.buttons["Save draft and close"]
        XCTAssertTrue(pause.waitForExistence(timeout: shellTimeout))
        pause.tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Show amounts"))
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Hide amounts"))
        openShellSheet(from: "shell.toolbar.add", in: app)
        let drafts = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
        XCTAssertTrue(drafts.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(drafts.count, 1)
        drafts.firstMatch.tap()
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "12.", "Showing amounts must reveal the exact retained draft input.")
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
        attach(XCUIScreen.main.screenshot(), name: "Add resumed draft after explicitly showing amounts")
    }

    /// The system card AX frame excludes SpringBoard's external app-name label. On the reviewed iPad layout,
    /// its system icon overlaps the snapshot's bottom center. The card identifier includes
    /// the app bundle and a scene identifier, so neither another card nor the external title can satisfy the query.
    /// The cover also applies to an inactive scene. The app switcher does not require XCTest to report the app as
    /// background, so capture waits for the actual system container and visible card instead of an app-state enum.
    private func captureCard(checkpoint: String) throws -> SwitcherImageInspection {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let start = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1))
            .withOffset(CGVector(dx: 0, dy: -1))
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
        let entryCard = card
        let thumbnail = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated {
                    guard entryCard.exists else { return false }
                    let frame = entryCard.frame
                    let viewport = content.frame
                    let screen = springboard.frame
                    return frame.width > 0 && frame.height > 0
                        && frame.width < viewport.width && frame.height < viewport.height
                        && frame.width < screen.width && frame.height < screen.height
                }
            }, object: nil)
        let entered = XCTWaiter.wait(for: [thumbnail], timeout: shellTimeout)
        if entered != .completed {
            attachSwitcher(springboard, checkpoint: checkpoint + " · switcher entry failed")
            let frames = XCTAttachment(
                string: "Switcher readiness: \(entered); card: \(card.frame); "
                    + "content: \(content.frame); screen: \(springboard.frame)")
            frames.name = checkpoint + " · switcher entry geometry"
            frames.lifetime = .keepAlways
            add(frames)
        }
        XCTAssertEqual(entered, .completed, "The native app card must shrink before the snapshot is inspected.")
        guard entered == .completed else {
            throw NSError(
                domain: "VeyrandiE2ETests.SwitcherEntry", code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Native app-switcher thumbnail was not reached: \(entered)"])
        }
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
        let cardFrame = card.frame
        let screenshot = card.screenshot()
        attach(screenshot, name: checkpoint + " · app card")
        let rendered = screenshot.image
        let image = try XCTUnwrap(rendered.cgImage)
        let context = SwitcherCardContext(
            screen: springboard.frame, card: cardFrame, imageScale: rendered.scale,
            isPad: UIDevice.current.userInterfaceIdiom == .pad, orientationUp: rendered.imageOrientation == .up)
        let inspection = try SwitcherImageInspection(image: image, context: context)
        let actual = XCTAttachment(
            string: "Actual OCR phrases: \(String(reflecting: inspection.phrases))\n"
                + "UIImage orientation raw value: \(rendered.imageOrientation.rawValue); "
                + "size: \(rendered.size); scale: \(rendered.scale)\n"
                + "Raw CGImage: \(image.width) × \(image.height); captured card frame: \(cardFrame)\n"
                + "System viewport: \(context.screen); isPad: \(context.isPad); "
                + "reviewed decoration profile: \(context.matchesReviewedM5(image: image))")
        actual.name = checkpoint + " · actual card OCR and image metadata"
        actual.lifetime = .keepAlways
        add(actual)
        return inspection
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
