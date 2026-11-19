import XCTest

/// Recovery uses an isolated real Overview store and accepted example ledger sources.
@MainActor
final class NativeOverviewRecoveryTests: XCTestCase {
    private let editor = "native.overview.trip.editor"
    private let sourceID = "native.overview.trip.link.76657972-616E-4469-8076-00000000006C"

    func testCustomizationWaitsForAcceptedArrangementAfterInitialReadFailure() async {
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(base + ["-native-test-overview-recovery", "delayed-read"])
        XCTAssertTrue(app.buttons["shell.toolbar.more"].waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        let form = app.shellElement("native.overview.customization")
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        let done = app.buttons["native.overview.customize.done"]
        let add = app.buttons["native.overview.add.cashFlow"]
        XCTAssertTrue(add.exists, "The uninitialized draft must expose its native Add row.")
        XCTAssertFalse(add.isEnabled, "Add must wait for the accepted arrangement, even after an initial read failure.")
        XCTAssertTrue(done.exists)
        XCTAssertFalse(done.isEnabled, "Done must not submit an uninitialized draft.")
        capture(app, name: "Overview customization waits for accepted initial arrangement")
        let loaded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: done)
        let result = await XCTWaiter.fulfillment(of: [loaded], timeout: 20 + shellTimeout)
        XCTAssertEqual(result, .completed, "The controlled 20-second retry must return the real saved arrangement.")
        XCTAssertFalse(add.exists, "Accepted Cash flow must not remain in Add blocks.")
        let hideWeek = app.buttons["native.overview.hide.week"]
        reveal(hideWeek, in: form); XCTAssertTrue(hideWeek.exists); hideWeek.tap()
        XCTAssertTrue(app.buttons["native.overview.hide.cashFlow"].exists)
        done.tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = base; app.launch()
        XCTAssertTrue(app.buttons["shell.toolbar.more"].waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap(); app.buttons["native.overview.customize"].tap()
        let retainedCashFlow = app.buttons["native.overview.hide.cashFlow"]
        reveal(retainedCashFlow, in: form)
        XCTAssertTrue(retainedCashFlow.exists, "Saving the ready draft must keep the accepted Cash flow block.")
        let showWeek = app.buttons["native.overview.show.week"]
        reveal(showWeek, in: form)
        XCTAssertTrue(showWeek.exists, "The edit made after initialization must be durably accepted.")
        capture(app, name: "Overview recovered arrangement and draft edit survive relaunch")
    }

    func testReviewedConcurrentTripLinkStaysUnlinkedAfterSecondConflict() async {
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(base + ["-native-test-overview-recovery", "trip-conflicts"])
        openTrip(in: app)
        app.buttons["native.overview.trip.edit"].tap()
        let name = app.textFields["native.overview.trip.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); selectAll.tap()
        name.typeText("Reviewed unlink")
        app.buttons["native.overview.trip.name.done"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        await saveExpectingConflict(in: app)
        reviewCurrent(in: app)
        reveal(name, in: app.shellElement(editor))
        XCTAssertEqual(name.value as? String, "Reviewed unlink", "Explicit review must retain the draft name.")
        openLinks(in: app)
        let source = app.switches[sourceID]
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(source.value as? String, "1", "First review must preserve the actual concurrent accepted link.")
        setShellSwitch(source, to: "0")
        XCTAssertEqual(source.value as? String, "0")
        app.navigationBars["Link existing records"].buttons.firstMatch.tap()
        await saveExpectingConflict(in: app)
        reviewCurrent(in: app)
        reveal(name, in: app.shellElement(editor))
        XCTAssertEqual(name.value as? String, "Reviewed unlink")
        openLinks(in: app)
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(
            source.value as? String, "0", "A second unrelated CAS conflict must not restore a reviewed unlink.")
        capture(app, name: "Overview second explicit review retains the user's unlink")
        app.navigationBars["Link existing records"].buttons.firstMatch.tap()
        let save = app.buttons["native.overview.trip.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement(editor).waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["Reviewed unlink"].exists)
        app.terminate(); app.launchArguments = base; app.launch()
        openTrip(in: app)
        XCTAssertTrue(app.navigationBars["Reviewed unlink"].exists)
        app.buttons["native.overview.trip.edit"].tap(); openLinks(in: app)
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(source.value as? String, "0", "The accepted unlink must survive a real store relaunch.")
    }

    /// Screenshots are inspection candidates; exact values come from the accepted owner editor.
    func testNearCompleteGoalKeepsExactOwnerValuesAndOpenRing() async throws {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let goal = app.buttons["native.overview.tile.goals"]
        revealNativeOverview(goal, in: app); goal.tap()
        try assertNativeGoalReadout(
            "native.goal.target", spoken: "Target amount, 5,000.00 euros", spokenValue: "5,000.00 euros",
            visible: "€5,000.00", in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.target").count, 1)
        try assertNativeGoalReadout(
            "native.goal.funded", spoken: "Funded, 3,000.00 euros", spokenValue: "3,000.00 euros", visible: "€3,000.00",
            in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.funded").count, 1)
        app.buttons["native.goal.edit"].tap()
        let target = app.textFields["native.goal.amount"]
        XCTAssertTrue(target.waitForExistence(timeout: shellTimeout))
        target.tap()
        // The form starts with input text, which has no grouping, so that the parser reads it in each locale.
        guard
            await NativeGoalInputReflow.wait(
                field: "native.goal.amount", raw: "5000.00", control: "native.goal.amount", title: "Edit goal",
                in: app, test: self)
        else { return }
        target.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); selectAll.tap()
        target.typeText("3001")
        app.buttons["native.goal.inputDone"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let save = app.buttons["native.goal.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.goal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.done"].tap()
        try assertNativeGoalReadout(
            "native.goal.target", spoken: "Target amount, 3,001.00 euros", spokenValue: "3,001.00 euros",
            visible: "€3,001.00", in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.target").count, 1)
        try assertNativeGoalReadout(
            "native.goal.funded", spoken: "Funded, 3,000.00 euros", spokenValue: "3,000.00 euros", visible: "€3,000.00",
            in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.funded").count, 1)
        try assertNativeGoalReadout(
            "native.goal.needed", spoken: "Still needed, 1.00 euros", spokenValue: "1.00 euros", visible: "€1.00",
            in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.needed").count, 1)
        capture(app, name: "Near-complete goal accepted owner values after native target edit")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.scrollViews["native.accounts"].waitForExistence(timeout: shellTimeout))
        revealGoalForInspection(goal, in: app)
        capture(app, name: "Overview near-complete 99 percent goal ring inspection candidate")
    }

    private func goalInspectionViewport(in app: XCUIApplication) -> CGRect {
        let window = app.windows.firstMatch.frame
        guard let navBottom = app.visibleNavigationBarBottom() else { return .null }
        let tabTop = app.tabBars.allElementsBoundByIndex.map(\.frame.minY).min() ?? window.maxY
        let top = max(window.minY + 100, navBottom + 44)
        let bottom = min(window.maxY - 100, tabTop - 44)
        return CGRect(x: window.minX, y: top, width: window.width, height: max(0, bottom - top))
    }

    private func revealGoalForInspection(_ heading: XCUIElement, in app: XCUIApplication) {
        let footer = app.staticTexts["To go"].firstMatch
        revealNativeOverview(footer, in: app)
        let scroll = app.scrollViews["native.accounts"]
        let window = app.windows.firstMatch
        for _ in 0..<8 {
            let viewport = goalInspectionViewport(in: app)
            guard heading.exists, footer.exists else { break }
            let tile = heading.frame.union(footer.frame)
            if viewport.contains(tile) { break }
            guard tile.height <= viewport.height else { break }
            let above = max(0, viewport.minY - tile.minY)
            let below = max(0, tile.maxY - viewport.maxY)
            let distance = min(viewport.height * 0.35, max(44, max(above, below) + 4))
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: 8, dy: viewport.midY - window.frame.minY))
            let end = origin.withOffset(
                CGVector(dx: 8, dy: viewport.midY - window.frame.minY + (below > 0 ? -distance : distance)))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        let viewport = goalInspectionViewport(in: app)
        let geometry = XCTAttachment(
            string: "heading: \(heading.frame); footer: \(footer.frame); viewport: \(viewport); "
                + "navigation: \(app.navigationBars.allElementsBoundByIndex.map(\.frame)); "
                + "tabs: \(app.tabBars.allElementsBoundByIndex.map(\.frame))")
        geometry.name = "Near-complete goal inspection viewport"; geometry.lifetime = .keepAlways; add(geometry)
        XCTAssertTrue(heading.exists && footer.exists)
        XCTAssertTrue(viewport.contains(heading.frame.union(footer.frame)), "The complete goal ring must clear chrome.")
        XCTAssertTrue(scroll.exists)
    }

    private func openTrip(in app: XCUIApplication) {
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let card = app.buttons["native.overview.trip.card"]
        revealNativeOverview(card, in: app); card.tap()
        XCTAssertTrue(app.buttons["native.overview.trip.edit"].waitForExistence(timeout: shellTimeout))
    }

    private func openLinks(in app: XCUIApplication) {
        let form = app.shellElement(editor)
        let link = form.buttons["native.overview.trip.link"]
        reveal(link, in: form); link.tap()
        XCTAssertTrue(app.shellElement("native.overview.trip.links").waitForExistence(timeout: shellTimeout))
    }

    private func saveExpectingConflict(in app: XCUIApplication) async {
        let save = app.buttons["native.overview.trip.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.staticTexts["native.overview.trip.error"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement(editor).exists, "A real CAS rejection must retain the native editor.")
    }

    private func reviewCurrent(in app: XCUIApplication) {
        let form = app.shellElement(editor)
        let reload = form.buttons["Reload saved Overview"]
        reveal(reload, in: form); reload.tap()
        // The review choice is a list cell below the Reload row; the list mounts it only after it scrolls into view.
        let useCurrent = form.buttons["Use current version for these inputs"]
        reveal(useCurrent, in: form)
        XCTAssertTrue(useCurrent.waitForExistence(timeout: shellTimeout)); useCurrent.tap()
        XCTAssertTrue(app.staticTexts["native.overview.trip.error"].waitForNonExistence(timeout: shellTimeout))
    }

    private func reveal(_ element: XCUIElement, in container: XCUIElement) {
        XCTAssertTrue(container.waitForExistence(timeout: shellTimeout))
        for _ in 0..<8 {
            if element.exists && element.isHittable { break }
            if element.exists && element.frame.midY < container.frame.midY {
                container.swipeDown()
            } else {
                container.swipeUp()
            }
        }
        XCTAssertTrue(element.exists && element.isHittable, "Recovery must use the visible native control.")
    }

    private func capture(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
}
