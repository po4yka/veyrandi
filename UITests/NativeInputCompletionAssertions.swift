import CoreGraphics
import Foundation
import XCTest

@MainActor
extension XCTestCase {
    func verifiedNativeInputDone(
        in app: XCUIApplication, identifier: String, capturingWindow: Bool, title: String = "Done"
    ) -> XCUIElement? {
        let buttons = app.buttons.matching(identifier: identifier)
        let done = buttons.firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(buttons.count, 1)
        let windows = app.windows.containing(.button, identifier: identifier)
        let bars = app.navigationBars.containing(.button, identifier: identifier)
        XCTAssertEqual(windows.count, 1); XCTAssertEqual(bars.count, 1)
        guard buttons.count == 1, windows.count == 1, bars.count == 1 else { return nil }
        let window = windows.firstMatch, bar = bars.firstMatch, keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.exists)
        guard keyboard.exists else { return nil }
        let frames = [window.frame, bar.frame, done.frame, keyboard.frame]
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let privateFieldsClear = window.secureTextFields.allElementsBoundByIndex.allSatisfy {
            !bar.frame.intersects($0.frame)
        }
        XCTAssertTrue(finite); XCTAssertTrue(privateFieldsClear)
        guard finite, privateFieldsClear else { return nil }
        let crop = XCTAttachment(screenshot: bar.screenshot())
        crop.name = identifier + " original focused Done bar"; crop.lifetime = .keepAlways; add(crop)
        if capturingWindow {
            let pixels = XCTAttachment(screenshot: window.screenshot())
            pixels.name = identifier + " original synthetic focused window"
            pixels.lifetime = .keepAlways; add(pixels)
        }
        let clear =
            window.frame.contains(done.frame) && bar.frame.contains(done.frame)
            && !keyboard.frame.intersects(done.frame)
        XCTAssertEqual(done.label, title)
        XCTAssertGreaterThanOrEqual(done.frame.width, 44); XCTAssertGreaterThanOrEqual(done.frame.height, 44)
        XCTAssertTrue(done.isEnabled); XCTAssertTrue(done.isHittable); XCTAssertTrue(clear)
        guard done.label == title, done.frame.width >= 44, done.frame.height >= 44,
            done.isEnabled, done.isHittable, clear
        else { return nil }
        return done
    }

    func completeSyntheticNativeInput(
        in app: XCUIApplication, identifier: String, title: String = "Done"
    ) async -> Bool {
        guard let done = verifiedNativeInputDone(in: app, identifier: identifier, capturingWindow: true, title: title)
        else {
            return false
        }
        done.tap()
        let dismissed = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated { !app.keyboards.firstMatch.exists && !done.exists }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [dismissed], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, "One Done must dismiss input without leaving the unfinished editor.")
        return result == .completed
    }
}

@MainActor
extension XCTestCase {
    func nativeInputSelectAll(in app: XCUIApplication, editorIsBound: () -> Bool) -> XCUIElement? {
        guard let pid = nativeInputSelectionPID(in: app), editorIsBound() else { return nil }
        let inline = app.menuItems["Select All"]
        let route: NativeInputSelectionRoute
        if inline.exists {
            route = .inline
        } else {
            guard let observed = revealNativeInputSelectionPage(in: app) else { return nil }
            route = observed
        }
        switch route {
        case .inline:
            let available = inline.waitForExistence(timeout: shellTimeout)
            XCTAssertTrue(available)
            guard available, nativeInputSelectionPIDMatches(pid, in: app), editorIsBound() else { return nil }
            return inlineNativeInputSelectAll(in: app)
        case .expanded:
            guard nativeInputSelectionPIDMatches(pid, in: app), editorIsBound() else { return nil }
            guard let target = expandedNativeInputSelectAll(in: app, pid: pid, editorIsBound: editorIsBound),
                nativeInputSelectionPIDMatches(pid, in: app), editorIsBound()
            else { return nil }
            return target
        }
    }

    private func nativeInputSelectionPIDMatches(_ pid: Int32, in app: XCUIApplication) -> Bool {
        let samePID = nativeInputSelectionPID(in: app) == pid
        XCTAssertTrue(samePID, "Native text selection must not move to a different AUT process.")
        return samePID
    }

    private func nativeInputSelectionPID(in app: XCUIApplication) -> Int32? {
        let header = String(app.debugDescription.prefix { $0 != "\n" })
        guard let marker = header.range(of: "pid: "),
            let pid = Int32(header[marker.upperBound...].prefix(while: \.isNumber)), pid > 0
        else {
            captureNativeInputSelectionPage(in: app, checkpoint: "PID binding", facts: "Missing positive AUT PID.")
            XCTFail("Native text selection must stay in its original positive AUT process.")
            return nil
        }
        return pid
    }

    private func inlineNativeInputSelectAll(in app: XCUIApplication) -> XCUIElement? {
        let label = NSPredicate(format: "label == %@", "Select All")
        let global = app.menuItems.matching(label)
        let windows = app.windows.containing(.menuItem, identifier: "Select All")
        guard global.count == 1, windows.count == 1 else {
            captureNativeInputSelectionPage(in: app, checkpoint: "Inline Select All", facts: "Ambiguous action/window.")
            XCTFail("The inline native Select All must remain unique in one app window.")
            return nil
        }
        let window = windows.firstMatch
        let owners = window.collectionViews.containing(.menuItem, identifier: "Select All")
            .allElementsBoundByIndex.filter { $0.children(matching: .menuItem).matching(label).count == 1 }
        guard owners.count == 1, app.keyboards.count == 1 else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Inline Select All", facts: "Ambiguous owner/keyboard.")
            XCTFail("One native CollectionView must directly own inline Select All above one keyboard.")
            return nil
        }
        let owner = owners[0], target = owner.children(matching: .menuItem).matching(label).firstMatch
        let frame = target.frame, keyboard = app.keyboards.firstMatch.frame
        let assistants = app.otherElements.matching(identifier: "SystemInputAssistantView")
            .allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty && $0.intersects(window.frame) }
        let frames = [window.frame, owner.frame, frame, keyboard] + assistants
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let clearBottom = min(keyboard.minY, assistants.map(\.minY).min() ?? keyboard.minY)
        let ready =
            finite && target.identifier == global.firstMatch.identifier && frame == global.firstMatch.frame
            && window.frame.contains(frame) && owner.frame.contains(frame) && keyboard.intersects(window.frame)
            && frame.maxY <= clearBottom && ShellFrameContainment.meetsMinimum(frame.width, 44)
            && ShellFrameContainment.meetsMinimum(frame.height, 44)
            && target.isEnabled && target.isHittable
        if !ready {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Inline Select All", facts: "frames: \(frames); complete bound action: \(ready)")
        }
        XCTAssertTrue(ready, "The complete inline Select All must be uniquely owned, clear, enabled and hittable.")
        return ready ? target : nil
    }

    private func expandedNativeInputSelectAll(
        in app: XCUIApplication, pid: Int32, editorIsBound: () -> Bool
    ) -> XCUIElement? {
        let appeared = app.buttons["Select All"].waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(appeared)
        guard appeared, var current = expandedNativeInputSelectionObservation(in: app) else { return nil }
        if !current.viewport.contains(current.targetFrame) {
            guard let plan = NativeInputSelectionPan.plan(target: current.targetFrame, viewport: current.viewport)
            else {
                XCTFail("One safe native popup pan must be possible before moving a clipped Select All.")
                return nil
            }
            let original = current
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Before one popup pan",
                facts: "popup: \(original.popupFrame); clear: \(original.viewport); target: \(original.targetFrame); "
                    + "start/end: \(plan.start)/\(plan.end)")
            let interactive = original.popup.isEnabled && original.popup.isHittable && original.target.isEnabled
            XCTAssertTrue(interactive, "The original native popup and enabled action must own the pan.")
            guard interactive, nativeInputSelectionPIDMatches(pid, in: app), editorIsBound() else { return nil }
            let origin = original.popup.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(
                CGVector(
                    dx: plan.start.x - original.popupFrame.minX,
                    dy: plan.start.y - original.popupFrame.minY))
            let end = origin.withOffset(
                CGVector(
                    dx: plan.end.x - original.popupFrame.minX,
                    dy: plan.end.y - original.popupFrame.minY))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
            captureNativeInputSelectionPage(in: app, checkpoint: "After one popup pan", facts: "One native popup pan.")
            guard nativeInputSelectionPIDMatches(pid, in: app), editorIsBound(),
                let after = expandedNativeInputSelectionObservation(in: app)
            else { return nil }
            let stable = after.matches(original)
            let travel = after.targetFrame.midY - original.targetFrame.midY
            let progress =
                travel.isFinite && travel * (plan.end.y - plan.start.y) > 0
                && abs(after.targetFrame.midY - after.viewport.midY)
                    < abs(original.targetFrame.midY - original.viewport.midY)
            XCTAssertTrue(stable && progress, "The same popup action must move toward its clear viewport center.")
            guard stable && progress else { return nil }
            current = after
        }
        XCTAssertTrue(current.ready, "The complete expanded Select All must remain inside its actual native popup.")
        return current.ready ? current.target : nil
    }

    private func expandedNativeInputSelectionObservation(in app: XCUIApplication) -> NativeInputSelectionObservation? {
        let exactLabel = NSPredicate(format: "label == %@", "Select All")
        let global = app.buttons.matching(exactLabel)
        let windows = app.windows.containing(.button, identifier: "Select All")
        guard global.count == 1, windows.count == 1 else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Expanded Select All", facts: "Ambiguous action/window.")
            XCTFail("The expanded Select All Button must belong to one native app window.")
            return nil
        }
        let window = windows.firstMatch
        let collections = window.collectionViews.containing(.button, identifier: "Select All")
        let windowButtons = window.buttons.matching(exactLabel), keyboards = app.keyboards
        guard collections.count == 1, windowButtons.count == 1, keyboards.count == 1 else {
            XCTFail("One expanded CollectionView must own the exact action above one native keyboard.")
            return nil
        }
        let collection = collections.firstMatch, owned = collection.buttons.matching(exactLabel)
        let parentCandidates = window.otherElements.containing(.button, identifier: "Select All")
            .allElementsBoundByIndex
        let parents = parentCandidates.filter {
            let children = $0.children(matching: .collectionView).containing(.button, identifier: "Select All")
            return children.count == 1 && children.firstMatch.frame == collection.frame
                && children.firstMatch.identifier == collection.identifier
        }
        guard owned.count == 1, parents.count == 1 else {
            XCTFail("One direct native Other must own the unique expanded collection and Select All.")
            return nil
        }
        let target = owned.firstMatch, popup = parents[0]
        let frame = target.frame, windowFrame = window.frame, popupFrame = popup.frame
        let assistants = app.otherElements.matching(identifier: "SystemInputAssistantView")
            .allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty && $0.intersects(windowFrame) }
        let keyboard = keyboards.firstMatch.frame
        let frames = [windowFrame, collection.frame, popupFrame, frame, keyboard] + assistants
        let finite = frames.allSatisfy(NativeInputSelectionPan.valid)
        guard finite else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Expanded Select All", facts: "Invalid raw or derived geometry: \(frames)")
            XCTFail("Every expanded selection frame must have positive raw size and finite physical edges.")
            return nil
        }
        let sameAction =
            global.firstMatch.frame == frame && windowButtons.firstMatch.frame == frame
            && global.firstMatch.identifier == target.identifier
            && windowButtons.firstMatch.identifier == target.identifier
        let clearBottom = min(keyboard.minY, assistants.map(\.minY).min() ?? keyboard.minY)
        let clipped = popupFrame.intersection(windowFrame)
        let viewport = CGRect(
            x: clipped.minX, y: clipped.minY, width: clipped.width,
            height: min(clipped.maxY, clearBottom) - clipped.minY)
        let measurable =
            finite && sameAction && collection.frame.contains(frame) && keyboard.intersects(windowFrame)
            && NativeInputSelectionPan.valid(viewport) && frame.width >= 44 && frame.height >= 44
        if !measurable {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Expanded Select All",
                facts: "global/window/collection/owned/keyboard/direct parent: "
                    + "\(global.count)/\(windowButtons.count)/\(collections.count)/\(owned.count)/"
                    + "\(keyboards.count)/\(parents.count); "
                    + "window/collection/popup/action/keyboard/assistants: \(frames); "
                    + "actual clear viewport: \(viewport); "
                    + "same action/measurable: \(sameAction)/\(measurable)")
        }
        XCTAssertTrue(measurable, "The unique expanded native action must have valid complete measurable geometry.")
        guard measurable else { return nil }
        let ready =
            windowFrame.contains(frame) && collection.frame.contains(frame) && popupFrame.contains(frame)
            && viewport.contains(frame) && frame.maxY <= clearBottom && target.isEnabled && target.isHittable
        return NativeInputSelectionObservation(
            popup: popup, target: target, windowFrame: windowFrame, collectionFrame: collection.frame,
            popupFrame: popupFrame, targetFrame: frame, keyboardFrame: keyboard, assistants: assistants,
            viewport: viewport,
            identities: [
                window.identifier, window.label, collection.identifier, collection.label,
                popup.identifier, popup.label, target.identifier, target.label,
            ], ready: ready)
    }

    private enum NativeInputSelectionRoute {
        case inline
        case expanded
    }

    private func revealNativeInputSelectionPage(in app: XCUIApplication) -> NativeInputSelectionRoute? {
        if app.menuItems["Select All"].exists { return .inline }
        let nextLabel = NSPredicate(format: "label == %@", "Next Page")
        let globalNext = app.buttons.matching(nextLabel)
        let globalNextCount = globalNext.count
        let windows = app.windows.containing(.button, identifier: "Next Page")
        let windowCount = windows.count
        guard windowCount == 1, globalNextCount == 1 else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Before Next Page",
                facts: "menu window/global Next counts: \(windowCount)/\(globalNextCount)")
            XCTFail("The native input edit menu must belong to one app window.")
            return nil
        }
        let window = windows.firstMatch
        let owners = window.otherElements.containing(.button, identifier: "Next Page").allElementsBoundByIndex.filter {
            $0.descendants(matching: .menuItem).count >= 1
                && $0.children(matching: .button).matching(nextLabel).count == 1
        }
        guard owners.count == 1 else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Before Next Page", facts: "menu owner count: \(owners.count)")
            XCTFail("One native edit-menu Other must own MenuItems and a direct-child Next Page Button.")
            return nil
        }
        let owner = owners[0]
        let next = owner.children(matching: .button).matching(nextLabel)
        let menuItemCount = owner.descendants(matching: .menuItem).count
        let nextCount = next.count
        let windowFrame = window.frame, ownerFrame = owner.frame
        let nextFrame = nextCount == 1 ? next.firstMatch.frame : .null
        let samePager =
            nextCount == 1 && globalNextCount == 1 && globalNext.firstMatch.frame == nextFrame
            && globalNext.firstMatch.identifier == next.firstMatch.identifier
        let ownerEnabled = owner.isEnabled, ownerHittable = owner.isHittable
        let nextEnabled = nextCount == 1 && next.firstMatch.isEnabled
        let nextHittable = nextCount == 1 && next.firstMatch.isHittable
        let keyboards = app.keyboards
        let keyboard = keyboards.count == 1 ? keyboards.firstMatch.frame : .null
        let assistants = app.otherElements.matching(identifier: "SystemInputAssistantView")
            .allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty && $0.intersects(windowFrame) }
        let frames = [windowFrame, ownerFrame, nextFrame, keyboard] + assistants
        let clearBottom = min(keyboard.minY, assistants.map(\.minY).min() ?? keyboard.minY)
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let ready =
            menuItemCount >= 1 && nextCount == 1 && samePager && finite
            && windowFrame.contains(ownerFrame) && windowFrame.contains(nextFrame) && ownerFrame.contains(nextFrame)
            && ownerFrame.width >= 44 && ownerFrame.height >= 44 && nextFrame.width >= 44 && nextFrame.height >= 44
            && keyboards.count == 1 && keyboard.intersects(windowFrame) && ownerFrame.maxY <= clearBottom
            && ownerEnabled && ownerHittable && nextEnabled && nextHittable
        if !ready {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Before Next Page",
                facts: "window/owner/MenuItem/Next/global Next counts: "
                    + "\(windowCount)/\(owners.count)/\(menuItemCount)/\(nextCount)/\(globalNextCount); "
                    + "same pager: \(samePager); "
                    + "window/owner/Next frames: \(frames); owner enabled/hittable: \(ownerEnabled)/\(ownerHittable); "
                    + "Next enabled/hittable: \(nextEnabled)/\(nextHittable)")
        }
        XCTAssertTrue(
            ready, "The complete owned native edit-menu pager must be enabled, hittable and at least44points.")
        guard ready else { return nil }
        next.firstMatch.tap()
        return .expanded
    }

    func captureNativeInputSelectionPage(in app: XCUIApplication, checkpoint: String, facts: String) {
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Original native input selection page · " + checkpoint
        pixels.lifetime = .keepAlways; add(pixels)
        let tree = XCTAttachment(string: facts + "\n\n" + app.debugDescription)
        tree.name = "Original native input selection page full AX · " + checkpoint
        tree.lifetime = .keepAlways; add(tree)
    }

}

@MainActor
private struct NativeInputSelectionObservation {
    let popup: XCUIElement
    let target: XCUIElement
    let windowFrame: CGRect
    let collectionFrame: CGRect
    let popupFrame: CGRect
    let targetFrame: CGRect
    let keyboardFrame: CGRect
    let assistants: [CGRect]
    let viewport: CGRect
    let identities: [String]
    let ready: Bool

    func matches(_ original: Self) -> Bool {
        identities == original.identities && windowFrame == original.windowFrame
            && ShellFrameContainment.equivalentSize(collectionFrame.size, original.collectionFrame.size)
            && collectionFrame.minX == original.collectionFrame.minX && popupFrame == original.popupFrame
            && ShellFrameContainment.equivalentSize(targetFrame.size, original.targetFrame.size)
            && targetFrame.minX == original.targetFrame.minX
            && keyboardFrame == original.keyboardFrame && assistants == original.assistants
            && viewport == original.viewport
    }
}

private enum NativeInputSelectionPan {
    struct Plan {
        let start: CGPoint
        let end: CGPoint
    }

    static func valid(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.origin.x.isFinite && frame.origin.y.isFinite
            && frame.size.width.isFinite && frame.size.height.isFinite && frame.size.width > 0 && frame.size.height > 0
            && [frame.minX, frame.maxX, frame.minY, frame.maxY].allSatisfy(\.isFinite)
    }

    static func plan(target: CGRect, viewport: CGRect) -> Plan? {
        guard valid(target), valid(viewport), target.width <= viewport.width, target.height <= viewport.height,
            target.minX >= viewport.minX, target.maxX <= viewport.maxX, !viewport.contains(target),
            [
                target.minX, target.maxX, target.minY, target.maxY,
                viewport.minX, viewport.maxX, viewport.minY, viewport.maxY,
            ].allSatisfy(\.isFinite)
        else { return nil }
        let desired = viewport.midY - target.midY, span = viewport.height - 88
        guard desired.isFinite, desired != 0, span.isFinite, span >= 44 else { return nil }
        let travel = min(abs(desired), span) * (desired > 0 ? 1 : -1)
        guard abs(travel) >= 44 else { return nil }
        let start = CGPoint(x: viewport.midX, y: viewport.midY - travel / 2)
        let end = CGPoint(x: viewport.midX, y: viewport.midY + travel / 2)
        let interior = viewport.insetBy(dx: 0, dy: 44)
        guard start.x.isFinite, start.y.isFinite, end.x.isFinite, end.y.isFinite,
            viewport.contains(start), viewport.contains(end),
            start.y >= interior.minY, start.y <= interior.maxY, end.y >= interior.minY, end.y <= interior.maxY
        else { return nil }
        return Plan(start: start, end: end)
    }
}

@MainActor
extension NativeInvestmentOpeningTests {
    func testPopupSelectionPanUsesObservedClippedTarget() throws {
        let viewport = CGRect(x: 16, y: 208.66666666666674, width: 370, height: 356.33333333333326)
        let target = CGRect(x: 16, y: 470.66666666666674, width: 370, height: 126)
        let plan = try XCTUnwrap(NativeInputSelectionPan.plan(target: target, viewport: viewport))
        XCTAssertTrue(viewport.contains(plan.start)); XCTAssertTrue(viewport.contains(plan.end))
        XCTAssertGreaterThanOrEqual(plan.start.y, viewport.minY + 44)
        XCTAssertLessThanOrEqual(plan.start.y, viewport.maxY - 44)
        XCTAssertGreaterThanOrEqual(plan.end.y, viewport.minY + 44)
        XCTAssertLessThanOrEqual(plan.end.y, viewport.maxY - 44)
        XCTAssertLessThan(plan.end.y, plan.start.y)
        let translated = target.offsetBy(dx: 0, dy: plan.end.y - plan.start.y)
        XCTAssertTrue(viewport.contains(translated))
        XCTAssertEqual(translated.midY, viewport.midY)
    }

    func testPopupSelectionPanHandlesAboveAndBoundsItsSpan() throws {
        let viewport = CGRect(x: 16, y: 200, width: 370, height: 360)
        let above = CGRect(x: 16, y: 150, width: 370, height: 126)
        let plan = try XCTUnwrap(NativeInputSelectionPan.plan(target: above, viewport: viewport))
        XCTAssertGreaterThan(plan.end.y, plan.start.y)
        XCTAssertTrue(viewport.contains(above.offsetBy(dx: 0, dy: plan.end.y - plan.start.y)))
        let distant = CGRect(x: 16, y: 1200, width: 370, height: 126)
        let bounded = try XCTUnwrap(NativeInputSelectionPan.plan(target: distant, viewport: viewport))
        XCTAssertEqual(abs(bounded.end.y - bounded.start.y), viewport.height - 88)
    }

    func testPopupSelectionPanRejectsVisibleOversizedAndUnsafeTargets() {
        let viewport = CGRect(x: 16, y: 200, width: 370, height: 360)
        XCTAssertNil(
            NativeInputSelectionPan.plan(target: CGRect(x: 16, y: 300, width: 370, height: 126), viewport: viewport))
        XCTAssertNil(
            NativeInputSelectionPan.plan(target: CGRect(x: 16, y: 470, width: 370, height: 361), viewport: viewport))
        XCTAssertNil(
            NativeInputSelectionPan.plan(target: CGRect(x: 15, y: 470, width: 370, height: 126), viewport: viewport))
        XCTAssertNil(
            NativeInputSelectionPan.plan(
                target: CGRect(x: 16, y: 201, width: 370, height: 126),
                viewport: CGRect(x: 16, y: 200, width: 370, height: 126)))
    }

    func testPopupSelectionPanRejectsInvalidRawGeometry() {
        let target = CGRect(x: 16, y: 470, width: 370, height: 126)
        for bad in [
            CGRect.null, .infinite, CGRect(x: 16, y: 200, width: -370, height: 360),
            CGRect(x: 16, y: 200, width: 370, height: 0), CGRect(x: CGFloat.nan, y: 200, width: 370, height: 360),
            CGRect(x: CGFloat.greatestFiniteMagnitude, y: 200, width: CGFloat.greatestFiniteMagnitude, height: 360),
        ] {
            XCTAssertNil(NativeInputSelectionPan.plan(target: target, viewport: bad))
            XCTAssertNil(NativeInputSelectionPan.plan(target: bad, viewport: target))
        }
    }
}
