import CoreGraphics
import UIKit
import Vision
import XCTest

/// Drives SpringBoard to inspect the real app-switcher snapshot of the installed application.
@MainActor
final class ShellPrivacyCoverTests: XCTestCase {
    func testRootPrivacyCoverInTheAppSwitcher() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        let visible = try captureCard(in: app, checkpoint: "Overview with amounts shown")
        XCTAssertTrue(
            visible.phrases.contains("Overview"),
            "The positive control must read the app image, not its external label.")
        restore(app)
        let amounts = shellContextItem(.overview, in: app)
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Show amounts"))

        for cycle in 1...2 {
            try captureCard(in: app, checkpoint: "Overview with amounts hidden · cycle \(cycle)").assertCover()
            restore(app)
            XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Show amounts"))
            XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
        }
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Hide amounts"))
        let uncovered = try captureCard(in: app, checkpoint: "Overview after amounts are shown again")
        XCTAssertTrue(uncovered.phrases.contains("Overview"))
        restore(app)
        XCTAssertTrue(amounts.isHittable)
    }

    func testSettingsPrivacyCoverInTheAppSwitcher() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let visible = try captureCard(in: app, checkpoint: "Settings with amounts shown")
        XCTAssertTrue(
            visible.phrases.contains("Hide amounts"), "The positive control must read the actual Settings form.")
        restore(app)
        let toggle = app.switches.matching(identifier: "shell.settings.amounts").firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(toggle.value as? String, "0")
        setShellSwitch(toggle, to: "1")

        for cycle in 1...2 {
            try captureCard(in: app, checkpoint: "Settings with amounts hidden · cycle \(cycle)").assertCover()
            restore(app)
            XCTAssertTrue(app.shellElement("shell.sheet.close").waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(waitForShell(toggle, property: "value", equals: "1"))
        }
        setShellSwitch(toggle, to: "0")
        let uncovered = try captureCard(in: app, checkpoint: "Settings after amounts are shown again")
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
        let visibleChooser = try captureCard(in: app, checkpoint: "Add chooser with amounts shown", titleRegion: region)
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
        let visibleForm = try captureCard(in: app, checkpoint: "Unsaved Manual form with amounts shown")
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
        XCTAssertTrue(revealDraft(drafts.firstMatch, in: app))
        XCTAssertEqual(drafts.count, 1, "Only this test's real unsaved draft may exist.")
        let draftID = drafts.firstMatch.identifier
        let draft = app.buttons[draftID]
        XCTAssertFalse(draft.label.contains("Synthetic private note"))
        XCTAssertFalse(draft.label.contains("Expense"))
        for cycle in 1...2 {
            try captureCard(in: app, checkpoint: "Hidden Add chooser · cycle \(cycle)").assertCover()
            restore(app)
            XCTAssertTrue(chooser.waitForExistence(timeout: shellTimeout))
            // The chooser is scrolled to the draft; Manual is at its top.
            let manual = app.buttons["native.entry.manual"]
            for _ in 0..<12 where !manual.exists || !manual.isHittable { slowDrag(in: app, from: 0.4, to: 0.6) }
            XCTAssertTrue(manual.isHittable)
            XCTAssertTrue(revealDraft(draft, in: app))
            XCTAssertTrue(draft.isHittable)
            XCTAssertFalse(draft.label.contains("Synthetic private note"))
            XCTAssertFalse(draft.label.contains("Expense"))
        }
        draft.tap()
        await assertHiddenAddForm(in: app)
        attach(app.screenshot(), name: "Actual hidden unsaved Manual form before app switcher")
        for cycle in 1...2 {
            try captureCard(in: app, checkpoint: "Hidden unsaved Add form · cycle \(cycle)").assertCover()
            restore(app)
            await assertHiddenAddForm(in: app)
        }
        pauseAddForm(in: app)
        XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Show amounts"))
        amounts.tap()
        XCTAssertTrue(waitForShell(amounts, property: "label", equals: "Hide amounts"))
        openShellSheet(from: "shell.toolbar.add", in: app)
        XCTAssertTrue(revealDraft(draft, in: app))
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

    func testLockCoverReplacesTheUnsavedEntryInTheAppSwitcherAndUnlockRestoresIt() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english + ["-native-test-auth", "authenticated"])
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let privacy = app.buttons["native.settings.privacy"]
        // The settings list creates a row only when it scrolls into view.
        for _ in 0..<8 where !(privacy.exists && privacy.isHittable) { app.swipeUp() }
        XCTAssertTrue(privacy.waitForExistence(timeout: shellTimeout))
        privacy.tap()
        let lock = app.shellElement("native.settings.lock")
        XCTAssertTrue(lock.waitForExistence(timeout: shellTimeout))
        setShellSwitch(lock, to: "1")
        XCTAssertTrue(waitForShell(lock, property: "value", equals: "1"))
        closeShellSheet(in: app)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        manual.tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        amount.typeText("12.50")

        try captureCard(in: app, checkpoint: "Locked unsaved entry in the app switcher").assertCover()
        restore(app)
        let unlock = app.shellElement("native.lock.unlock")
        XCTAssertTrue(unlock.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(amount.exists)
        attach(XCUIScreen.main.screenshot(), name: "Lock gate after the app switcher")
        unlock.tap()
        XCTAssertTrue(unlock.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "12.50")
    }

    func testAddPrivacyCoverRetainsIncompleteDraftInTheAppSwitcher() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.add", in: app)
        let visible = try captureCard(in: app, checkpoint: "Add chooser with amounts shown")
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
            try captureCard(in: app, checkpoint: "Add unfinished entry with amounts hidden · cycle \(cycle)")
                .assertCover()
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
        XCTAssertTrue(revealDraft(drafts.firstMatch, in: app))
        XCTAssertEqual(drafts.count, 1)
        drafts.firstMatch.tap()
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "12.", "Showing amounts must reveal the exact retained draft input.")
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
        attach(XCUIScreen.main.screenshot(), name: "Add resumed draft after explicitly showing amounts")
    }

}

@MainActor
extension ShellPrivacyCoverTests {
    /// Drafts follow every method row, so on a half-height chooser they start below the fold and are not realized.
    private func revealDraft(_ draft: XCUIElement, in app: XCUIApplication) -> Bool {
        let chooser = app.shellElement("native.entry.chooser")
        // Slow drags stop where they end; a swipe keeps moving and can carry the draft past the window.
        for _ in 0..<12 where !draft.exists || !draft.isHittable {
            XCTAssertTrue(chooser.exists)
            slowDrag(in: app, from: 0.65, to: 0.45)
        }
        return draft.waitForExistence(timeout: shellTimeout)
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
        // The form has grown, so the note starts below the Save footer, where a tap gives it no focus.
        let save = app.buttons["native.entry.save"]
        for _ in 0..<8 where !note.isHittable || note.frame.maxY > save.frame.minY {
            slowDrag(in: app, from: 0.6, to: 0.45)
        }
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
        // The lazy form builds only the rows near the visible part: reveal the note, then the top rows.
        let note = app.textFields["native.entry.note"]
        for _ in 0..<8 where !note.exists { slowDrag(in: app, from: 0.6, to: 0.45) }
        XCTAssertEqual(note.value as? String, "Synthetic private note")
        let kind = app.shellElement("native.entry.kind")
        for _ in 0..<8 where !kind.exists { slowDrag(in: app, from: 0.4, to: 0.55) }
        XCTAssertEqual(app.textFields["native.entry.amount"].value as? String, "12.50")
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
        // The note was scrolled into view, so the lazy form can drop the top row; slow drags bring it back.
        for _ in 0..<8 where !kind.exists { slowDrag(in: app, from: 0.4, to: 0.55) }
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

    private func openAppSwitcher(in app: XCUIApplication, checkpoint: String) throws {
        let foreground = app.state
        let foregroundApp = try XCTUnwrap(
            foreground == .runningForeground ? app : nil, "The actual AUT must be foreground before opening its card.")
        let window = foregroundApp.windows.firstMatch
        let frame = try window.snapshot().frame
        let valid =
            !frame.isNull && !frame.isEmpty
            && [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy { $0.isFinite }
        let actualWindow = try XCTUnwrap(
            valid ? window : nil, "The actual foreground window must have complete bounds.")
        let start = actualWindow.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.99))
        let end = actualWindow.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let startPoint = start.screenPoint
        let endPoint = end.screenPoint
        _ = try XCTUnwrap(
            [startPoint.x, startPoint.y, endPoint.x, endPoint.y].allSatisfy { $0.isFinite }
                && frame.contains(startPoint) && frame.contains(endPoint) ? true : nil,
            "The original normalized opening gesture must resolve inside the actual foreground window.")
        let opening = XCTAttachment(
            string: "foreground state: \(foreground.rawValue); window: \(frame); "
                + "start: \(startPoint); end: \(endPoint); owner: foreground AUT window"
                + "; Runner-global Reduce Motion: \(UIAccessibility.isReduceMotionEnabled)"
                + "; Runner-global Prefer Cross-Fade Transitions: \(UIAccessibility.prefersCrossFadeTransitions)")
        opening.name = checkpoint + " · opening geometry"
        opening.lifetime = .keepAlways
        add(opening)
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: 250, thenHoldForDuration: 0.5)
    }

    /// The system card AX frame excludes SpringBoard's app-name label above the snapshot. Its identifier includes
    /// the app bundle and a scene identifier, so neither another card nor the external title can satisfy the query.
    /// The cover also applies to an inactive scene. The app switcher does not require XCTest to report the app as
    /// background, so capture waits for the actual system container and visible card instead of an app-state enum.
    private func captureCard(
        in app: XCUIApplication, checkpoint: String, titleRegion: CGRect? = nil
    ) throws -> SwitcherImageInspection {
        try openAppSwitcher(in: app, checkpoint: checkpoint)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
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
        for movement in 0..<3 {
            let viewport = content.frame
            let target = card.frame
            if viewport.contains(target) { break }
            let window = springboard.windows.containing(.other, identifier: "AppSwitcherContentView").firstMatch
            let windowFrame = window.frame
            guard
                [viewport, target, windowFrame].allSatisfy({ frame in
                    !frame.isNull && !frame.isEmpty
                        && [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy { $0.isFinite }
                })
            else {
                XCTFail("The native paging frames must be finite and nonempty.")
                break
            }
            let visible = target.intersection(viewport).intersection(windowFrame)
            let startPoint = CGPoint(x: visible.midX, y: visible.midY)
            let startTarget = CGRect(x: startPoint.x - 22, y: startPoint.y - 22, width: 44, height: 44)
            let distance = viewport.midX - target.midX
            let endPoint = CGPoint(x: startPoint.x + distance, y: startPoint.y)
            guard visible.contains(startTarget), viewport.contains(startTarget), windowFrame.contains(startTarget),
                viewport.contains(endPoint), windowFrame.contains(endPoint)
            else {
                XCTFail("The actual card must provide a complete 44pt paging start and an on-screen endpoint.")
                break
            }
            let geometry = XCTAttachment(
                string: "target: \(target); viewport: \(viewport); window: \(windowFrame); "
                    + "visible: \(visible); start target: \(startTarget); "
                    + "start: \(startPoint); end: \(endPoint); signed distance: \(distance)")
            geometry.name = checkpoint + " · paging geometry \(movement + 1)"
            geometry.lifetime = .keepAlways
            add(geometry)
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: startPoint.x - windowFrame.minX, dy: startPoint.y - windowFrame.minY))
            let end = start.withOffset(CGVector(dx: distance, dy: 0))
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
        return try inspectCard(
            screenshot, cardFrame: cardFrame, screen: springboard.frame,
            checkpoint: checkpoint, titleRegion: titleRegion)
    }

    private func inspectCard(
        _ screenshot: XCUIScreenshot, cardFrame: CGRect, screen: CGRect,
        checkpoint: String, titleRegion: CGRect?
    ) throws -> SwitcherImageInspection {
        let rendered = screenshot.image
        let image = try XCTUnwrap(rendered.cgImage)
        let context = SwitcherCardContext(
            screen: screen, card: cardFrame, imageScale: rendered.scale,
            isPad: UIDevice.current.userInterfaceIdiom == .pad, orientationUp: rendered.imageOrientation == .up)
        let actual = XCTAttachment(
            string: "UIImage orientation: \(rendered.imageOrientation.rawValue); size: \(rendered.size); "
                + "scale: \(rendered.scale); raster: \(image.width)×\(image.height); card: \(cardFrame); "
                + "screen: \(context.screen); isPad: \(context.isPad); "
                + "reviewed decoration: \(context.matchesReviewedM5(image: image))")
        actual.name = checkpoint + " · actual card image metadata"
        actual.lifetime = .keepAlways; add(actual)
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
            inspection = try SwitcherImageInspection(
                image: image, orientation: try recognitionOrientation(rendered.imageOrientation), context: context)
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

    private func slowDrag(in app: XCUIApplication, from start: CGFloat, to end: CGFloat) {
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start)).press(
            forDuration: 0.1, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: end)),
            withVelocity: .slow, thenHoldForDuration: 0.1)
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
