import CoreGraphics
import UIKit
import Vision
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

    func testAddPrivacyCoverPreservesTheChooserAndUnsavedManualForm() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let chooser = app.shellElement("native.entry.chooser")
        XCTAssertTrue(chooser.waitForExistence(timeout: shellTimeout))
        let foreground = app.screenshot()
        attach(foreground, name: "Actual visible Add chooser before app switcher")
        let chooserHierarchy = XCTAttachment(string: app.debugDescription)
        chooserHierarchy.name = "Actual visible Add chooser hierarchy"
        chooserHierarchy.lifetime = .keepAlways
        add(chooserHierarchy)
        let title = app.buttons["native.entry.manual"].staticTexts["Manual"]
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout))
        let viewport = try manualTitleViewport(title, in: app)
        let window = app.windows.firstMatch.frame
        XCTAssertTrue(window.contains(viewport), "The complete title must fit in the actual foreground window.")
        XCTAssertEqual(foreground.image.size.width, window.width, accuracy: 1)
        XCTAssertEqual(foreground.image.size.height, window.height, accuracy: 1)
        let scale = foreground.image.scale
        XCTAssertTrue(scale.isFinite && scale > 0)
        let transform = CGAffineTransform(scaleX: scale, y: scale)
        let region = try XCTUnwrap(
            ShellTextReading.visibleRegion(
                framePixels: window.applying(transform), viewportPixels: viewport.applying(transform)))
        let visibleChooser = try captureCard(checkpoint: "Add chooser with amounts shown", titleRegion: region)
        XCTAssertTrue(
            visibleChooser.phrases.contains("Manual"),
            "The positive control must read the actual Add chooser in the app image.")
        restore(app)
        XCTAssertTrue(chooser.exists)
        XCTAssertTrue(app.buttons["native.entry.manual"].isHittable)
        app.buttons["native.entry.manual"].tap()
        await fillUnsavedAddForm(in: app)
        assertShownAddForm(in: app)
        attach(app.screenshot(), name: "Actual unsaved Manual form before app switcher")
        let visibleForm = try captureCard(checkpoint: "Unsaved Manual form with amounts shown")
        XCTAssertTrue(
            visibleForm.phrases.contains("New record"),
            "The positive control must read the actual unsaved entry form.")
        restore(app)
        assertShownAddForm(in: app)
        pauseAddForm(in: app)

        let amounts = shellContextItem(.overview, in: app)
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Hide amounts"))
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Show amounts"))
        openShellSheet(from: "shell.toolbar.add", in: app)
        XCTAssertTrue(chooser.waitForExistence(timeout: shellTimeout))
        let drafts = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
        XCTAssertTrue(drafts.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(drafts.count, 1, "Only this test's real unsaved draft may exist.")
        let draftID = drafts.firstMatch.identifier
        let draft = app.buttons[draftID]
        XCTAssertFalse(draft.label.contains("Synthetic private note"))
        XCTAssertFalse(draft.label.contains("Expense"))
        for cycle in 1...2 {
            try captureCard(checkpoint: "Hidden Add chooser · cycle \(cycle)").assertCover()
            restore(app)
            XCTAssertTrue(chooser.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(app.buttons["native.entry.manual"].isHittable)
            XCTAssertTrue(draft.isHittable)
            XCTAssertFalse(draft.label.contains("Synthetic private note"))
            XCTAssertFalse(draft.label.contains("Expense"))
        }
        draft.tap()
        await assertHiddenAddForm(in: app)
        attach(app.screenshot(), name: "Actual hidden unsaved Manual form before app switcher")
        for cycle in 1...2 {
            try captureCard(checkpoint: "Hidden unsaved Add form · cycle \(cycle)").assertCover()
            restore(app)
            await assertHiddenAddForm(in: app)
        }
        pauseAddForm(in: app)
        XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Show amounts"))
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Hide amounts"))
        openShellSheet(from: "shell.toolbar.add", in: app)
        XCTAssertTrue(draft.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(drafts.count, 1)
        draft.tap()
        assertShownAddForm(in: app)
        attach(app.screenshot(), name: "Exact unsaved Manual values after hidden app-switcher resumes")
        app.buttons["native.entry.cancel"].tap()
        let discard = app.buttons["Discard draft"]
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        discard.tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Hide amounts"))
    }

    private func fillUnsavedAddForm(in app: XCUIApplication) async {
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        let source = app.buttons["Shell fixture account · EUR"]
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        source.tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        amount.typeText("12.50")
        finishAddInput(in: app)
        let note = app.textFields["native.entry.note"]
        XCTAssertTrue(note.waitForExistence(timeout: shellTimeout))
        note.tap()
        note.typeText("Synthetic private note")
        finishAddInput(in: app)
        let ready = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(ready, "The real unsaved draft must be valid, without invoking Save.")
    }

    private func finishAddInput(in app: XCUIApplication) {
        let done = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
    }

    private func assertShownAddForm(in app: XCUIApplication) {
        XCTAssertTrue(app.shellElement("native.entry.form").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["New record"].exists)
        XCTAssertEqual(app.textFields["native.entry.amount"].value as? String, "12.50")
        XCTAssertEqual(app.textFields["native.entry.note"].value as? String, "Synthetic private note")
        let kind = app.shellElement("native.entry.kind")
        let spokenKind = kind.label + " " + (kind.value as? String ?? "")
        XCTAssertTrue(spokenKind.contains("Expense"), "Resume must preserve the accepted draft direction.")
        XCTAssertTrue(app.shellElement("native.entry.account").label.contains("Shell fixture account"))
        XCTAssertTrue(app.buttons["native.entry.cancel"].isHittable)
        XCTAssertTrue(app.buttons["native.entry.save"].isEnabled)
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
    }

    private func assertHiddenAddForm(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.entry.form").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["New record"].exists)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.exists)
        XCTAssertFalse((amount.value as? String ?? "").contains("12.50"))
        XCTAssertFalse(app.textFields["native.entry.note"].exists)
        let kind = app.shellElement("native.entry.kind")
        let spokenKind = kind.label + " " + (kind.value as? String ?? "")
        XCTAssertTrue(spokenKind.contains("Record type"))
        XCTAssertFalse(spokenKind.contains("Expense"))
        XCTAssertFalse(app.staticTexts["Synthetic private note"].exists)
        XCTAssertTrue(app.buttons["native.entry.cancel"].isHittable)
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        let ready = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(ready, "Masking and resume must preserve the valid unsaved draft.")
    }

    private func pauseAddForm(in app: XCUIApplication) {
        app.buttons["native.entry.cancel"].tap()
        let pause = app.buttons["Save draft and close"]
        XCTAssertTrue(pause.waitForExistence(timeout: shellTimeout))
        pause.tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["shell.sheet.close"].waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
    }

    /// The system card AX frame excludes SpringBoard's app-name label above the snapshot. Its identifier includes
    /// the app bundle and a scene identifier, so neither another card nor the external title can satisfy the query.
    /// The cover also applies to an inactive scene. The app switcher does not require XCTest to report the app as
    /// background, so capture waits for the actual system container and visible card instead of an app-state enum.
    private func captureCard(checkpoint: String, titleRegion: CGRect? = nil) throws -> SwitcherImageInspection {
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
        let inspection: SwitcherImageInspection
        if let titleRegion {
            let orientation = try recognitionOrientation(screenshot.image.imageOrientation)
            let raster = CGSize(width: image.width, height: image.height)
            let crop = try XCTUnwrap(
                ShellTextReading.recognitionCrop(region: titleRegion, rasterSize: raster, orientation: orientation))
            let pixels = try XCTUnwrap(image.cropping(to: crop))
            let geometry = XCTAttachment(
                string: "actual card raster: \(raster); orientation: \(orientation.rawValue); "
                    + "measured title region: \(titleRegion); inward crop: \(crop)")
            geometry.name = checkpoint + " · measured title crop"
            geometry.lifetime = .keepAlways
            add(geometry)
            let cropped = XCTAttachment(
                image: UIImage(
                    cgImage: pixels, scale: screenshot.image.scale, orientation: screenshot.image.imageOrientation))
            cropped.name = checkpoint + " · original title pixels"
            cropped.lifetime = .keepAlways
            add(cropped)
            inspection = try SwitcherImageInspection(image: pixels, orientation: orientation)
        } else {
            inspection = try SwitcherImageInspection(image: image)
        }
        let observations = inspection.text.map { observation in
            let candidates = observation.topCandidates(3).map {
                "\(String(reflecting: $0.string)) · confidence \($0.confidence)"
            }.joined(separator: " | ")
            return "\(observation.boundingBox): \(candidates)"
        }.joined(separator: "\n")
        let recognition = XCTAttachment(string: observations)
        recognition.name = checkpoint + " · raw OCR observations"
        recognition.lifetime = .keepAlways
        add(recognition)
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
