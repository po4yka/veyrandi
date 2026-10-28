import CoreGraphics
import Foundation
import XCTest

@MainActor
extension XCTestCase {
    func verifiedNativeInputDone(
        in app: XCUIApplication, identifier: String, capturingWindow: Bool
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
        XCTAssertEqual(done.label, "Done")
        XCTAssertGreaterThanOrEqual(done.frame.width, 44); XCTAssertGreaterThanOrEqual(done.frame.height, 44)
        XCTAssertTrue(done.isEnabled); XCTAssertTrue(done.isHittable); XCTAssertTrue(clear)
        guard done.label == "Done", done.frame.width >= 44, done.frame.height >= 44,
            done.isEnabled, done.isHittable, clear
        else { return nil }
        return done
    }

    func completeSyntheticNativeInput(in app: XCUIApplication, identifier: String) async -> Bool {
        guard let done = verifiedNativeInputDone(in: app, identifier: identifier, capturingWindow: true) else {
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
            return expandedNativeInputSelectAll(in: app)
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
            && frame.maxY <= clearBottom && frame.width >= 44 && frame.height >= 44
            && target.isEnabled && target.isHittable
        captureNativeInputSelectionPage(
            in: app, checkpoint: "Inline Select All", facts: "frames: \(frames); complete bound action: \(ready)")
        XCTAssertTrue(ready, "The complete inline Select All must be uniquely owned, clear, enabled and hittable.")
        return ready ? target : nil
    }

    private func expandedNativeInputSelectAll(in app: XCUIApplication) -> XCUIElement? {
        let exactLabel = NSPredicate(format: "label == %@", "Select All")
        let global = app.buttons.matching(exactLabel)
        let appeared = global.firstMatch.waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(appeared)
        let windows = app.windows.containing(.button, identifier: "Select All")
        guard appeared, global.count == 1, windows.count == 1 else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Expanded Select All",
                facts: "appeared/global Button/window counts: \(appeared)/\(global.count)/\(windows.count)")
            XCTFail("The expanded Select All Button must belong to one native app window.")
            return nil
        }
        let window = windows.firstMatch
        let collections = window.collectionViews.containing(.button, identifier: "Select All")
        let windowButtons = window.buttons.matching(exactLabel)
        let keyboards = app.keyboards
        guard collections.count == 1, windowButtons.count == 1, keyboards.count == 1 else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Expanded Select All",
                facts: "CollectionView/window Button/keyboard counts: "
                    + "\(collections.count)/\(windowButtons.count)/\(keyboards.count)")
            XCTFail("One expanded CollectionView must own the exact action above one native keyboard.")
            return nil
        }
        let collection = collections.firstMatch, owned = collection.buttons.matching(exactLabel)
        guard owned.count == 1 else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Expanded Select All", facts: "owned Button count: \(owned.count)")
            XCTFail("The expanded collection must own exactly one Select All Button.")
            return nil
        }
        let target = owned.firstMatch, frame = target.frame, windowFrame = window.frame
        let assistants = app.otherElements.matching(identifier: "SystemInputAssistantView")
            .allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty && $0.intersects(windowFrame) }
        let keyboard = keyboards.firstMatch.frame
        let frames = [windowFrame, collection.frame, frame, keyboard] + assistants
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let sameAction =
            global.firstMatch.frame == frame && windowButtons.firstMatch.frame == frame
            && global.firstMatch.identifier == target.identifier
            && windowButtons.firstMatch.identifier == target.identifier
        let clearBottom = min(keyboard.minY, assistants.map(\.minY).min() ?? keyboard.minY)
        let ready =
            finite && sameAction && windowFrame.contains(frame) && collection.frame.contains(frame)
            && keyboard.intersects(windowFrame) && frame.maxY <= clearBottom
            && frame.width >= 44 && frame.height >= 44 && target.isEnabled && target.isHittable
        captureNativeInputSelectionPage(
            in: app, checkpoint: "Expanded Select All",
            facts: "global/window/collection/owned/keyboard counts: "
                + "\(global.count)/\(windowButtons.count)/\(collections.count)/\(owned.count)/\(keyboards.count); "
                + "same action: \(sameAction); window/collection/Button/keyboard/assistants: \(frames); "
                + "complete above clear bottom: \(ready)/\(clearBottom)")
        XCTAssertTrue(ready, "The complete unique expanded Select All must be enabled, hittable and at least44points.")
        return ready ? target : nil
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
        captureNativeInputSelectionPage(
            in: app, checkpoint: "Before Next Page",
            facts: "window/owner/MenuItem/Next/global Next counts: "
                + "\(windowCount)/\(owners.count)/\(menuItemCount)/\(nextCount)/\(globalNextCount); "
                + "same pager: \(samePager); "
                + "window/owner/Next frames: \(frames); owner enabled/hittable: \(ownerEnabled)/\(ownerHittable); "
                + "Next enabled/hittable: \(nextEnabled)/\(nextHittable)")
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
        XCTAssertTrue(
            ready, "The complete owned native edit-menu pager must be enabled, hittable and at least44points.")
        guard ready else { return nil }
        next.firstMatch.tap()
        captureNativeInputSelectionPage(
            in: app, checkpoint: "After one Next Page", facts: "One native Next Page tap completed.")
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
