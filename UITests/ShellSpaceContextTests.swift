import UIKit
import XCTest

/// Exercises the real example ledger through both native root scroll containers.
@MainActor
final class ShellSpaceContextTests: XCTestCase {
    private let spaceName = "Personal"

    func testOverviewSpaceMenuCollapsesToPlainContextAndReturns() async {
        let app = launchExample()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        await assertContextRoundTrip(root: .overview, scroll: app.scrollViews["native.accounts"], in: app)
    }

    func testTransactionsSpaceMenuCollapsesToPlainContextAndReturns() async {
        let app = launchExample()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        recordApplicationState(app, stage: "before Transactions selection")
        selectShellRoot(.transactions, in: app)
        recordApplicationState(app, stage: "after Transactions selection")
        let records = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertTrue(records.firstMatch.waitForExistence(timeout: shellTimeout), "Use the accepted populated ledger.")
        await assertContextRoundTrip(
            root: .transactions, scroll: app.collectionViews["native.transactions.results"], in: app)
    }

    private func launchExample() -> XCUIApplication {
        launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
    }

    private func recordApplicationState(_ app: XCUIApplication, stage: String) {
        let attachment = XCTAttachment(string: "application state: \(app.state.rawValue)\n" + app.debugDescription)
        attachment.name = stage
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func assertContextRoundTrip(root: ShellRoot, scroll: XCUIElement, in app: XCUIApplication) async {
        XCTAssertTrue(scroll.waitForExistence(timeout: shellTimeout))
        let bar = app.navigationBars[root.titles[0]]
        XCTAssertTrue(bar.waitForExistence(timeout: shellTimeout))
        let menu = app.shellElement("shell.space.menu")
        let inlineNames = bar.staticTexts.matching(NSPredicate(format: "label == %@", spaceName))
        let ready = await waitForNativeAction(menu, in: app)
        XCTAssertTrue(ready)
        XCTAssertEqual(menu.label, "Space: " + spaceName)
        XCTAssertEqual(menu.elementType, .button)
        let pixelScale = app.screenshot().image.scale
        XCTAssertTrue(pixelScale.isFinite && pixelScale > 0)
        XCTAssertTrue(
            containsOnPixelGrid(viewport(scroll, in: app), menu.frame, scale: pixelScale),
            "The actual in-flow Menu must be fully visible.")
        XCTAssertEqual(contextNameCount(scroll, bar: bar, in: app), 1)
        XCTAssertEqual(inlineNames.count, 0, "Expanded chrome must not duplicate the space name.")
        let heightTolerance = 1 / pixelScale
        let expandedHeight = bar.frame.height
        capture(app, scroll: scroll, stage: "\(root) expanded space Menu")

        for _ in 0..<8 {
            if menuIsOutsideViewport(menu, scroll: scroll, in: app) { break }
            scroll.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(menuIsOutsideViewport(menu, scroll: scroll, in: app), "The real Menu must leave the viewport.")
        let inlineReady = await waitForContext {
            let name = inlineNames.firstMatch
            return name.exists && bar.frame.contains(name.frame) && app.windows.firstMatch.frame.contains(name.frame)
                && self.contextNameCount(scroll, bar: bar, in: app) == 1
        }
        capture(app, scroll: scroll, stage: "\(root) collapsed plain space context")
        XCTAssertTrue(inlineReady, "The native inline subtitle must show one complete plain space name.")
        XCTAssertTrue(menuIsOutsideViewport(menu, scroll: scroll, in: app))
        XCTAssertFalse(menu.exists && menu.isHittable, "Collapsed context must not retain an actionable space Menu.")
        XCTAssertEqual(bar.buttons.matching(NSPredicate(format: "label == %@", spaceName)).count, 0)

        let inlineHeight = bar.frame.height
        await assertExpandedSpaceMenu(
            root: root, scroll: scroll, expandedHeight: expandedHeight, pixelScale: pixelScale, in: app)
        assertPartialSpaceMenuRest(
            root: root, scroll: scroll, expandedHeight: expandedHeight,
            inlineHeight: inlineHeight, heightTolerance: heightTolerance, in: app)
        await assertCoveredSpaceMenuRest(root: root, scroll: scroll, pixelScale: pixelScale, in: app)
        await assertExpandedSpaceMenu(
            root: root, scroll: scroll, expandedHeight: expandedHeight, pixelScale: pixelScale, in: app)
        await assertOriginalMenuOpensSettings(menu, in: app)
    }

    private func assertExpandedSpaceMenu(
        root: ShellRoot, scroll: XCUIElement, expandedHeight: CGFloat, pixelScale: CGFloat, in app: XCUIApplication
    ) async {
        let bar = app.navigationBars[root.titles[0]]
        let menu = app.shellElement("shell.space.menu")
        let inlineNames = bar.staticTexts.matching(NSPredicate(format: "label == %@", spaceName))
        let heightTolerance = 1 / pixelScale
        for _ in 0..<8 {
            let hasExpandedHeight = bar.frame.height + heightTolerance >= expandedHeight
            let completeMenu =
                menu.exists && containsOnPixelGrid(viewport(scroll, in: app), menu.frame, scale: pixelScale)
            if completeMenu && hasExpandedHeight {
                break
            }
            scroll.swipeDown(velocity: .slow)
        }
        let expandedReady = await waitForContext {
            menu.exists && menu.isHittable
                && self.containsOnPixelGrid(self.viewport(scroll, in: app), menu.frame, scale: pixelScale)
                && bar.frame.height + heightTolerance >= expandedHeight && inlineNames.allElementsBoundByIndex.isEmpty
                && self.contextNameCount(scroll, bar: bar, in: app) == 1
        }
        capture(app, scroll: scroll, stage: "\(root) restored expanded space Menu")
        XCTAssertTrue(expandedReady, "Returning to the measured expanded chrome must restore exactly one Menu label.")
    }

    private func positionPartialSpaceMenu(
        _ menu: XCUIElement, root: ShellRoot, scroll: XCUIElement, inlineHeight: CGFloat, in app: XCUIApplication
    ) {
        // Position the real content from its measured geometry. Stop at the first partial rest;
        // never scroll past a failed context assertion to seek a passing state.
        for movement in 0..<8 {
            guard menu.exists else { break }
            let frame = menu.frame
            let visible = viewport(scroll, in: app)
            let intersection = frame.intersection(visible)
            if !intersection.isNull, intersection.height > 0, intersection.height < frame.height / 2 { break }
            guard frame.height > 0, frame.intersects(visible), visible.height > frame.height else { break }

            // A quarter of the Menu remains as the target pose, not a production visibility rule.
            // Include the previously measured expanded-to-inline chrome travel, then re-measure.
            let chromeTravel = max(0, app.navigationBars[root.titles[0]].frame.height - inlineHeight)
            let distance = chromeTravel + frame.maxY - visible.minY - frame.height / 4
            guard distance.isFinite, distance > 0, distance < visible.height / 2 else { break }
            let geometry = XCTAttachment(
                string: "movement: \(movement); menu: \(frame); viewport: \(visible); drag distance: \(distance)")
            geometry.name = "Partial space Menu positioning"
            geometry.lifetime = .keepAlways
            add(geometry)
            guard dragContent(root: root, scroll: scroll, distance: distance, in: app) else { return }
        }
    }

    private func assertPartialSpaceMenuRest(
        root: ShellRoot, scroll: XCUIElement, expandedHeight: CGFloat,
        inlineHeight: CGFloat, heightTolerance: CGFloat, in app: XCUIApplication
    ) {
        let menu = app.shellElement("shell.space.menu")
        let bar = app.navigationBars[root.titles[0]]
        positionPartialSpaceMenu(menu, root: root, scroll: scroll, inlineHeight: inlineHeight, in: app)
        capture(app, scroll: scroll, stage: "\(root) partially visible space Menu")
        guard menu.exists else {
            XCTFail("The bounded native drags must retain the Menu at a partial rest.")
            return
        }
        let frame = menu.frame
        let intersection = frame.intersection(viewport(scroll, in: app))
        XCTAssertFalse(intersection.isNull, "The Menu must still intersect the content viewport.")
        XCTAssertGreaterThan(intersection.height, 0)
        XCTAssertLessThan(intersection.height, frame.height / 2, "Less than half the actual Menu must remain visible.")
        let title = bar.staticTexts.matching(NSPredicate(format: "label == %@", root.titles[0])).firstMatch
        let add = bar.buttons["shell.toolbar.add"].firstMatch
        XCTAssertTrue(title.exists && add.exists)
        if title.exists, add.exists {
            XCTAssertGreaterThanOrEqual(title.frame.midY, add.frame.minY)
            XCTAssertLessThanOrEqual(title.frame.midY, add.frame.maxY, "The title must occupy the inline toolbar row.")
        }
        XCTAssertLessThan(bar.frame.height + heightTolerance, expandedHeight, "The native large title must collapse.")
        XCTAssertEqual(
            bar.frame.height, inlineHeight, accuracy: heightTolerance,
            "The partial rest must use the same measured native inline chrome.")
        XCTAssertEqual(
            bar.staticTexts.matching(NSPredicate(format: "label == %@", spaceName)).count, 0,
            "The inline space name must wait until the content Menu leaves the viewport completely.")
        XCTAssertEqual(contextNameCount(scroll, bar: bar, in: app), 1)
    }

    private func assertCoveredSpaceMenuRest(
        root: ShellRoot, scroll: XCUIElement, pixelScale: CGFloat, in app: XCUIApplication
    ) async {
        let menu = app.shellElement("shell.space.menu")
        let bar = app.navigationBars[root.titles[0]]
        var unconsumedDrag: CGFloat = 0
        for movement in 0..<4 {
            guard menu.exists else { break }
            let frame = menu.frame
            let occlusion = topChrome(in: app, navigation: bar)
            guard containsOnPixelGrid(app.windows.firstMatch.frame, occlusion, scale: pixelScale) else {
                XCTFail("The measured native top chrome must fit inside the actual window.")
                return
            }
            let coveredByNavigation = containsOnPixelGrid(occlusion, frame, scale: pixelScale)
            let leftViewport = menuIsOutsideViewport(menu, scroll: scroll, in: app)
            if coveredByNavigation && leftViewport {
                break
            }
            let distance = frame.midY - occlusion.midY + unconsumedDrag
            let visible = viewport(scroll, in: app)
            guard distance.isFinite, distance > 0, distance < visible.height / 2 else { break }
            let geometry = XCTAttachment(
                string: "movement: \(movement); menu: \(frame); navigation: \(bar.frame); "
                    + "native top chrome: \(occlusion); drag distance: \(distance)")
            geometry.name = "Covered space Menu positioning"
            geometry.lifetime = .keepAlways
            add(geometry)
            guard dragContent(root: root, scroll: scroll, distance: distance, in: app) else { break }
            guard menu.exists else { break }
            // Native pan recognition can consume the start of a drag. Compensate only
            // for the measured difference between this gesture and its actual content travel.
            unconsumedDrag = max(0, distance - (frame.minY - menu.frame.minY))
        }
        let inlineNames = bar.staticTexts.matching(NSPredicate(format: "label == %@", spaceName))
        let inlineReady = await waitForContext {
            inlineNames.count == 1 && bar.frame.contains(inlineNames.firstMatch.frame)
                && self.contextNameCount(scroll, bar: bar, in: app) == 1
        }
        capture(app, scroll: scroll, stage: "\(root) space Menu covered by navigation")
        XCTAssertTrue(menu.exists, "The covered Menu must remain in the native hierarchy.")
        if menu.exists {
            XCTAssertTrue(containsOnPixelGrid(app.windows.firstMatch.frame, menu.frame, scale: pixelScale))
            XCTAssertTrue(
                containsOnPixelGrid(topChrome(in: app, navigation: bar), menu.frame, scale: pixelScale),
                "Native top chrome must cover the whole Menu.")
            XCTAssertFalse(menu.isHittable, "A Menu covered by native navigation must not remain actionable.")
        }
        XCTAssertTrue(menuIsOutsideViewport(menu, scroll: scroll, in: app))
        XCTAssertTrue(inlineReady, "The fully covered Menu must yield one plain inline space name.")
        XCTAssertEqual(contextNameCount(scroll, bar: bar, in: app), 1)
        XCTAssertEqual(bar.buttons.matching(NSPredicate(format: "label == %@", spaceName)).count, 0)
    }

    private func topChrome(in app: XCUIApplication, navigation: XCUIElement) -> CGRect {
        let window = app.windows.firstMatch.frame, bar = navigation.frame
        // Native navigation chrome also occupies the status area above the navigation bar itself.
        return CGRect(x: bar.minX, y: window.minY, width: bar.width, height: bar.maxY - window.minY)
    }

    private func dragContent(
        root: ShellRoot, scroll: XCUIElement, distance: CGFloat, in app: XCUIApplication
    ) -> Bool {
        let visible = viewport(scroll, in: app)
        let start: XCUICoordinate
        if root == .overview {
            // The period label shares the row of the space Menu, which these drags move under the bar.
            // The hero of the cash flow block fills the first screen (Halo edition, `44865643`), so the scope
            // label is below it. The drag starts on a text of the block that is no part of the summary button
            // and that stays in the viewport after the drag.
            let summary = app.buttons["summary.difference"].firstMatch
            let button = summary.exists ? summary.frame : .null
            let texts = app.otherElements["native.overview.block.cashFlow"].staticTexts.allElementsBoundByIndex
            let text = texts.first {
                let frame = $0.frame
                return visible.contains(frame) && !button.intersects(frame) && frame.midY - distance > visible.minY
            }
            guard let text else {
                XCTFail("Start the native ScrollView drag on a visible noninteractive text of the cash flow block.")
                return false
            }
            start = text.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        } else {
            start = app.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: visible.midX - app.frame.minX, dy: visible.midY - app.frame.minY))
        }
        let target = start.withOffset(CGVector(dx: 0, dy: -distance))
        start.press(forDuration: 0.1, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.5)
        return true
    }

    private func assertOriginalMenuOpensSettings(_ menu: XCUIElement, in app: XCUIApplication) async {
        let ready = await waitForNativeAction(menu, in: app)
        XCTAssertTrue(ready)
        menu.tap()
        let settings = app.shellElement("shell.space.settings")
        XCTAssertTrue(settings.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(settings.label, "Settings")
        let popup = app.collectionViews.containing(.button, identifier: "shell.space.settings").firstMatch
        let selected = popup.buttons.matching(NSPredicate(format: "label == %@", spaceName)).firstMatch
        XCTAssertTrue(selected.exists)
        XCTAssertTrue(selected.isSelected)
        XCTAssertEqual(popup.cells.count, 2, "The original Menu must contain only the active space and Settings.")
        settings.tap()
        XCTAssertTrue(app.shellElement("native.settings.form").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("shell.settings.amounts").waitForExistence(timeout: shellTimeout))
        closeShellSheet(in: app)
        XCTAssertTrue(menu.waitForExistence(timeout: shellTimeout))
    }

    private func waitForContext(_ condition: @escaping @MainActor () -> Bool) async -> Bool {
        let predicate = NSPredicate { _, _ in MainActor.assumeIsolated { condition() } }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        return result == .completed
    }

    /// Compare layout edges on the actual capture grid, preserving native pixel visibility.
    private func containsOnPixelGrid(_ bounds: CGRect, _ frame: CGRect, scale: CGFloat) -> Bool {
        func pixels(_ value: CGRect) -> CGRect {
            let left = (value.minX * scale).rounded(), top = (value.minY * scale).rounded()
            let right = (value.maxX * scale).rounded(), bottom = (value.maxY * scale).rounded()
            return CGRect(x: left, y: top, width: right - left, height: bottom - top)
        }
        return pixels(bounds).contains(pixels(frame))
    }

    private func viewport(_ scroll: XCUIElement, in app: XCUIApplication) -> CGRect {
        let bounds = scroll.frame.intersection(app.windows.firstMatch.frame)
        guard let navigation = app.visibleNavigationBarBottom() else { return .null }
        let top = max(bounds.minY, navigation)
        let bottom = min(bounds.maxY, app.tabBars.allElementsBoundByIndex.map(\.frame.minY).min() ?? bounds.maxY)
        return CGRect(x: bounds.minX, y: top, width: bounds.width, height: max(0, bottom - top))
    }

    private func menuIsOutsideViewport(_ menu: XCUIElement, scroll: XCUIElement, in app: XCUIApplication) -> Bool {
        !menu.exists || !menu.frame.intersects(viewport(scroll, in: app))
    }

    /// The identified demo banner is separate content, not a second space-context label.
    private func contextNameCount(_ scroll: XCUIElement, bar: XCUIElement, in app: XCUIApplication) -> Int {
        let visible = viewport(scroll, in: app)
        let content = scroll.staticTexts.matching(
            NSPredicate(format: "label == %@ AND identifier != %@", spaceName, "native.overview.demo.label")
        ).allElementsBoundByIndex.filter { !$0.frame.isEmpty && $0.frame.intersects(visible) }
        let menus = scroll.buttons.matching(
            NSPredicate(format: "identifier == %@ AND label == %@", "shell.space.menu", "Space: " + spaceName)
        ).allElementsBoundByIndex.filter { !$0.frame.isEmpty && $0.frame.intersects(visible) }
        let menuTextCount = menus.reduce(0) { count, menu in
            let ownNames = menu.staticTexts.matching(NSPredicate(format: "label == %@", spaceName))
                .allElementsBoundByIndex
            XCTAssertLessThanOrEqual(ownNames.count, 1, "The native Menu must not duplicate its own space-name text.")
            return count + ownNames.filter { !$0.frame.isEmpty && $0.frame.intersects(visible) }.count
        }
        let inline = bar.staticTexts.matching(NSPredicate(format: "label == %@", spaceName))
            .allElementsBoundByIndex.filter { !$0.frame.isEmpty && bar.frame.contains($0.frame) }
        return menus.count + content.count - menuTextCount + inline.count
    }

    private func capture(_ app: XCUIApplication, scroll: XCUIElement, stage: String) {
        let menu = app.shellElement("shell.space.menu")
        let geometry = XCTAttachment(
            string: "scroll: \(scroll.frame); viewport: \(viewport(scroll, in: app)); "
                + "menu: \(menu.exists ? String(describing: menu.frame) : "absent"); "
                + "navigation: \(app.navigationBars.allElementsBoundByIndex.map(\.frame))\n" + app.debugDescription)
        geometry.name = stage + " geometry and hierarchy"; geometry.lifetime = .keepAlways; add(geometry)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = stage; screenshot.lifetime = .keepAlways; add(screenshot)
    }
}
