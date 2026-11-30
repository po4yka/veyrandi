import XCTest

@MainActor
enum ShellMenuControls {
    struct Origin {
        let controls: [CGRect]
        let state: ShellScreenState
    }

    static var origin: Origin?
}

@MainActor
struct ShellScreenState: CustomStringConvertible {
    let sheets: Int
    let backButtons: Int
    let collections: Int?

    init(sheets: Int, backButtons: Int, collections: Int?) {
        self.sheets = sheets; self.backButtons = backButtons; self.collections = collections
    }

    init(_ app: XCUIApplication) {
        sheets = ["shell.sheet.close", "native.settings.form"]
            .map { app.descendants(matching: .any).matching(identifier: $0).count }.reduce(0, +)
        backButtons = app.navigationBars.buttons.matching(identifier: "BackButton").count
        collections = app.collectionViews.count
    }

    func opened(beyond expected: Self) -> Bool {
        sheets > expected.sheets || backButtons > expected.backButtons
            || (expected.collections.map { (collections ?? 0) > $0 } ?? false)
    }

    var description: String { "sheets \(sheets), back buttons \(backButtons), collections \(collections ?? -1)" }
}

@MainActor
extension XCTestCase {
    func openShellMoreMenu(root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        let more = app.shellElement("shell.toolbar.more")
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout), "More must exist on \(root).")
        recordShellMenuOrigin(in: app)
        more.tap()
        let item = app.shellElement("shell.more.amounts")
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout), "The More menu must open on \(root).")
        return item
    }

    func recordShellMenuOrigin(in app: XCUIApplication) {
        ShellMenuControls.origin = .init(
            controls: tappableFrames(outside: .null, in: app), state: ShellScreenState(app))
    }

    func dismissShellMenu(_ item: XCUIElement, root: ShellRoot, in app: XCUIApplication) {
        let origin = ShellMenuControls.origin
        ShellMenuControls.origin = nil
        guard let popup = nativeMenuPopup(containing: item, root: root, in: app) else { return }
        let window = app.windows.firstMatch
        let bars = window.navigationBars.matching(NSPredicate(format: "identifier IN %@", root.titles))
        let controls = (tappableFrames(outside: popup.viewport, in: app) + (origin?.controls ?? []))
            .filter { !popup.viewport.contains($0) }
        let bar = bars.firstMatch.frame
        let inBar =
            origin == nil
            ? nil
            : ShellMenuGeometry.outsideTarget(window: bar, navigation: bar, popup: popup.viewport, avoiding: controls)
        guard bars.count == 1,
            let target = inBar
                ?? ShellMenuGeometry.outsideTarget(
                    window: window.frame, navigation: bar, popup: popup.viewport, avoiding: controls)
        else {
            XCTFail(
                "One native root bar in the window and an outside dismissal region without a control below its top "
                    + "must exist. window: \(window.frame); viewport: \(popup.viewport); "
                    + "bars: \(app.navigationBarFacts); controls: \(controls)")
            return
        }
        let geometry = XCTAttachment(
            string:
                "root: \(root); window: \(window.frame); root bar: \(bars.firstMatch.frame); "
                + "popup content: \(popup.element.frame); "
                + "viewport: \(popup.viewport); item: \(item.frame); "
                + "outside target: \(target); recorded origin: \(origin != nil); avoided controls: \(controls)\n"
                + popup.element.debugDescription)
        geometry.name = "Measured native menu outside dismissal geometry"
        geometry.lifetime = .keepAlways; add(geometry)
        let original = XCTAttachment(screenshot: app.screenshot())
        original.name = "Native popup before one measured outside dismissal"
        original.lifetime = .keepAlways; add(original)
        window.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: target.midX - window.frame.minX, dy: target.midY - window.frame.minY)
        ).tap()
        let observation = ShellMenuClosureObservation()
        let closed = observation.waitForClosure(item: item, popup: popup.element, timeout: shellTimeout)
        let trace = XCTAttachment(string: "closed: \(closed)\n" + observation.report)
        trace.name = "Original native menu closure observations"
        trace.lifetime = .keepAlways; add(trace)
        if !closed {
            let hierarchy = XCTAttachment(string: "Post-wait diagnostic only\n" + app.debugDescription)
            hierarchy.name = "Native menu state after original closure timeout"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            pixels.name = "Native menu screen after original closure timeout"
            pixels.lifetime = .keepAlways; add(pixels)
        }
        XCTAssertTrue(closed, "The original popup and item must close on \(root).")
        let expected = origin?.state ?? ShellScreenState(sheets: 0, backButtons: 0, collections: nil)
        let changed = pollUntil(timeout: 1.5) { ShellScreenState(app).opened(beyond: expected) }
        let after = ShellScreenState(app)
        let outcome = XCTAttachment(
            string: "expected: \(expected); after: \(after)\n" + app.debugDescription)
        outcome.name = "Native menu dismissal preserves the original sheet state"
        outcome.lifetime = .keepAlways; add(outcome)
        XCTAssertEqual(
            changed, .timedOut,
            "Outside dismissal must not open a sheet, a page, or another menu: expected \(expected); after \(after).")
        XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Dismissal must keep the selected root.")
        XCTAssertTrue(app.shellElement(root.containerIdentifier).exists)
    }

    func tappableFrames(outside popup: CGRect, in app: XCUIApplication) -> [CGRect] {
        let types: Set<XCUIElement.ElementType> = [
            .button, .cell, .link, .textField, .secureTextField, .searchField, .textView, .switch, .toggle, .slider,
            .stepper, .segmentedControl, .picker, .menuItem, .tab,
        ]
        let marks: Set<String> = ["native.analytics.spectrum", "native.planning.lead.reserve"]
        guard let tree = try? app.snapshot() else { return [] }
        return tree.allDescendants.filter { types.contains($0.elementType) || marks.contains($0.identifier) }
            .map(\.frame)
            .filter { !$0.isEmpty && (popup.isNull || !popup.contains($0)) }
    }

    private func nativeMenuPopup(
        containing item: XCUIElement, root: ShellRoot, in app: XCUIApplication
    ) -> (element: XCUIElement, viewport: CGRect)? {
        guard let actual = try? item.snapshot(), let tree = try? app.snapshot(), !actual.identifier.isEmpty else {
            XCTFail("The original menu item needs an actual identified native snapshot.")
            return nil
        }
        let matches: (any XCUIElementSnapshot) -> Bool = {
            $0.identifier == actual.identifier && $0.elementType == actual.elementType && $0.frame == actual.frame
        }
        let chain = tree.chain(toFirst: matches)
        guard tree.allDescendants.filter(matches).count == 1,
            let ownerIndex = chain.lastIndex(where: { $0.elementType == .collectionView })
        else {
            XCTFail("The original item needs one unambiguous native popup collection.")
            return nil
        }
        let owner = chain[ownerIndex]
        guard owner.identifier != root.containerIdentifier,
            let viewport = chain[..<ownerIndex].last(where: { $0.elementType == .other })?.frame,
            !viewport.isNull, !viewport.isInfinite, !viewport.isEmpty,
            owner.frame.contains(viewport), viewport.contains(actual.frame)
        else {
            XCTFail("The original item needs one unambiguous native popup owner distinct from the root List.")
            return nil
        }
        var evaluated: [(identifier: String, frame: CGRect?, matched: Bool)] = []
        let candidates = app.collectionViews.containing(.any, identifier: actual.identifier)
            .allElementsBoundByAccessibilityElement
            .filter { candidate in
                let identifier = candidate.identifier
                guard identifier == owner.identifier else {
                    evaluated.append((identifier, nil, false))
                    return false
                }
                let frame = candidate.frame
                let matched = ShellFrameContainment.equivalentFrame(frame, owner.frame)
                evaluated.append((identifier, frame, matched))
                return matched
            }
        guard candidates.count == 1 else {
            let originalChain = chain.enumerated().map { index, snapshot in
                "\(index): type=\(snapshot.elementType.rawValue); identifier=\(snapshot.identifier); "
                    + "frame=\(snapshot.frame)"
            }.joined(separator: "\n")
            let liveValues = evaluated.enumerated().map { index, value in
                let frame = value.frame.map(String.init(describing:)) ?? "not read: identifier mismatch"
                return "\(index): identifier=\(value.identifier); frame=\(frame); matched=\(value.matched)"
            }.joined(separator: "\n")
            let facts = XCTAttachment(
                string:
                    "Original item snapshot: type=\(actual.elementType.rawValue); identifier=\(actual.identifier); "
                    + "frame=\(actual.frame)\n"
                    + "Original app-snapshot owner index: \(ownerIndex); closest Other viewport: \(viewport)\n"
                    + "Original app-snapshot chain:\n\(originalChain)\n"
                    + "Original live filter: evaluated=\(evaluated.count); matched=\(candidates.count)\n\(liveValues)")
            facts.name = "Original native menu owner binding scalar observations"
            facts.lifetime = .keepAlways; add(facts)
            let hierarchy = XCTAttachment(
                string: "After original owner-binding failure decision only\n" + app.debugDescription)
            hierarchy.name = "Native menu AX after original owner-binding failure"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            pixels.name = "Native menu screen after original owner-binding failure"
            pixels.lifetime = .keepAlways; add(pixels)
            XCTFail("The observed closest popup owner must resolve to one actual native collection.")
            return nil
        }
        return (candidates[0], viewport)
    }

    func chooseShellMenuItem(_ item: XCUIElement, root: ShellRoot) {
        item.tap()
        XCTAssertTrue(
            item.waitForNonExistence(timeout: shellTimeout), "Choosing the item must close the menu on \(root).")
    }
}
