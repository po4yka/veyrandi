import CoreGraphics
import XCTest

@MainActor
final class NativeInvestmentOpeningTests: XCTestCase {
    func testFirstCreateKeepsExactSubCentFullCostWithoutChangingCash() async {
        let app = launchPreparedShell(.investmentCash, ShellLaunch.english)
        shellTabButton(.capital, in: app).tap()
        let create = revealRootMoreItem("native.investment.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return }
        create.tap()
        await enter("Sub-cent opening", field: "native.investment.name", in: app)
        guard chooseHoldingCurrency(in: app) else { return }
        await enter("10", field: "native.investment.quantity", in: app)
        let known = app.switches["native.investment.knownCost"]
        guard positionHoldingControl("native.investment.knownCost", in: app) else { return }
        setShellSwitch(known, to: "1")
        await enter("0.0001", field: "native.investment.cost", in: app)
        await setHalfShare(in: app)
        let save = app.buttons["native.investment.save"]
        XCTAssertTrue(save.exists); XCTAssertTrue(save.isEnabled)
        guard save.isEnabled else {
            let hierarchy = XCTAttachment(string: app.debugDescription)
            hierarchy.name = "Exact sub-cent full position cost cannot be saved"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            return
        }
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        guard finishHoldingCreation(in: app) else { return }
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentCost", includes: "0.0001", in: app)
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("€500.00"))
    }
    func testLargestInvestmentInputsKeepRawQuantityAndActionsAcrossRotation() async {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        await verifyOpeningCorrection(arguments: ShellLaunch.english + ShellLaunch.largestText, inspectInput: true)
    }

    private func verifyOpeningCorrection(arguments: [String], inspectInput: Bool = false) async {
        let store = UUID().uuidString, args = arguments + ["-native-test-store", store]
        let share = inspectInput ? "100" : "50"
        let app = launchPreparedShell(
            inspectInput ? NativeTestBook.investmentCash : .investmentCash.holding("Correctable holding"), store: store,
            arguments)
        if inspectInput { guard await createHolding(in: app, inspectInput: true) else { return } }
        openHolding(in: app)
        if !inspectInput {
            assertValue("native.investment.currentQuantity", includes: "10", in: app)
            assertValue("native.investment.currentOwnership", includes: "50%", in: app)
            assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        }
        let edit = app.buttons["native.investment.opening.edit"]
        reach(edit, in: app); edit.tap()
        let quantity = app.textFields["native.investment.opening.quantity"]
        XCTAssertTrue(quantity.waitForExistence(timeout: shellTimeout))
        guard positionHoldingControl("native.investment.opening.quantity", in: app) else { return }
        XCTAssertEqual(quantity.value as? String, "10")
        guard positionHoldingControl("native.investment.opening.ownership", in: app) else { return }
        XCTAssertEqual(app.textFields["native.investment.opening.ownership"].value as? String, share)
        guard positionHoldingControl("native.investment.opening.cost", in: app) else { return }
        XCTAssertEqual(app.textFields["native.investment.opening.cost"].value as? String, "100")
        await replace("12", field: "native.investment.opening.quantity", in: app, inspectInput: inspectInput)
        await replace("0.0001", field: "native.investment.opening.cost", in: app)
        attach(app, named: "Exact opening correction editor EN")
        let review = app.buttons["native.investment.opening.review"]
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady); guard reviewReady else { return }
        review.tap()
        assertValue("native.investment.opening.original.quantity", includes: "10", in: app)
        assertValue("native.investment.opening.original.cost", includes: "€100.00", in: app)
        assertValue("native.investment.opening.corrected.quantity", includes: "12", in: app)
        assertValue("native.investment.opening.corrected.cost", includes: "0.0001", in: app)
        attach(app, named: "Original and corrected opening facts exact sub-cent cost EN")
        let save = app.buttons["native.investment.opening.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.investment.opening.saved").waitForExistence(timeout: shellTimeout))
        attach(app, named: "Opening correction accepted EN")
        let done = app.buttons["native.investment.opening.done"]
        for _ in 0..<8 { guard !done.exists || !done.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        done.tap()
        assertValue("native.investment.currentQuantity", includes: "12", in: app)
        assertValue("native.investment.currentCost", includes: "0.0001", in: app)
        assertValue("native.investment.currentOwnership", includes: share + "%", in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.overview, in: app).tap(); assertCash(in: app)
        openHolding(in: app)
        assertValue("native.investment.currentQuantity", includes: "12", in: app)
        assertValue("native.investment.currentCost", includes: "0.0001", in: app)
        attach(app, named: "Reopened corrected holding exact cost unchanged ownership EN")
        let reopenedEdit = app.buttons["native.investment.opening.edit"]
        reach(reopenedEdit, in: app); reopenedEdit.tap()
        let reopenedCost = app.textFields["native.investment.opening.cost"]
        reach(reopenedCost, in: app)
        XCTAssertEqual(reopenedCost.value as? String, "0.0001")
    }
    func testRetainedOpeningReviewReopensOriginalFactsAfterRealSaveFailureAtTheLargestTextSize() async {
        await assertRetainedOpeningReview(ShellLaunch.english + ShellLaunch.largestText)
    }

}

extension NativeInvestmentOpeningTests {
    private func reviewCorrectedOpening(in app: XCUIApplication) async -> Bool {
        openHolding(in: app)
        let edit = app.buttons["native.investment.opening.edit"]
        reach(edit, in: app); edit.tap()
        await replace("12", field: "native.investment.opening.quantity", in: app)
        await replace("0.0001", field: "native.investment.opening.cost", in: app)
        let review = app.buttons["native.investment.opening.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return false }
        review.tap(); return true
    }

    private func assertRetainedOpeningReview(_ arguments: [String]) async {
        let store = UUID().uuidString, args = arguments + ["-native-test-store", store]
        let app = launchPreparedShell(
            .investmentCash.holding("Correctable holding"), store: store,
            arguments + ["-native-test-review-save-failure"])
        guard await reviewCorrectedOpening(in: app) else { return }
        let failedSave = app.buttons["native.investment.opening.save"]
        let saveReady = await waitForNativeAction(failedSave, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        failedSave.tap()
        guard assertVisibleOpeningFailure(in: app, save: failedSave) else { return }
        assertValue("native.investment.opening.original.quantity", includes: "10", in: app)
        assertValue("native.investment.opening.original.cost", includes: "€100.00", in: app)
        assertValue("native.investment.opening.corrected.quantity", includes: "12", in: app)
        assertValue("native.investment.opening.corrected.cost", includes: "0.0001", in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let unfinished = app.buttons["native.settings.reviews"]
        reach(unfinished, in: app) { checkpoint in
            self.captureOpeningSettingsReach(unfinished, in: app, checkpoint: checkpoint)
        }
        unfinished.tap()
        let originals = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.review."))
        XCTAssertTrue(originals.firstMatch.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(originals.count, 1)
        originals.firstMatch.tap()
        assertValue("native.investment.opening.original.quantity", includes: "10", in: app)
        assertValue("native.investment.opening.original.cost", includes: "€100.00", in: app)
        assertValue("native.investment.opening.corrected.quantity", includes: "12", in: app)
        assertValue("native.investment.opening.corrected.cost", includes: "0.0001", in: app)
        attach(app, named: "Recovered original and corrected investment opening from real retained review")
        let save = app.buttons["native.review.confirm"]
        reach(save, in: app); save.tap()
        XCTAssertTrue(app.shellElement("native.review.saved").waitForExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.overview, in: app).tap(); assertCash(in: app)
        openHolding(in: app)
        assertValue("native.investment.currentQuantity", includes: "12", in: app)
        assertValue("native.investment.currentCost", includes: "0.0001", in: app)
        assertValue("native.investment.currentOwnership", includes: "50%", in: app)
    }
    private func assertVisibleOpeningFailure(in app: XCUIApplication, save: XCUIElement) -> Bool {
        let errors = app.staticTexts.matching(identifier: "Changes were not saved")
        let error = errors.firstMatch
        let exists = error.waitForExistence(timeout: shellTimeout)
        let count = errors.count, nativeWindow = app.windows.firstMatch
        let capture = nativeWindow.screenshot(), scale = capture.image.scale
        let window = nativeWindow.frame
        let saveExists = save.exists
        let saveFrame = saveExists ? save.frame : .zero
        let errorFrame = exists ? error.frame : .zero
        let bars = app.navigationBars.matching(identifier: "Edit investment opening")
        let bar = bars.count == 1 ? bars.firstMatch.frame : .zero
        let keyboard = app.keyboards.firstMatch
        let keyboardFrame = keyboard.exists ? keyboard.frame : nil
        let top = max(window.minY, bar.maxY)
        let bottom = min(saveFrame.minY, keyboardFrame?.minY ?? window.maxY)
        let clear = CGRect(x: window.minX, y: top, width: window.width, height: bottom - top)
        let actionViewport = CGRect(
            x: window.minX, y: top, width: window.width,
            height: min(window.maxY, keyboardFrame?.minY ?? window.maxY) - top)
        let metadata = XCTAttachment(
            string: "Known failure exists: \(exists); count: \(count); error: \(errorFrame); "
                + "Save exists: \(saveExists); frame: \(saveFrame); window: \(window); bar: \(bar); "
                + "keyboard: \(String(describing: keyboardFrame)); clear: \(clear); actions: \(actionViewport); "
                + "scale: \(scale)\n"
                + app.debugDescription)
        metadata.name = "Opening failed Save original feedback geometry and full hierarchy"
        metadata.lifetime = .keepAlways; add(metadata)
        let image = XCTAttachment(screenshot: capture)
        image.name = "Opening failed Save original native window before assertions"
        image.lifetime = .keepAlways; add(image)
        XCTAssertTrue(exists, "The same known failed Save must expose its original error.")
        XCTAssertEqual(count, 1, "Keep one original failure message, without duplicate copies.")
        guard exists, count == 1, scale.isFinite, scale > 0 else {
            XCTFail("Cannot qualify the original failure and its actual native capture scale."); return false
        }
        XCTAssertEqual(error.label, "Changes were not saved")
        XCTAssertTrue(error.isHittable, "A failed pinned Save must show its result without scrolling.")
        XCTAssertEqual(save.label, "Save", "The docked primary action must use its short localized title.")
        let recovery = app.buttons["Review again"].firstMatch
        for action in [recovery, save] {
            XCTAssertTrue(action.exists); XCTAssertTrue(action.isHittable); XCTAssertTrue(action.isEnabled)
            XCTAssertTrue(window.contains(action.frame), "The complete failure actions must stay visible.")
            XCTAssertGreaterThanOrEqual(action.frame.width, 44)
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
        }
        XCTAssertLessThanOrEqual(errorFrame.maxY, recovery.frame.minY)
        XCTAssertLessThanOrEqual(recovery.frame.maxY, saveFrame.minY)
        let rectangles =
            [window, bar, errorFrame, saveFrame, clear, actionViewport] + (keyboardFrame.map { [$0] } ?? [])
        let finite = rectangles.allSatisfy {
            !$0.isEmpty && !$0.isNull && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let errorPixels = ShellTextReading.pixelFrame(errorFrame, scale: scale)
        let savePixels = ShellTextReading.pixelFrame(saveFrame, scale: scale)
        let visible =
            finite && bars.count == 1 && saveExists && save.isEnabled && save.isHittable
            && ShellTextReading.pixelFrame(window, scale: scale).contains(savePixels)
            && ShellTextReading.pixelFrame(actionViewport, scale: scale).contains(savePixels)
            && ShellTextReading.pixelFrame(clear, scale: scale).contains(errorPixels)
            && !errorPixels.intersects(savePixels)
        let known =
            !app.staticTexts["Save status is unknown"].exists
            && !app.staticTexts["Opening changes need another correction route."].exists
            && !app.shellElement("native.investment.opening.saved").exists
        XCTAssertTrue(known, "Unknown, unsupported and acknowledged Saved are distinct states.")
        XCTAssertTrue(visible, "The complete failure and unchanged Save must be visible without a test scroll.")
        return known && visible
    }

    private func setHalfShare(in app: XCUIApplication) async {
        let details = app.shellElement("native.investment.moreDetails")
        lifeReveal(details, in: app, inSheet: true)
        lifeTap(details, in: app, inSheet: true)
        guard positionHoldingControl("native.investment.ownership", in: app) else { return }
        let share = app.textFields["native.investment.ownership"]
        share.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        share.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); share.typeText("50")
        XCTAssertEqual(share.value as? String, "50")
        app.buttons["native.investment.inputDone"].tap()
    }
    private func createHolding(in app: XCUIApplication, inspectInput: Bool = false) async -> Bool {
        shellTabButton(.capital, in: app).tap()
        let create = revealRootMoreItem("native.investment.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return false }
        create.tap()
        await enter("Correctable holding", field: "native.investment.name", in: app)
        guard chooseHoldingCurrency(in: app) else { return false }
        await enter("10", field: "native.investment.quantity", in: app, inspectInput: inspectInput)
        let known = app.switches["native.investment.knownCost"]
        guard positionHoldingControl("native.investment.knownCost", in: app) else { return false }
        setShellSwitch(known, to: "1")
        await enter("100", field: "native.investment.cost", in: app)
        let save = app.buttons["native.investment.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return false }
        save.tap()
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        guard finishHoldingCreation(in: app) else { return false }
        return true
    }
    private func openHolding(in app: XCUIApplication) {
        shellTabButton(.capital, in: app).tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
        lifeReveal(rows.firstMatch, in: app)
        reach(rows.firstMatch, in: app)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 1)
        rows.firstMatch.tap()
    }
    private func replace(_ text: String, field: String, in app: XCUIApplication, inspectInput: Bool = false) async {
        guard positionHoldingControl(field, in: app) else { return }
        let target = app.textFields[field]
        positionOpeningField(target, in: app); target.tap()
        XCTAssertTrue(waitForSettled([app.keyboards.firstMatch, target]))
        let selectionFrame = target.frame, selectionValue = target.value as? String
        target.press(forDuration: 1)
        guard
            let selectAll = investmentSelectAll(
                field: field, originalFrame: selectionFrame, originalValue: selectionValue, in: app)
        else { return }
        selectAll.tap(); target.typeText(text)
        if inspectInput {
            guard
                await inspectFocusedQuantity(
                    text, field: field, doneID: "native.investment.opening.inputDone",
                    saveID: "native.investment.opening.review", saveLabel: "Review opening changes", in: app)
            else { return }
        }
        let done = app.buttons["native.investment.opening.inputDone"]
        let ready = await waitForNativeAction(done, in: app)
        if ready { attach(app, named: "Native opening input before Done") }
        XCTAssertTrue(ready); if ready { done.tap() }
        if inspectInput { finishInspectedInput(text, field: field, done: done, in: app) }
    }
    private func enter(_ text: String, field: String, in app: XCUIApplication, inspectInput: Bool = false) async {
        let target = app.textFields[field]
        guard positionHoldingControl(field, in: app) else { return }
        target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); target.typeText(text)
        if inspectInput {
            guard
                await inspectFocusedQuantity(
                    text, field: field, doneID: "native.investment.inputDone",
                    saveID: "native.investment.save", saveLabel: "Save holding", in: app)
            else { return }
        }
        let done = app.buttons["native.investment.inputDone"]
        let ready = await waitForNativeAction(done, in: app)
        if ready { attach(app, named: "Native holding input before Done") }
        XCTAssertTrue(ready); if ready { done.tap() }
        if inspectInput { finishInspectedInput(text, field: field, done: done, in: app) }
    }
    private func reach(
        _ target: XCUIElement, in app: XCUIApplication, observe: ((String) -> Void)? = nil
    ) {
        observe?("Before original reach")
        for movement in 0..<4 {
            guard !target.exists || !target.isHittable else { break }
            observe?("Before original gesture \(movement + 1)/4")
            app.swipeUp()
        }
        observe?("Before original final assertions")
        XCTAssertTrue(target.exists); XCTAssertTrue(target.isHittable)
    }
    private func assertValue(_ id: String, includes expected: String, in app: XCUIApplication) {
        let element = app.shellElement(id), prefix = "native.investment.opening."
        let openingFact = id.hasPrefix(prefix + "original.") || id.hasPrefix(prefix + "corrected.")
        if openingFact && app.collectionViews.matching(identifier: "native.investment.opening.form").firstMatch.exists {
            guard
                positionOpeningReviewFact(
                    id, in: app,
                    viewport: {
                        self.investmentInputViewport(in: app, opening: true)
                    })
            else { return }
        } else if id.hasPrefix("native.investment.current") {
            guard positionInvestmentReadout(id, in: app) else { return }
        } else {
            lifeReveal(element, in: app)
        }
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
        let description = element.label + " " + (element.value as? String ?? "")
        XCTAssertTrue(description.contains(expected), "Actual investment readout: " + description)
    }
}

extension NativeInvestmentOpeningTests {
    private func finishHoldingCreation(in app: XCUIApplication) -> Bool {
        let forms = app.collectionViews
        let formCount = forms.count
        let owners = forms.allElementsBoundByIndex.enumerated().filter {
            $0.element.staticTexts.matching(identifier: "native.investment.saved").count == 1
        }.map(\.offset)
        let bars = app.navigationBars.matching(identifier: "New investment holding")
        let acknowledgements = app.staticTexts.matching(identifier: "native.investment.saved")
        let initial =
            "completion owners: \(owners); form/nav/ack counts: \(formCount)/\(bars.count)/\(acknowledgements.count)"
        guard owners.count == 1, bars.count == 1, acknowledgements.count == 1 else {
            captureHoldingCompletion(initial, in: app)
            XCTFail("The acknowledged creation must own one native completion Form.")
            return false
        }
        let form = forms.element(boundBy: owners[0])
        let originalForm = form.frame, originalBar = bars.firstMatch.frame
        let window = app.windows.firstMatch.frame
        let bounds = originalForm.intersection(window)
        let viewport = CGRect(
            x: bounds.minX, y: max(bounds.minY, originalBar.maxY), width: bounds.width,
            height: max(0, bounds.maxY - max(bounds.minY, originalBar.maxY)))
        var observations = [
            initial + "; Form/nav/window/viewport: \(originalForm)/\(originalBar)/\(window)/\(viewport)"
        ]
        let validViewport = [originalForm, originalBar, window, viewport].allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        var ready = false
        for attempt in 0...4 {
            let sameOwner =
                forms.count == formCount && bars.count == 1
                && form.frame == originalForm && bars.firstMatch.frame == originalBar
                && app.windows.firstMatch.frame == window
            let done = form.buttons.matching(identifier: "native.investment.done")
            let globalCount = app.buttons.matching(identifier: "native.investment.done").count
            let frame = done.count == 1 ? done.firstMatch.frame : .null
            let finite =
                validViewport && !frame.isNull && !frame.isEmpty && !frame.isInfinite
                && [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite)
            ready =
                sameOwner && done.count == 1 && globalCount == 1 && finite
                && viewport.contains(frame) && done.firstMatch.isEnabled && done.firstMatch.isHittable
            observations.append(
                "attempt: \(attempt); same owner: \(sameOwner); scoped/global Done: \(done.count)/\(globalCount); "
                    + "Done: \(frame); finite/ready: \(finite)/\(ready)")
            if ready { break }
            guard attempt < 4, sameOwner, validViewport, done.count <= 1, globalCount <= 1
            else { break }
            form.swipeUp()
        }
        if !ready { captureHoldingCompletion(observations.joined(separator: "\n"), in: app) }
        XCTAssertTrue(ready, "The unique completion Done must be fully reachable before its one tap.")
        guard ready else { return false }
        form.buttons["native.investment.done"].tap()
        return true
    }

    private func captureHoldingCompletion(_ details: String, in app: XCUIApplication) {
        let hierarchy = XCTAttachment(string: details + "\n\n" + app.debugDescription)
        hierarchy.name = "Acknowledged holding completion before one Done tap"
        hierarchy.lifetime = .keepAlways; add(hierarchy)
        let pixels = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        pixels.name = "Acknowledged holding completion original native window"
        pixels.lifetime = .keepAlways; add(pixels)
    }
}

extension NativeInvestmentOpeningTests {
    private func inspectFocusedQuantity(
        _ raw: String, field: String, doneID: String, saveID: String, saveLabel: String, in app: XCUIApplication
    ) async -> Bool {
        for landscape in [false, true] {
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
            XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape))
            let keyboard = app.keyboards.firstMatch
            XCTAssertTrue(keyboard.waitForExistence(timeout: shellTimeout))
            let clear = await focusedQuantityIsClear(
                raw, field: field, doneID: doneID, saveID: saveID, saveLabel: saveLabel, in: app,
                landscape: landscape)
            XCTAssertTrue(clear, "Every focused-input observation must pass before the one Done tap.")
            guard clear else { return false }
        }
        return true
    }

    private func finishInspectedInput(_ raw: String, field: String, done: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(app.textFields[field].value as? String, raw)
        XCTAssertFalse(app.shellElement("native.investment.saved").exists)
        XCTAssertFalse(app.shellElement("native.investment.opening.saved").exists)
        restoreShellPortrait()
        XCTAssertTrue(waitForShellWindow(in: app, landscape: false))
        attach(app, named: "Largest investment raw quantity after one Done · " + field)
    }

    private func focusedQuantityIsClear(
        _ raw: String, field: String, doneID: String, saveID: String, saveLabel: String, in app: XCUIApplication,
        landscape: Bool
    ) async -> Bool {
        let doneMatches = app.buttons.matching(identifier: doneID)
        let saveMatches = app.buttons.matching(identifier: saveID)
        let fields = app.textFields.matching(identifier: field)
        let bars = app.navigationBars.containing(.button, identifier: "Cancel")
        let cells = app.cells.containing(.textField, identifier: field)
        let captions = cells.staticTexts.matching(NSPredicate(format: "label == %@", "Quantity"))
        let ready = await waitForNativeAction(doneMatches.firstMatch, in: app)
        let nativeWindow = app.windows.firstMatch
        let screen = nativeWindow.screenshot()
        let window = nativeWindow.frame
        let keyboard = app.keyboards.firstMatch.frame
        let assistants = app.otherElements.matching(
            NSPredicate(
                format: "identifier == %@ OR label IN %@", "SystemInputAssistantView",
                ["Typing Predictions", "Варианты ввода"])
        )
        .allElementsBoundByIndex.map(\.frame)
        let allFrames =
            [window, keyboard] + doneMatches.allElementsBoundByIndex.map(\.frame)
            + saveMatches.allElementsBoundByIndex.map(\.frame) + fields.allElementsBoundByIndex.map(\.frame)
            + bars.allElementsBoundByIndex.map(\.frame) + captions.allElementsBoundByIndex.map(\.frame) + assistants
        let finite = allFrames.allSatisfy { [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite) }
        let actualRaw = fields.count == 1 ? String(describing: fields.firstMatch.value) : "absent or ambiguous"
        let geometry = XCTAttachment(
            string:
                "field: \(field); raw: \(actualRaw); landscape: \(landscape); "
                + "done ready: \(ready); window/keyboard/actions/field/nav/caption/assistant: \(allFrames); "
                + "done/save/field counts: \(doneMatches.count)/\(saveMatches.count)/\(fields.count); "
                + "bar/cell/caption counts: \(bars.count)/\(cells.count)/\(captions.count); "
                + "capture scale: \(screen.image.scale)\n\n" + app.debugDescription)
        let captureName = "Largest investment focused input geometry · \(field) · \(landscape)"
        geometry.name = captureName
        geometry.lifetime = .keepAlways; add(geometry)
        let pixels = XCTAttachment(screenshot: screen)
        pixels.name = captureName + " original window"; pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertEqual(doneMatches.count, 1); XCTAssertEqual(saveMatches.count, 1); XCTAssertEqual(fields.count, 1)
        XCTAssertEqual(bars.count, 1); XCTAssertEqual(cells.count, 1); XCTAssertEqual(captions.count, 1)
        XCTAssertTrue(finite)
        guard finite, doneMatches.count == 1, saveMatches.count == 1, fields.count == 1,
            bars.count == 1, cells.count == 1, captions.count == 1
        else { return false }
        let done = doneMatches.firstMatch, save = saveMatches.firstMatch, target = fields.firstMatch
        let labelsFit = focusedActionLabelsFit(done: done, save: save, saveLabel: saveLabel)
        XCTAssertEqual(done.label, "Done"); XCTAssertEqual(save.label, saveLabel)
        XCTAssertEqual(target.value as? String, raw)
        XCTAssertEqual(window.width > window.height, landscape)
        XCTAssertTrue(ready); XCTAssertTrue(done.isEnabled); XCTAssertTrue(done.isHittable)
        XCTAssertTrue(target.isHittable)
        let scale = screen.image.scale
        XCTAssertTrue(scale.isFinite && scale > 0); XCTAssertFalse(keyboard.isEmpty)
        guard scale.isFinite && scale > 0, !keyboard.isEmpty else { return false }
        let observed = assistants.filter { !$0.isEmpty && $0.intersects(window) }.map { $0.intersection(window) }
        let keyboardTop = observed.reduce(keyboard.minY) { min($0, $1.minY) }
        let navigation = bars.firstMatch.frame
        let viewport = CGRect(
            x: window.minX, y: max(window.minY, navigation.maxY), width: window.width,
            height: max(0, keyboardTop - max(window.minY, navigation.maxY)))
        return focusedGeometryFits(
            target: target, caption: captions.firstMatch.frame, done: done, save: save, bar: bars.firstMatch,
            window: window, viewport: viewport, scale: scale)
            && labelsFit && ready && done.isEnabled && done.isHittable && target.isHittable
            && done.label == "Done" && save.label == saveLabel && target.value as? String == raw
            && (window.width > window.height) == landscape
    }

    private func focusedActionLabelsFit(done: XCUIElement, save: XCUIElement, saveLabel: String) -> Bool {
        var complete = true
        let captures = [(done.screenshot(), "Done"), (save.screenshot(), saveLabel)]
        for (screenshot, expected) in captures {
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = "Largest investment original exact action target · " + expected
            attachment.lifetime = .keepAlways; add(attachment)
        }
        for (screenshot, expected) in captures {
            do {
                let image = try XCTUnwrap(screenshot.image.cgImage, "The actual action target must have native pixels.")
                let reading = try nativeActionReading(in: image, orientation: screenshot.image.imageOrientation)
                XCTAssertEqual(reading, expected.lowercased(), "The entire original action phrase must be visible.")
                complete = complete && reading == expected.lowercased()
            } catch {
                XCTFail(
                    "The complete original action label must be visible inside its own target: \(expected); \(error)")
                complete = false
            }
        }
        return complete
    }

    private func focusedGeometryFits(
        target: XCUIElement, caption: CGRect, done: XCUIElement, save: XCUIElement, bar: XCUIElement,
        window: CGRect, viewport: CGRect, scale: CGFloat
    ) -> Bool {
        let pixels: (CGRect) -> CGRect = { ShellTextReading.pixelFrame($0, scale: scale) }
        let bounds = pixels(window), clear = pixels(viewport), navigation = pixels(bar.frame)
        let controls = [done.frame, save.frame], value = target.frame
        let input = pixels(value), label = pixels(caption)
        var valid = true
        for frame in controls {
            let fits =
                bounds.contains(pixels(frame)) && (clear.contains(pixels(frame)) || navigation.contains(pixels(frame)))
            XCTAssertGreaterThanOrEqual(frame.width, 44); XCTAssertGreaterThanOrEqual(frame.height, 44)
            XCTAssertTrue(fits)
            valid = valid && fits && frame.width >= 44 && frame.height >= 44
        }
        XCTAssertGreaterThanOrEqual(value.width, 44); XCTAssertGreaterThanOrEqual(value.height, 44)
        let inputFits =
            !caption.isEmpty && clear.contains(input) && clear.contains(label)
            && bounds.contains(input) && bounds.contains(label)
        let separate =
            !input.intersects(label) && !pixels(controls[0]).intersects(pixels(controls[1]))
            && controls.allSatisfy { !pixels($0).intersects(input) && !pixels($0).intersects(label) }
        XCTAssertTrue(inputFits, "The complete active quantity and its caption must be clear.")
        XCTAssertTrue(separate)
        let cancel = bar.buttons.matching(NSPredicate(format: "label == %@", "Cancel"))
        XCTAssertEqual(cancel.count, 1)
        guard cancel.count == 1 else { return false }
        let command = cancel.firstMatch
        let cancelClear =
            command.isEnabled && command.isHittable && navigation.contains(pixels(command.frame))
            && controls.allSatisfy { !pixels($0).intersects(pixels(command.frame)) }
        XCTAssertTrue(cancelClear)
        return valid && inputFits && separate && cancelClear && value.width >= 44 && value.height >= 44
    }
}
