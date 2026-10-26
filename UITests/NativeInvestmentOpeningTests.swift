import CoreGraphics
import XCTest

@MainActor
final class NativeInvestmentOpeningTests: XCTestCase {
    func testOpeningEditIsReachableAfterRealNoncashHoldingCreation() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        guard await createHolding(in: app) else { return }
        openHolding(in: app)
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentOwnership", includes: "50%", in: app)
        assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        let edit = app.buttons["native.investment.opening.edit"]
        for _ in 0..<4 where !edit.exists || !edit.isHittable { app.swipeUp() }
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        guard edit.exists else {
            let hierarchy = XCTAttachment(string: app.debugDescription)
            hierarchy.name = "Missing opening Edit after accepted10 fullcost100 ownership50"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            return
        }
        edit.tap()
        let quantity = app.textFields["native.investment.opening.quantity"]
        XCTAssertTrue(quantity.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(quantity.value as? String, "10")
    }
    func testFirstCreateKeepsExactSubCentFullCostWithoutChangingCash() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        shellTabButton(.capital, in: app).tap()
        let create = app.buttons["native.investment.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return }
        create.tap()
        await enter("Sub-cent opening", field: "native.investment.name", in: app)
        await enter("shares", field: "native.investment.unitName", in: app)
        guard chooseHoldingCurrency(in: app) else { return }
        await enter("10", field: "native.investment.quantity", in: app)
        await enter("50", field: "native.investment.ownership", in: app)
        let known = app.switches["native.investment.knownCost"]
        guard positionHoldingControl("native.investment.knownCost", in: app) else { return }
        setShellSwitch(known, to: "1")
        await enter("0.0001", field: "native.investment.cost", in: app)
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
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.investment.currentCost", includes: "0.0001", in: app)
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("€500.00"))
    }
    func testOpeningCorrectionKeepsExactCostOriginalFactsCashAndOneOwnerAfterRelaunch() async {
        await verifyOpeningCorrection(arguments: ShellLaunch.english)
    }

    func testLargestInvestmentInputsKeepRawQuantityAndActionsAcrossRotation() async {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        await verifyOpeningCorrection(arguments: ShellLaunch.english + ShellLaunch.largestText, inspectInput: true)
    }

    private func verifyOpeningCorrection(arguments: [String], inspectInput: Bool = false) async {
        let args = arguments + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        guard await createHolding(in: app, inspectInput: inspectInput) else { return }
        openHolding(in: app)
        let edit = app.buttons["native.investment.opening.edit"]
        reach(edit, in: app); edit.tap()
        let quantity = app.textFields["native.investment.opening.quantity"]
        XCTAssertTrue(quantity.waitForExistence(timeout: shellTimeout))
        guard positionHoldingControl("native.investment.opening.quantity", in: app) else { return }
        XCTAssertEqual(quantity.value as? String, "10")
        guard positionHoldingControl("native.investment.opening.ownership", in: app) else { return }
        XCTAssertEqual(app.textFields["native.investment.opening.ownership"].value as? String, "50")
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
        for _ in 0..<8 where !done.exists || !done.isHittable { app.swipeUp() }
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        done.tap()
        assertValue("native.investment.currentQuantity", includes: "12", in: app)
        assertValue("native.investment.currentCost", includes: "0.0001", in: app)
        assertValue("native.investment.currentOwnership", includes: "50%", in: app)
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
    func testRetainedOpeningReviewReopensOriginalFactsAfterRealSaveFailure() async {
        await assertRetainedOpeningReview(ShellLaunch.english)
    }

    func testRetainedOpeningReviewReopensOriginalFactsAfterRealSaveFailureAtTheLargestTextSize() async {
        await assertRetainedOpeningReview(ShellLaunch.english + ShellLaunch.largestText)
    }

    func testLargestTextOpeningSaveFailureKeepsItsMessageAndActionsVisible() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString], app = launchShell(args)
        await createCash(in: app); guard await createHolding(in: app) else { return }
        app.terminate()
        app.launchArguments = args + ShellLaunch.largestText + ["-native-test-review-save-failure"]; app.launch()
        guard await reviewCorrectedOpening(in: app) else { return }
        let save = app.buttons["native.investment.opening.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        _ = assertVisibleOpeningFailure(in: app, save: save)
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
        let args = arguments + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        guard await createHolding(in: app) else { return }
        app.terminate(); app.launchArguments = args + ["-native-test-review-save-failure"]; app.launch()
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

    private func createHolding(in app: XCUIApplication, inspectInput: Bool = false) async -> Bool {
        shellTabButton(.capital, in: app).tap()
        let create = app.buttons["native.investment.new"]
        reach(create, in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return false }
        create.tap()
        await enter("Correctable holding", field: "native.investment.name", in: app)
        await enter("shares", field: "native.investment.unitName", in: app)
        guard chooseHoldingCurrency(in: app) else { return false }
        await enter("10", field: "native.investment.quantity", in: app, inspectInput: inspectInput)
        await enter("50", field: "native.investment.ownership", in: app)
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
        reach(rows.firstMatch, in: app)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 1)
        rows.firstMatch.tap()
    }
    private func replace(_ text: String, field: String, in app: XCUIApplication, inspectInput: Bool = false) async {
        guard positionHoldingControl(field, in: app) else { return }
        let target = app.textFields[field]
        target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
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
    private func assertCash(in app: XCUIApplication) {
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("€500.00"))
    }
    private func attach(_ app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name; screenshot.lifetime = .keepAlways; add(screenshot)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = name + " hierarchy"; hierarchy.lifetime = .keepAlways; add(hierarchy)
    }
    private func createCash(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        let opening = app.textFields["native.setup.opening"]; account.typeText("Investment cash"); opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }; opening.typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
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
        for movement in 0..<4 where !target.exists || !target.isHittable {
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
            for _ in 0..<4 where !element.exists { app.swipeUp() }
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
        captureHoldingCompletion(observations.joined(separator: "\n"), in: app)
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
            // No tap or focus assignment after rotation: the existing responder must survive.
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
        let captions = cells.staticTexts.matching(NSPredicate(format: "label == %@", "Position quantity"))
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

extension NativeInvestmentOpeningTests {
    private func positionHoldingControl(_ field: String, in app: XCUIApplication) -> Bool {
        let opening = field.hasPrefix("native.investment.opening.")
        let form = app.collectionViews[opening ? "native.investment.opening.form" : "native.investment.form"]
        var positions: [String] = []
        var clear = false
        for attempt in 0...4 {
            let viewport = investmentInputViewport(in: app, opening: opening)
            let input =
                field == "native.investment.knownCost"
                ? holdingKnownCostObservation(in: app) : holdingInputObservation(field, in: app)
            clear = input.ready && !viewport.frame.isEmpty && viewport.frame.contains(input.frame)
            positions.append(
                "attempt: \(attempt); field: \(field); \(input.details); "
                    + "complete row: \(input.frame); viewport: \(viewport.frame); \(viewport.details)")
            if clear { break }
            guard attempt < 4, input.matches <= 1, !viewport.frame.isNull, !viewport.frame.isEmpty else { break }
            let moveUp: Bool
            if input.matches == 0 {
                if opening {
                    guard
                        let direction = openingMovementDirection(
                            field, in: app, viewport: viewport.frame, positions: &positions)
                    else { break }
                    moveUp = direction
                } else {
                    moveUp = true
                }
            } else {
                guard !input.frame.isNull, !input.frame.isEmpty, !input.frame.isInfinite,
                    input.frame.height <= viewport.frame.height,
                    input.frame.minX >= viewport.frame.minX, input.frame.maxX <= viewport.frame.maxX
                else { break }
                if input.frame.maxY > viewport.frame.maxY {
                    moveUp = true
                } else if input.frame.minY < viewport.frame.minY {
                    moveUp = false
                } else {
                    break
                }
            }
            let body = viewport.frame
            let rawStart = CGPoint(x: body.midX, y: body.minY + body.height * (moveUp ? 0.75 : 0.25))
            let rawEnd = CGPoint(x: body.midX, y: body.minY + body.height * (moveUp ? 0.25 : 0.75))
            let formFrame = form.frame
            let origin = form.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: rawStart.x - formFrame.minX, dy: rawStart.y - formFrame.minY))
            let end = origin.withOffset(CGVector(dx: rawEnd.x - formFrame.minX, dy: rawEnd.y - formFrame.minY))
            positions.append("movement: \(attempt); native start/end: \(rawStart)/\(rawEnd); form: \(formFrame)")
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        let hierarchy = XCTAttachment(string: positions.joined(separator: "\n") + "\n\n" + app.debugDescription)
        let name = opening ? "Opening control" : "Holding control"
        hierarchy.name = name + " complete row before one tap · " + field
        hierarchy.lifetime = .keepAlways; add(hierarchy)
        let pixels = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        pixels.name = name + " original native window before one tap · " + field
        pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertTrue(clear, "The unique complete control and its caption must be clear before one ordinary tap.")
        return clear
    }

    private func holdingKnownCostObservation(in app: XCUIApplication) -> HoldingInputObservation {
        let identifier = "native.investment.knownCost"
        let controls = app.switches.matching(identifier: identifier)
        let cells = app.cells.containing(.switch, identifier: identifier)
        let count = controls.count, cellCount = cells.count
        let frame = count == 1 ? controls.firstMatch.frame : .null
        let labels = cells.staticTexts.matching(NSPredicate(format: "label == %@", "Cost basis is known"))
        let labelCount = labels.count
        let caption = labelCount == 1 ? labels.firstMatch.frame : .null
        let ready = count == 1 && controls.firstMatch.isEnabled && controls.firstMatch.isHittable
        let rectangles = [frame, caption]
        let finite = rectangles.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let details =
            "switch/cell/caption counts: \(count)/\(cellCount)/\(labelCount); "
            + "control: \(frame); caption: \(caption); enabled/hittable: \(ready); finite: \(finite)"
        return HoldingInputObservation(
            frame: finite ? frame.union(caption) : .null,
            ready: count == 1 && cellCount == 1 && labelCount == 1 && finite && ready,
            matches: count, details: details)
    }

    private func chooseHoldingCurrency(in app: XCUIApplication) -> Bool {
        let choices = app.buttons.matching(identifier: "native.investment.currency")
        let form = app.collectionViews["native.investment.form"]
        var positions: [String] = []
        var clear = false
        for attempt in 0...4 {
            let observation = investmentInputViewport(in: app, opening: false)
            let count = choices.count
            let frame = count == 1 ? choices.firstMatch.frame : .null
            let hittable = count == 1 && choices.firstMatch.isHittable
            let finite = [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite)
            clear =
                finite && !frame.isEmpty && !observation.frame.isEmpty
                && observation.frame.contains(frame) && hittable
            positions.append(
                "attempt: \(attempt); count: \(count); target: \(frame); hittable: \(hittable); "
                    + "viewport: \(observation.frame); \(observation.details)")
            if clear { break }
            guard attempt < 4, count <= 1, !observation.frame.isNull, !observation.frame.isEmpty else { break }
            let moveUp: Bool
            if count == 0 || (finite && frame.maxY > observation.frame.maxY) {
                moveUp = true
            } else if finite && frame.minY < observation.frame.minY {
                moveUp = false
            } else {
                break
            }
            let viewport = observation.frame
            let rawStart = CGPoint(x: viewport.midX, y: viewport.minY + viewport.height * (moveUp ? 0.75 : 0.25))
            let rawEnd = CGPoint(x: viewport.midX, y: viewport.minY + viewport.height * (moveUp ? 0.25 : 0.75))
            let formFrame = form.frame
            let origin = form.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: rawStart.x - formFrame.minX, dy: rawStart.y - formFrame.minY))
            let end = origin.withOffset(CGVector(dx: rawEnd.x - formFrame.minX, dy: rawEnd.y - formFrame.minY))
            positions.append("movement: \(attempt); native start/end: \(rawStart)/\(rawEnd); form: \(formFrame)")
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        let nativeWindow = app.windows.firstMatch
        let hierarchy = XCTAttachment(string: positions.joined(separator: "\n") + "\n\n" + app.debugDescription)
        hierarchy.name = "Holding currency bounded arrangement and original full hierarchy"
        hierarchy.lifetime = .keepAlways; add(hierarchy)
        let pixels = XCTAttachment(screenshot: nativeWindow.screenshot())
        pixels.name = "Holding currency original native window before tap"
        pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertEqual(choices.count, 1, "The current holding form must expose one currency control.")
        XCTAssertTrue(clear, "The complete currency control must be clear before its one ordinary tap.")
        guard clear, choices.count == 1 else { return false }
        choices.firstMatch.tap()
        let euro = app.buttons["EUR"].firstMatch
        let appeared = euro.waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(appeared, "The one currency tap must open the original native currency chooser.")
        guard appeared else { return false }
        euro.tap()
        return true
    }

    private func investmentInputViewport(in app: XCUIApplication, opening: Bool) -> (frame: CGRect, details: String) {
        let formID = opening ? "native.investment.opening.form" : "native.investment.form"
        let barID = opening ? "Edit investment opening" : "New investment holding"
        let forms = app.collectionViews.matching(identifier: formID),
            bars = app.navigationBars.matching(identifier: barID)
        let windows = app.windows.containing(.collectionView, identifier: formID)
            .containing(.navigationBar, identifier: barID)
        let actionIDs =
            opening
            ? ["native.investment.opening.review", "native.investment.opening.save"] : ["native.investment.save"]
        let predicate = NSPredicate(format: "identifier IN %@", actionIDs)
        let actions = app.buttons.matching(predicate)
        let counts = "window/form/nav/command counts: \(windows.count)/\(forms.count)/\(bars.count)/\(actions.count)"
        guard windows.count == 1, forms.count == 1, bars.count == 1, actions.count == 1 else { return (.null, counts) }
        let ownedActions = windows.firstMatch.buttons.matching(predicate)
        guard ownedActions.count == 1, ownedActions.firstMatch.identifier == actions.firstMatch.identifier,
            ownedActions.firstMatch.frame == actions.firstMatch.frame
        else { return (.null, counts + "; window command count: \(ownedActions.count)") }
        let window = windows.firstMatch.frame
        let form = forms.firstMatch.frame, bar = bars.firstMatch.frame, save = ownedActions.firstMatch.frame
        let indicators = forms.firstMatch.otherElements.matching(
            NSPredicate(format: "label BEGINSWITH %@", "Vertical scroll bar")
        ).allElementsBoundByIndex.map(\.frame)
        let details =
            counts + "; command: \(ownedActions.firstMatch.identifier); window: \(window); form: \(form); "
            + "bar: \(bar); command frame: \(save); native scroll indicators: \(indicators)"
        let rectangles = [window, form, bar, save] + indicators
        guard rectangles.allSatisfy({ [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite) }),
            [window, form, bar, save].allSatisfy({ !$0.isEmpty && !$0.isNull && !$0.isInfinite }),
            [form, bar, save].allSatisfy({ ShellFrameContainment.contains($0, in: window) }), save.minY >= bar.maxY
        else { return (.null, details) }
        let body = form.intersection(window)
        var (top, bottom) = (max(body.minY, bar.maxY), min(body.maxY, save.minY))
        for indicator in indicators where !indicator.isEmpty && indicator.intersects(body) {
            top = max(top, indicator.minY)
            bottom = min(bottom, indicator.maxY)
        }
        let viewport = CGRect(x: body.minX, y: top, width: body.width, height: max(0, bottom - top))
        return (viewport, details)
    }
}
