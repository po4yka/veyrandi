import XCTest

/// Exercises the installed Budget form's input-completion control without saving a Budget.
@MainActor
final class NativeBudgetInputTests: XCTestCase {
    func testDoneDismissesLimitKeyboardAndRetainsInput() async throws {
        try await assertLimitInputCompletion(ShellLaunch.english)
    }

    func testDoneDismissesLimitKeyboardAndRetainsInputAtLargestTextSize() async throws {
        try await assertLimitInputCompletion(ShellLaunch.english + ShellLaunch.largestText)
    }

    func testDoneDismissesLimitKeyboardAcrossRotation() async throws {
        try await assertRotatingLimitInput(ShellLaunch.english)
    }

    func testDoneDismissesLimitKeyboardAcrossRotationAtLargestTextSize() async throws {
        try await assertRotatingLimitInput(ShellLaunch.english + ShellLaunch.largestText)
    }

    func testEnglishDecimalInputRetainsInvalidTextAndSaveEligibility() async throws {
        try await assertLocalizedLimit(
            ShellLaunch.english, decimal: "150.25", incomplete: "12.", doneTitle: "Done")
    }

    func testRussianDecimalInputRetainsInvalidTextAndSaveEligibility() async throws {
        try await assertLocalizedLimit(
            ShellLaunch.russian, decimal: "150,25", incomplete: "12,", doneTitle: "Готово")
    }

    func testEnglishRolloverCapRetainsInvalidTextAndSaveEligibility() async throws {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let appearance = try ShellSystemAppearance()
        defer { appearance.restore() }
        try appearance.set(.light)
        let app = await launchAcceptedShell(ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.budget.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        create.tap()
        let form = app.shellElement("native.budget.form")
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Cap input fixture")
        await completeLocalizedInput(in: app, expectedTitle: "Done")
        XCTAssertEqual(name.value as? String, "Cap input fixture")
        let currency = app.shellElement("native.budget.currency")
        currency.tap()
        let euro = app.shellElement("native.budget.currency.EUR")
        XCTAssertTrue(euro.waitForExistence(timeout: shellTimeout))
        euro.tap()
        XCTAssertTrue((currency.label + (currency.value as? String ?? "")).contains("EUR"))
        let limit = app.textFields["native.budget.limit"]
        revealLimit(limit, form: form, app: app)
        limit.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        limit.typeText("150.25")
        await completeLocalizedInput(in: app, expectedTitle: "Done")
        XCTAssertEqual(limit.value as? String, "150.25")
        let save = app.buttons["native.budget.save"]
        let validLimit = await waitForNativeAction(save, in: app)
        XCTAssertTrue(validLimit, "Complete Name, EUR and valid Limit must establish actual Save eligibility.")
        let rollover = app.shellElement("native.budget.rollover")
        revealBudgetOption(rollover, form: form, save: save, app: app)
        rollover.tap()
        let positive = app.buttons["Positive rollover"]
        XCTAssertTrue(positive.waitForExistence(timeout: shellTimeout))
        positive.tap()
        XCTAssertTrue((rollover.label + (rollover.value as? String ?? "")).contains("Positive rollover"))
        let cap = app.textFields["native.budget.cap"]
        var previous = ""
        for (raw, valid) in [
            ("20.50", true), ("20.50", true), ("12.", false), ("20.50", true), ("1e3", false), ("20.50", true),
        ] {
            revealBudgetOption(cap, form: form, save: save, app: app)
            cap.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
            replaceNativeBudgetInput(
                cap, with: raw, previous: previous, in: app)
            XCTAssertEqual(cap.value as? String, raw)
            await completeLocalizedInput(in: app, expectedTitle: "Done")
            XCTAssertEqual(cap.value as? String, raw)
            let eligibility = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "enabled == %@", NSNumber(value: valid)), object: save)
            let settled = await XCTWaiter.fulfillment(of: [eligibility], timeout: shellTimeout)
            XCTAssertEqual(settled, .completed, "Only cap validity may change this complete form's Save eligibility.")
            XCTAssertEqual(save.isEnabled, valid)
            XCTAssertTrue(form.exists)
            XCTAssertFalse(app.shellElement("native.budget.saved").exists)
            previous = raw
        }
    }

    private func assertRotatingLimitInput(_ arguments: [String]) async throws {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let appearance = try ShellSystemAppearance()
        defer { appearance.restore() }
        try appearance.set(.light)
        let app = await launchAcceptedShell(arguments)
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.budget.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        create.tap()
        let form = app.shellElement("native.budget.form")
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        let limit = app.textFields["native.budget.limit"]
        let matches = app.buttons.matching(identifier: "native.budget.inputDone")
        for landscape in [true, false] {
            revealLimit(limit, form: form, app: app)
            limit.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
            if landscape { limit.typeText("150") }
            XCTAssertEqual(limit.value as? String, "150")
            XCTAssertTrue(matches.firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(matches.count, 1)
            retainInputState(
                app, done: matches.firstMatch,
                name: "Budget active input before \(landscape ? "landscape" : "portrait") rotation")
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
            XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape))
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(limit.value as? String, "150", "Rotation must retain the active raw input.")
            XCTAssertTrue(matches.firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(matches.count, 1, "Rotation must retain one focused-input Done action.")
            try assertActiveLimitVisible(limit, form: form, done: matches.firstMatch, app: app)
            await completeLocalizedInput(in: app, expectedTitle: "Done")
            XCTAssertEqual(limit.value as? String, "150")
            XCTAssertTrue(form.exists)
            XCTAssertFalse(app.shellElement("native.budget.saved").exists)
            XCTAssertFalse(app.buttons["native.budget.save"].isEnabled)
        }
    }

    private func assertLimitInputCompletion(_ arguments: [String]) async throws {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let appearance = try ShellSystemAppearance()
        defer { appearance.restore() }
        try appearance.set(.light)
        let app = await launchAcceptedShell(arguments)
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.budget.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        create.tap()
        let form = app.shellElement("native.budget.form")
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        let limit = app.textFields["native.budget.limit"]
        let matches = app.buttons.matching(identifier: "native.budget.inputDone")
        XCTAssertEqual(matches.count, 0, "Done belongs only to an active Budget input session.")
        for cycle in 1...2 {
            revealLimit(limit, form: form, app: app)
            limit.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
            if cycle == 1 { limit.typeText("150") }
            let done = matches.firstMatch
            let appeared = done.waitForExistence(timeout: shellTimeout)
            retainInputState(app, done: done, name: "Budget input cycle \(cycle) before Done readiness")
            XCTAssertTrue(appeared)
            XCTAssertEqual(matches.count, 1, "There must be one input-completion button, without an accessory copy.")
            let ready = await waitForNativeAction(done, in: app)
            retainInputState(app, done: done, name: "Budget input cycle \(cycle) before native Done")
            XCTAssertTrue(ready)
            XCTAssertEqual(done.label, "Done")
            XCTAssertTrue(done.isEnabled)
            XCTAssertTrue(done.isHittable)
            let preTapFrame = done.frame
            XCTAssertTrue(
                app.windows.firstMatch.frame.contains(preTapFrame), "Keep the complete native target visible.")
            done.tap()
            let keyboardDismissed = app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout)
            retainInputState(app, done: done, name: "Budget input cycle \(cycle) after native Done")
            XCTAssertTrue(keyboardDismissed, "The native Done action must end the actual keyboard session.")
            XCTAssertGreaterThanOrEqual(preTapFrame.width, 44)
            XCTAssertGreaterThanOrEqual(preTapFrame.height, 44)
            XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
            XCTAssertEqual(matches.count, 0)
            XCTAssertEqual(limit.value as? String, "150")
            XCTAssertTrue(form.exists, "Completing input must keep the unfinished Budget editor open.")
            XCTAssertFalse(app.shellElement("native.budget.saved").exists)
            XCTAssertFalse(app.buttons["native.budget.save"].isEnabled, "Done must not complete missing Budget fields.")
        }
    }

    private func revealLimit(_ limit: XCUIElement, form: XCUIElement, app: XCUIApplication) {
        for movement in 0...8 {
            guard let viewport = budgetInputViewport(form: form, app: app) else { break }
            let before = limit.exists ? limit.frame : nil
            if let before, limit.isHittable, viewport.contains(before) { break }
            guard movement < 8, viewport.height > 88 else { break }
            var displacement = -viewport.height * 0.5
            if let before {
                guard !before.isEmpty, !before.isNull, !before.isInfinite,
                    before.minX >= viewport.minX, before.maxX <= viewport.maxX,
                    before.height <= viewport.height
                else { break }
                guard !viewport.contains(before) else { break }
                displacement = viewport.midY - before.midY
            }
            let distance = min(abs(displacement), viewport.height - 88)
            guard distance > 0 else { break }
            let window = app.windows.firstMatch
            let startY = displacement > 0 ? viewport.minY + 44 : viewport.maxY - 44
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: viewport.midX - window.frame.minX, dy: startY - window.frame.minY))
            start.press(
                forDuration: 0.05,
                thenDragTo: start.withOffset(CGVector(dx: 0, dy: displacement > 0 ? distance : -distance)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
            let after = limit.exists ? limit.frame : nil
            let receipt = XCTAttachment(
                string: "movement: \(movement + 1); viewport: \(viewport); "
                    + "field before: \(String(describing: before)); centered displacement: \(displacement); "
                    + "requested travel: \(displacement > 0 ? distance : -distance); "
                    + "field after: \(String(describing: after)); "
                    + "viewport after: \(String(describing: budgetInputViewport(form: form, app: app)))")
            receipt.name = "Budget Limit native arrangement \(movement + 1)"
            receipt.lifetime = .keepAlways
            add(receipt)
        }
        XCTAssertTrue(limit.exists)
        XCTAssertTrue(limit.isHittable)
        XCTAssertTrue(app.windows.firstMatch.frame.contains(limit.frame))
        let viewport = budgetInputViewport(form: form, app: app)
        XCTAssertNotNil(viewport)
        XCTAssertTrue(viewport?.contains(limit.frame) == true, "Keep Limit clear of its navigation bar and Save.")
    }

    private func budgetInputViewport(form: XCUIElement, app: XCUIApplication) -> CGRect? {
        let bars = app.navigationBars.containing(.button, identifier: "native.planning.pause")
        let save = app.buttons["native.budget.save"]
        guard form.exists, bars.count == 1, save.exists else { return nil }
        let content = form.frame.intersection(app.windows.firstMatch.frame)
        guard !content.isEmpty, !content.isNull, !content.isInfinite else { return nil }
        let top = max(content.minY, bars.firstMatch.frame.maxY)
        let bottom = min(content.maxY, save.frame.minY)
        guard bottom > top else { return nil }
        return CGRect(x: content.minX, y: top, width: content.width, height: bottom - top)
    }

    private func retainInputState(_ app: XCUIApplication, done: XCUIElement, name: String) {
        let keyboard = app.keyboards.firstMatch
        let button =
            done.exists
            ? "Done: \(done.frame); enabled: \(done.isEnabled); hittable: \(done.isHittable)"
            : "Done absent"
        let keyboardFrame = keyboard.exists ? String(describing: keyboard.frame) : "absent"
        let facts = XCTAttachment(
            string: "window: \(app.windows.firstMatch.frame); keyboard: \(keyboardFrame); \(button)\n"
                + app.debugDescription)
        facts.name = name + " hierarchy and geometry"
        facts.lifetime = .keepAlways
        add(facts)
        let screen = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screen.name = name + " full screen"
        screen.lifetime = .keepAlways
        add(screen)
    }

    private func assertLocalizedLimit(
        _ arguments: [String], decimal: String, incomplete: String, doneTitle: String
    ) async throws {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let appearance = try ShellSystemAppearance()
        defer { appearance.restore() }
        try appearance.set(.light)
        let app = await launchAcceptedShell(arguments)
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.budget.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        create.tap()
        let form = app.shellElement("native.budget.form")
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Input fixture")
        await completeLocalizedInput(in: app, expectedTitle: doneTitle)
        XCTAssertEqual(name.value as? String, "Input fixture")
        let currency = app.shellElement("native.budget.currency")
        currency.tap()
        let euro = app.shellElement("native.budget.currency.EUR")
        XCTAssertTrue(euro.waitForExistence(timeout: shellTimeout))
        euro.tap()
        XCTAssertTrue((currency.label + (currency.value as? String ?? "")).contains("EUR"))
        let limit = app.textFields["native.budget.limit"]
        let save = app.buttons["native.budget.save"]
        XCTAssertTrue(save.exists)
        XCTAssertFalse(save.isEnabled)
        var previous = ""
        for (raw, valid) in [(decimal, true), (incomplete, false), (decimal, true), ("1e3", false), (decimal, true)] {
            revealLimit(limit, form: form, app: app)
            limit.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
            replaceNativeBudgetInput(
                limit, with: raw, previous: previous, in: app)
            XCTAssertEqual(limit.value as? String, raw, "Native input must retain the exact text, without filtering.")
            await completeLocalizedInput(in: app, expectedTitle: doneTitle)
            XCTAssertEqual(limit.value as? String, raw)
            XCTAssertEqual(name.value as? String, "Input fixture")
            XCTAssertTrue((currency.label + (currency.value as? String ?? "")).contains("EUR"))
            let eligibility = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "enabled == %@", NSNumber(value: valid)), object: save)
            let settled = await XCTWaiter.fulfillment(of: [eligibility], timeout: shellTimeout)
            XCTAssertEqual(settled, .completed, "Save must reflect valid or invalid amount input with complete fields.")
            XCTAssertEqual(save.isEnabled, valid)
            XCTAssertTrue(form.exists)
            XCTAssertFalse(app.shellElement("native.budget.saved").exists)
            previous = raw
        }
    }

    private func completeLocalizedInput(in app: XCUIApplication, expectedTitle: String) async {
        let matches = app.buttons.matching(identifier: "native.budget.inputDone")
        let done = matches.firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(matches.count, 1)
        let ready = await waitForNativeAction(done, in: app)
        retainInputState(app, done: done, name: "Localized Budget input before native Done")
        XCTAssertTrue(ready)
        XCTAssertEqual(done.label, expectedTitle)
        XCTAssertTrue(done.isEnabled)
        XCTAssertTrue(done.isHittable)
        let frame = done.frame
        XCTAssertTrue(app.windows.firstMatch.frame.contains(frame))
        done.tap()
        let dismissed = app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout)
        retainInputState(app, done: done, name: "Localized Budget input after native Done")
        XCTAssertTrue(dismissed)
        XCTAssertGreaterThanOrEqual(frame.width, 44)
        XCTAssertGreaterThanOrEqual(frame.height, 44)
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(matches.count, 0)
    }

    private func revealBudgetOption(
        _ target: XCUIElement, form: XCUIElement, save: XCUIElement, app: XCUIApplication
    ) {
        for _ in 0..<8 {
            let visible =
                target.exists && target.isHittable && form.frame.contains(target.frame)
                && app.windows.firstMatch.frame.contains(target.frame) && target.frame.maxY <= save.frame.minY
            if visible { break }
            form.swipeUp()
        }
        XCTAssertTrue(target.exists)
        XCTAssertTrue(target.isHittable)
        XCTAssertTrue(form.frame.contains(target.frame))
        XCTAssertTrue(app.windows.firstMatch.frame.contains(target.frame))
        XCTAssertLessThanOrEqual(target.frame.maxY, save.frame.minY)
    }

}

@MainActor
extension XCTestCase {
    func replaceNativeBudgetInput(
        _ target: XCUIElement, with raw: String, previous: String, in app: XCUIApplication
    ) {
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        if !previous.isEmpty {
            XCTAssertEqual(target.value as? String, previous)
            // A hardware shortcut such as Command-A follows the active layout and makes iOS minimize the software
            // keyboard for every later test. A tap past the text end and software deletes do neither.
            target.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
            target.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: previous.count))
        }
        target.typeText(raw)
        XCTAssertEqual(target.value as? String, raw, "Native replacement must preserve the exact requested text.")
    }
}

@MainActor
extension XCTestCase {
    func completeNativeBudgetInput(
        _ field: XCUIElement, raw: String, in app: XCUIApplication, numeric: Bool = false
    ) async {
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: shellTimeout))
        let key = numeric ? app.keyboards.keys["1"] : app.keyboards.keys.firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: shellTimeout))
        let matches = app.buttons.matching(identifier: "native.budget.inputDone")
        let done = matches.firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(matches.count, 1)
        let ready = await waitForNativeAction(done, in: app)
        XCTAssertTrue(ready)
        XCTAssertEqual(done.label, "Done")
        XCTAssertTrue(done.isEnabled)
        XCTAssertTrue(done.isHittable)
        let frame = done.frame
        XCTAssertTrue(app.windows.firstMatch.frame.contains(frame))
        XCTAssertTrue(app.shellElement("native.budget.form").frame.contains(frame))
        XCTAssertLessThanOrEqual(frame.maxY, keyboard.frame.minY)
        XCTAssertEqual(field.value as? String, raw)
        done.tap()
        let dismissed = keyboard.waitForNonExistence(timeout: shellTimeout)
        retainNativeBudgetEditingState("After required Budget input completion", in: app)
        XCTAssertTrue(dismissed)
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(matches.count, 0)
        XCTAssertGreaterThanOrEqual(frame.width, 44)
        XCTAssertGreaterThanOrEqual(frame.height, 44)
        XCTAssertEqual(field.value as? String, raw)
        XCTAssertTrue(app.shellElement("native.budget.form").exists)
        XCTAssertFalse(app.shellElement("native.budget.saved").exists)
    }

    func selectNativeBudgetEuro(after name: XCUIElement, raw: String, in app: XCUIApplication) async {
        await completeNativeBudgetInput(name, raw: raw, in: app)
        let currency = app.shellElement("native.budget.currency")
        let ready = await waitForNativeAction(currency, in: app)
        XCTAssertTrue(ready)
        currency.tap()
        let options = app.descendants(matching: .any).matching(identifier: "native.budget.currency.EUR")
        let euro = options.firstMatch
        XCTAssertTrue(euro.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(options.count, 1)
        XCTAssertTrue(euro.isEnabled)
        XCTAssertTrue(euro.isHittable)
        euro.tap()
        XCTAssertTrue((currency.label + (currency.value as? String ?? "")).contains("EUR"))
        XCTAssertEqual(name.value as? String, raw)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
    }

    func retainNativeBudgetEditingState(_ name: String, in app: XCUIApplication) {
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = name + " hierarchy"
        tree.lifetime = .keepAlways
        add(tree)
        let screen = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screen.name = name + " full screen"
        screen.lifetime = .keepAlways
        add(screen)
    }

    func replaceSoftwareBudgetInput(
        _ target: XCUIElement, with raw: String, previous: String, in app: XCUIApplication
    ) async {
        XCTAssertTrue(app.keyboards.keys["1"].waitForExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(target, in: app)
        XCTAssertTrue(ready)
        XCTAssertTrue(target.isEnabled)
        XCTAssertTrue(target.isHittable)
        let frame = target.frame
        XCTAssertTrue(app.windows.firstMatch.frame.contains(frame))
        XCTAssertTrue(app.shellElement("native.budget.form").frame.contains(frame))
        XCTAssertLessThanOrEqual(frame.maxY, app.keyboards.firstMatch.frame.minY)
        XCTAssertEqual(target.value as? String, previous)
        target.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(selectAll.isEnabled)
        XCTAssertTrue(selectAll.isHittable)
        selectAll.tap()
        XCTAssertTrue(selectAll.waitForNonExistence(timeout: shellTimeout))
        target.typeText(raw)
        XCTAssertEqual(target.value as? String, raw, "Native editing must replace the complete previous raw input.")
        retainNativeBudgetEditingState("Budget after software selection and exact replacement", in: app)
    }

}

extension NativeBudgetInputTests {
    private func assertActiveLimitVisible(
        _ limit: XCUIElement, form: XCUIElement, done: XCUIElement, app: XCUIApplication
    ) throws {
        let bars = app.navigationBars.containing(.button, identifier: "native.planning.pause")
        XCTAssertEqual(bars.count, 1)
        let nativeWindow = app.windows.firstMatch
        let capture = nativeWindow.screenshot()
        let scale = capture.image.scale
        XCTAssertTrue(scale.isFinite)
        XCTAssertGreaterThan(scale, 0)
        let window = nativeWindow.frame
        let windowPixels = ShellTextReading.pixelFrame(window, scale: scale)
        let content = form.frame.intersection(window)
        let navigation = bars.firstMatch.frame
        let save = app.buttons["native.budget.save"].frame
        let keyboard = app.keyboards.firstMatch.frame
        let predictions = app.otherElements.matching(NSPredicate(format: "label == %@", "Typing Predictions"))
        XCTAssertLessThanOrEqual(predictions.count, 1)
        let rawPredictionFrames = predictions.allElementsBoundByIndex.map(\.frame)
        for frame in rawPredictionFrames {
            XCTAssertTrue([frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite))
        }
        let predictionFrames = rawPredictionFrames.filter {
            !$0.isEmpty && ShellTextReading.pixelFrame($0, scale: scale).intersects(windowPixels)
        }
        .map { $0.intersection(window) }
        let keyboardBoundary = predictionFrames.reduce(keyboard.minY) { min($0, $1.minY) }
        let action = done.frame
        let field = limit.frame
        let labels = form.staticTexts.matching(NSPredicate(format: "label == %@", "Limit"))
        XCTAssertEqual(labels.count, 1)
        let label = labels.firstMatch.frame
        let top = max(content.minY, navigation.maxY)
        let navigationPixels = ShellTextReading.pixelFrame(navigation, scale: scale)
        let actionPixels = ShellTextReading.pixelFrame(action, scale: scale)
        let savePixels = ShellTextReading.pixelFrame(save, scale: scale)
        let doneBoundary = navigationPixels.contains(actionPixels) ? content.maxY : action.minY
        let saveBoundary = navigationPixels.contains(savePixels) ? content.maxY : save.minY
        let bottom = min(content.maxY, doneBoundary, saveBoundary, keyboardBoundary)
        let viewport = CGRect(x: content.minX, y: top, width: content.width, height: max(0, bottom - top))
        let fieldPixels = ShellTextReading.pixelFrame(field, scale: scale)
        let labelPixels = ShellTextReading.pixelFrame(label, scale: scale)
        let viewportPixels = ShellTextReading.pixelFrame(viewport, scale: scale)
        let geometry = XCTAttachment(
            string:
                "active Limit: \(field); label: \(label); editor viewport: \(viewport); "
                + "window: \(window); Form: \(content); "
                + "navigation: \(navigation); Done: \(action); Save: \(save); keyboard: \(keyboard); "
                + "Typing Predictions raw: \(rawPredictionFrames); visible: \(predictionFrames); "
                + "capture scale: \(scale); pixel field: \(fieldPixels); label: \(labelPixels); "
                + "viewport: \(viewportPixels)")
        geometry.name = "Budget active Limit after rotation viewport"
        geometry.lifetime = .keepAlways
        add(geometry)
        let capturedWindow = XCTAttachment(screenshot: capture)
        capturedWindow.name = "Budget active Limit measurement window"
        capturedWindow.lifetime = .keepAlways
        add(capturedWindow)
        retainInputState(app, done: done, name: "Budget active Limit after rotation")
        XCTAssertTrue(
            viewportPixels.contains(fieldPixels),
            "Keep the complete active Limit clear of navigation, actions and keyboard.")
        XCTAssertTrue(ShellTextReading.pixelFrame(content, scale: scale).contains(fieldPixels))
        XCTAssertTrue(
            viewportPixels.contains(labelPixels), "Keep the complete active Limit label visible with its value.")
        for excluded in [navigation, action, save, keyboard] + predictionFrames {
            let pixels = ShellTextReading.pixelFrame(excluded, scale: scale)
            XCTAssertFalse(fieldPixels.intersects(pixels), "Active input must not overlap native chrome or actions.")
            XCTAssertFalse(labelPixels.intersects(pixels), "The input label must not overlap native chrome or actions.")
        }
        for target in [action, save] {
            XCTAssertTrue(windowPixels.contains(ShellTextReading.pixelFrame(target, scale: scale)))
            XCTAssertGreaterThanOrEqual(target.width, 44)
            XCTAssertGreaterThanOrEqual(target.height, 44)
        }
        XCTAssertTrue(limit.isHittable)
        try assertRenderedShellText(
            done, iconFrame: nil, equals: "Done", language: "en-US", appearance: .light, viewport: window)
    }

}
