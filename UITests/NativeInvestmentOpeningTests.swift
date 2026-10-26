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
        let currency = app.shellElement("native.investment.currency")
        reach(currency, in: app); currency.tap(); app.buttons["EUR"].firstMatch.tap()
        await enter("10", field: "native.investment.quantity", in: app)
        await enter("50", field: "native.investment.ownership", in: app)
        let known = app.switches["native.investment.knownCost"]
        reach(known, in: app); setShellSwitch(known, to: "1")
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
        app.buttons["native.investment.done"].tap()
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
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        guard await createHolding(in: app) else { return }
        openHolding(in: app)
        let edit = app.buttons["native.investment.opening.edit"]
        reach(edit, in: app); edit.tap()
        let quantity = app.textFields["native.investment.opening.quantity"]
        XCTAssertTrue(quantity.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(quantity.value as? String, "10")
        XCTAssertEqual(app.textFields["native.investment.opening.ownership"].value as? String, "50")
        XCTAssertEqual(app.textFields["native.investment.opening.cost"].value as? String, "100")
        await replace("12", field: "native.investment.opening.quantity", in: app)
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
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        guard await createHolding(in: app) else { return }
        app.terminate(); app.launchArguments = args + ["-native-test-review-save-failure"]; app.launch()
        guard await reviewCorrectedOpening(in: app) else { return }
        let failedSave = app.buttons["native.investment.opening.save"]
        let saveReady = await waitForNativeAction(failedSave, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        failedSave.tap()
        assertVisibleOpeningFailure(in: app, save: failedSave)
        assertValue("native.investment.opening.original.quantity", includes: "10", in: app)
        assertValue("native.investment.opening.original.cost", includes: "€100.00", in: app)
        assertValue("native.investment.opening.corrected.quantity", includes: "12", in: app)
        assertValue("native.investment.opening.corrected.cost", includes: "0.0001", in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let unfinished = app.buttons["native.settings.reviews"]
        reach(unfinished, in: app); unfinished.tap()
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
    func testLargestTextOpeningSaveFailureKeepsItsMessageAndActionsVisible() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await createCash(in: app)
        guard await createHolding(in: app) else { return }
        app.terminate()
        app.launchArguments = args + ShellLaunch.largestText + ["-native-test-review-save-failure"]
        app.launch()
        guard await reviewCorrectedOpening(in: app) else { return }
        let save = app.buttons["native.investment.opening.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        save.tap()
        assertVisibleOpeningFailure(in: app, save: save)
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
        review.tap()
        return true
    }
    private func assertVisibleOpeningFailure(in app: XCUIApplication, save: XCUIElement) {
        let failure = app.staticTexts["Changes were not saved"]
        XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout))
        attach(app, named: "Opening save failure before viewport checks")
        XCTAssertTrue(failure.isHittable, "A failed pinned Save must show its result without scrolling.")
        XCTAssertTrue(app.frame.contains(failure.frame), "The complete failure message must be visible.")
        XCTAssertGreaterThanOrEqual(failure.frame.minY, app.navigationBars["Edit investment opening"].frame.maxY)
        XCTAssertEqual(save.label, "Save", "The docked primary action must use its short localized title.")
        let recovery = app.buttons["Review again"].firstMatch
        for action in [recovery, save] {
            XCTAssertTrue(action.exists); XCTAssertTrue(action.isHittable); XCTAssertTrue(action.isEnabled)
            XCTAssertTrue(app.frame.contains(action.frame), "The complete failure actions must stay visible.")
            XCTAssertGreaterThanOrEqual(action.frame.width, 44)
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
        }
        XCTAssertLessThanOrEqual(failure.frame.maxY, recovery.frame.minY)
        XCTAssertLessThanOrEqual(recovery.frame.maxY, save.frame.minY)
        XCTAssertFalse(app.shellElement("native.investment.opening.saved").exists)
    }
    private func createHolding(in app: XCUIApplication) async -> Bool {
        shellTabButton(.capital, in: app).tap()
        let create = app.buttons["native.investment.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return false }
        create.tap()
        await enter("Correctable holding", field: "native.investment.name", in: app)
        await enter("shares", field: "native.investment.unitName", in: app)
        let currency = app.shellElement("native.investment.currency")
        reach(currency, in: app); currency.tap(); app.buttons["EUR"].firstMatch.tap()
        await enter("10", field: "native.investment.quantity", in: app)
        await enter("50", field: "native.investment.ownership", in: app)
        let known = app.switches["native.investment.knownCost"]
        reach(known, in: app); setShellSwitch(known, to: "1")
        await enter("100", field: "native.investment.cost", in: app)
        let save = app.buttons["native.investment.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return false }
        save.tap()
        XCTAssertTrue(app.shellElement("native.investment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.done"].tap()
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
    private func replace(_ text: String, field: String, in app: XCUIApplication) async {
        let target = app.textFields[field]
        positionOpeningField(target, in: app); target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        target.press(forDuration: 1)
        var selectAll = app.menuItems["Select All"]
        let nextPage = app.buttons["Next Page"]
        if !selectAll.exists, app.menuItems["Select"].exists, nextPage.exists {
            XCTAssertTrue(nextPage.isHittable)
            XCTAssertTrue(app.frame.contains(nextPage.frame))
            nextPage.tap()
            selectAll = app.buttons["Select All"]
        }
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); target.typeText(text)
        let done = app.buttons["native.investment.opening.inputDone"]
        let ready = await waitForNativeAction(done, in: app)
        if ready { attach(app, named: "Native opening input before Done") }
        XCTAssertTrue(ready); if ready { done.tap() }
    }
    private func positionOpeningField(_ target: XCUIElement, in app: XCUIApplication) {
        let form = app.collectionViews["native.investment.opening.form"]
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        func viewport() -> CGRect {
            let bounds = form.frame.intersection(app.windows.firstMatch.frame)
            let top = max(bounds.minY, app.navigationBars["Edit investment opening"].frame.maxY) + 4
            let action = app.buttons["native.investment.opening.review"]
            let bottom = action.exists ? min(bounds.maxY, action.frame.minY) - 4 : bounds.maxY - 4
            return CGRect(x: bounds.minX, y: top, width: bounds.width, height: max(0, bottom - top))
        }
        for _ in 0..<4 {
            let visible = viewport()
            if target.exists && target.isHittable && visible.contains(target.frame) { return }
            guard target.exists else { form.swipeUp(); continue }
            let frame = target.frame
            guard !visible.isEmpty, frame.height <= visible.height else { break }
            let above = max(0, visible.minY - frame.minY)
            let below = max(0, frame.maxY - visible.maxY)
            guard above > 0 || below > 0 else { break }
            let distance = min(visible.height * 0.35, max(44, (below > 0 ? below : above) + 4))
            let origin = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: visible.minX + 8, dy: visible.midY))
            let end = origin.withOffset(
                CGVector(dx: visible.minX + 8, dy: visible.midY + (below > 0 ? -distance : distance)))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        attach(app, named: "Opening field positioning failure")
        XCTAssertTrue(target.exists); XCTAssertTrue(target.isHittable)
        XCTAssertTrue(
            viewport().contains(target.frame),
            "The complete native opening field must fit between the title and pinned Review before its one tap.")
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
        account.typeText("Investment cash")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }
    private func enter(_ text: String, field: String, in app: XCUIApplication) async {
        let target = app.textFields[field]
        reach(target, in: app); target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); target.typeText(text)
        let done = app.buttons["native.investment.inputDone"]
        let ready = await waitForNativeAction(done, in: app)
        if ready { attach(app, named: "Native holding input before Done") }
        XCTAssertTrue(ready); if ready { done.tap() }
    }
    private func reach(_ target: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !target.exists || !target.isHittable { app.swipeUp() }
        XCTAssertTrue(target.exists); XCTAssertTrue(target.isHittable)
    }
    private func assertValue(_ id: String, includes expected: String, in app: XCUIApplication) {
        let element = app.shellElement(id)
        for _ in 0..<4 where !element.exists { app.swipeUp() }
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
        let description = element.label + " " + (element.value as? String ?? "")
        XCTAssertTrue(description.contains(expected), "Actual investment readout: " + description)
    }
}
