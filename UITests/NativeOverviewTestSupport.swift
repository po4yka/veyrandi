import UIKit
import Vision
import XCTest

@MainActor
extension NativeOverviewTests {
    func verifyTripLinkedRecordAmountPixels(in app: XCUIApplication) {
        // A record row shows a signed amount (`270bd2bb`).
        let pickerID = "native.overview.trip.links", title = "Link existing records", expected = "+€2,200.00"
        let windows = app.windows.containing(.collectionView, identifier: pickerID)
            .containing(.navigationBar, identifier: title)
        XCTAssertEqual(windows.count, 1, "One native window must own the original picker and its navigation bar.")
        guard windows.count == 1 else { return }
        let window = windows.firstMatch
        let pickers = window.collectionViews.matching(identifier: pickerID)
        let bars = window.navigationBars.matching(identifier: title)
        XCTAssertEqual(pickers.count, 1)
        XCTAssertEqual(bars.count, 1)
        guard pickers.count == 1, bars.count == 1 else { return }
        let picker = pickers.firstMatch, bar = bars.firstMatch
        let rows = picker.switches.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND label CONTAINS %@ AND label CONTAINS %@",
                "native.overview.trip.link.", "Income", expected))
        XCTAssertEqual(rows.count, 1, "The original demo income must identify one native record switch.")
        guard rows.count == 1 else { return }
        let row = rows.firstMatch
        guard revealTripLinkedRecord(row, in: app) else { return }
        let cells = picker.cells.containing(.switch, identifier: row.identifier)
        XCTAssertEqual(cells.count, 1, "The same native switch must belong to one visible record cell.")
        guard cells.count == 1 else { return }
        let owner = cells.firstMatch
        XCTAssertTrue(row.isEnabled && row.isHittable)
        XCTAssertGreaterThanOrEqual(row.frame.width, 44)
        XCTAssertGreaterThanOrEqual(row.frame.height, 44)
        XCTAssertTrue(owner.frame.contains(row.frame))
        XCTAssertTrue(picker.frame.contains(owner.frame))
        XCTAssertTrue(window.frame.contains(picker.frame) && window.frame.contains(bar.frame))
        XCTAssertTrue(window.frame.contains(owner.frame), "The complete record must be inside its native window.")
        XCTAssertGreaterThanOrEqual(owner.frame.minY, bar.frame.maxY)
        guard row.isEnabled, row.isHittable, row.frame.width >= 44, row.frame.height >= 44,
            owner.frame.contains(row.frame), picker.frame.contains(owner.frame),
            window.frame.contains(picker.frame), window.frame.contains(bar.frame),
            window.frame.contains(owner.frame), owner.frame.minY >= bar.frame.maxY
        else { return }
        let original = owner.screenshot()
        let pixels = XCTAttachment(screenshot: original)
        pixels.name = "Original largest Trip record exact single-line amount"
        pixels.lifetime = .keepAlways; add(pixels)
        do {
            let image = try XCTUnwrap(original.image.cgImage)
            _ = try NativeExactValuePixels.exactValue(expected, in: image)
        } catch {
            XCTFail("The complete original amount must occur on one recognized text line: \(error)")
        }
        do {
            try app.performAccessibilityAudit(for: [
                .elementDetection, .hitRegion, .sufficientElementDescription, .trait,
            ])
        } catch {
            XCTFail("The largest linked-record picker must pass the original semantic audit: \(error)")
        }
    }

    func verifyFilledWorkPurpose(_ purpose: String, field: String, editor: String, in app: XCUIApplication) {
        let windows = app.windows.containing(.collectionView, identifier: editor)
            .containing(.button, identifier: "native.overview.insight.save")
        XCTAssertEqual(windows.count, 1, "The filled Work editor must have one native window.")
        XCTAssertFalse(app.keyboards.firstMatch.exists, "Readback must keep the original keyboard-free state.")
        guard windows.count == 1, !app.keyboards.firstMatch.exists else { return }
        let window = windows.firstMatch
        let forms = window.collectionViews.matching(identifier: editor)
        let bars = window.navigationBars.containing(.button, identifier: "native.overview.insight.save")
        XCTAssertEqual(forms.count, 1)
        XCTAssertEqual(bars.count, 1)
        guard forms.count == 1, bars.count == 1 else { return }
        let form = forms.firstMatch, bar = bars.firstMatch
        let labels = form.staticTexts.matching(NSPredicate(format: "label == %@", purpose))
        let inputs = form.textFields.matching(identifier: field)
        let windowInputs = window.textFields.matching(identifier: field)
        XCTAssertEqual(labels.count, 1, "The filled field must keep one visible purpose label.")
        XCTAssertEqual(inputs.count, 1)
        XCTAssertEqual(windowInputs.count, 1)
        guard labels.count == 1, inputs.count == 1, windowInputs.count == 1 else { return }
        let label = labels.firstMatch, input = inputs.firstMatch
        XCTAssertEqual(input.label, purpose, "VoiceOver must name the same purpose as the visible label.")
        XCTAssertEqual(input.frame, windowInputs.firstMatch.frame)
        let frames = [window.frame, form.frame, bar.frame, label.frame, input.frame]
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isInfinite && $0.origin.x.isFinite && $0.origin.y.isFinite
                && $0.size.width.isFinite && $0.size.height.isFinite && $0.size.width > 0 && $0.size.height > 0
                && [$0.minX, $0.maxX, $0.minY, $0.maxY].allSatisfy(\.isFinite)
        }
        XCTAssertTrue(finite, "Every original owner and label must have a complete finite frame.")
        guard finite else { return }
        let viewport = form.frame.intersection(window.frame)
        XCTAssertTrue(window.frame.contains(bar.frame))
        XCTAssertTrue(viewport.contains(label.frame), "The complete purpose label must remain inside the visible Form.")
        XCTAssertTrue(viewport.contains(input.frame))
        XCTAssertGreaterThanOrEqual(label.frame.minY, bar.frame.maxY)
        XCTAssertGreaterThanOrEqual(input.frame.minY, bar.frame.maxY)
        let pixels = XCTAttachment(screenshot: app.screenshot())
        pixels.name = "Filled Work purpose and exact input · " + purpose
        pixels.lifetime = .keepAlways; add(pixels)
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = "Filled Work purpose original full AX · " + purpose
        tree.lifetime = .keepAlways; add(tree)
    }

    func waitForOverviewInputRoot(largest: Bool, in app: XCUIApplication) -> Bool {
        let root = app.scrollViews["native.accounts"].firstMatch, modeID = "native.overview.mode"
        let modes = root.descendants(matching: largest ? .other : .segmentedControl).matching(identifier: modeID)
        guard modes.firstMatch.waitForExistence(timeout: shellTimeout) else { return false }
        guard largest else { return true }
        let mode = modes.firstMatch
        return modes.count == 1 && !root.segmentedControls[modeID].exists
            && mode.buttons.matching(identifier: modeID + ".overTime").count == 1
            && mode.buttons.matching(identifier: modeID + ".flow").count == 1
    }

    func openOverviewTrips(in app: XCUIApplication, largest: Bool = false) {
        let trips = app.buttons["native.overview.trips.open"]
        guard let command = overviewInputCommand(trips, largest: largest, in: app) else { return }
        command.tap()
        XCTAssertTrue(app.buttons["native.overview.trip.new"].waitForExistence(timeout: shellTimeout))
    }

    func overviewInputCommand(_ owner: XCUIElement, largest: Bool, in app: XCUIApplication) -> XCUIElement? {
        if !largest {
            revealNativeOverview(owner, in: app)
            return owner
        }
        guard owner.exists else {
            retainOverviewInputRoute(in: app, owner: owner, facts: ["The original route owner is absent."])
            XCTFail("The original Overview input command must exist.")
            return nil
        }
        let identifier = owner.identifier
        let supported = ["native.overview.trips.open", "native.overview.insight.open"]
        guard supported.contains(identifier), let baseline = overviewInputRoute(identifier, in: app) else {
            retainOverviewInputRoute(in: app, owner: owner, facts: ["The original route ownership is ambiguous."])
            XCTFail("The input route needs its exact native Overview Button and unique root owners.")
            return nil
        }
        let scale = XCUIScreen.main.screenshot().image.scale
        guard scale.isFinite, scale > 0 else {
            XCTFail("The original capture scale must be finite and positive.")
            return nil
        }
        return positionOverviewInputCommand(baseline, identifier: identifier, scale: scale, in: app)
    }

    private func positionOverviewInputCommand(
        _ baseline: OverviewInputRouteObservation, identifier: String, scale: CGFloat, in app: XCUIApplication
    ) -> XCUIElement? {
        var current = baseline
        var positions = ["movement0: \(current.description)"]
        for movement in 0...16 {
            guard current.matchesRoot(baseline, scale: scale) else { break }
            if current.positioned(scale: scale) {
                retainOverviewInputRoute(in: app, owner: current.owner, facts: positions)
                do {
                    try verifyOverviewInputPixels(current)
                    guard let final = overviewInputRoute(identifier, in: app),
                        final.matchesRoot(current, scale: scale), final.matchesRoot(baseline, scale: scale),
                        ShellFrameContainment.equivalentFrame(final.ownerFrame, current.ownerFrame),
                        ShellFrameContainment.equivalentFrame(final.commandFrame, current.commandFrame),
                        final.positioned(scale: scale)
                    else { throw NSError(domain: "OverviewInputRouteChanged", code: 1) }
                    return final.command
                } catch {
                    XCTFail("The complete original Overview command pixels or ownership failed: \(error)")
                    return nil
                }
            }
            guard movement < 16, current.commandFrame.height <= current.viewport.height,
                current.commandFrame.width <= current.viewport.width
            else { break }
            guard
                let gesture = OverviewInputDiscoveryGesture.plan(
                    command: current.commandFrame, viewport: current.viewport)
            else { break }
            let upward = gesture.upward
            let remaining = gesture.remaining
            let fast = gesture.fast
            let distance = gesture.fingerDistance
            let gutter = current.viewport.minX + 8
            let startY =
                fast ? (upward ? current.viewport.maxY - 44 : current.viewport.minY + 44) : current.viewport.midY
            let startPoint = CGPoint(x: gutter, y: startY)
            let endPoint = CGPoint(x: gutter, y: startPoint.y + (upward ? -distance : distance))
            guard distance > 0, gutter < current.ownerFrame.minX,
                [startPoint, endPoint].allSatisfy({ point in
                    current.viewport.contains(point) && current.rootFrame.contains(point)
                        && current.windowFrame.contains(point)
                })
            else { break }
            let origin = current.window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(
                CGVector(dx: startPoint.x - current.windowFrame.minX, dy: startPoint.y - current.windowFrame.minY))
            let end = origin.withOffset(
                CGVector(dx: endPoint.x - current.windowFrame.minX, dy: endPoint.y - current.windowFrame.minY))
            positions.append(
                "movement\(movement + 1) plan: native fast: \(fast); requested finger distance: \(distance); "
                    + "remaining before: \(remaining); midpoint distance: \(gesture.midpointDistance); "
                    + "gutter start/end: \(startPoint)/\(endPoint)")
            start.press(
                forDuration: 0.1, thenDragTo: end, withVelocity: fast ? .fast : .slow,
                thenHoldForDuration: fast ? 0 : 0.1)
            let after = overviewInputRoute(identifier, in: app)
            positions.append("movement\(movement + 1) actual ownership: \(after?.description ?? "unavailable")")
            guard let after, after.matchesRoot(current, scale: scale), after.matchesRoot(baseline, scale: scale) else {
                break
            }
            let shift = after.commandFrame.minY - current.commandFrame.minY
            let actual = upward ? -shift : shift
            let afterRemaining = max(
                0, max(after.viewport.minY - after.commandFrame.minY, after.commandFrame.maxY - after.viewport.maxY))
            positions.append(
                "movement\(movement + 1): native fast: \(fast); requested finger distance: \(distance); "
                    + "actual target travel: \(actual); remaining: \(afterRemaining); "
                    + "gutter start/end: \(startPoint)/\(endPoint)\n\(after.description)")
            let baselineShift = after.commandFrame.minY - baseline.commandFrame.minY
            guard actual.isFinite, actual > 0,
                OverviewInputDiscoveryGeometry.equivalent(
                    after.ownerFrame, current.ownerFrame.offsetBy(dx: 0, dy: shift), scale: scale),
                OverviewInputDiscoveryGeometry.equivalent(
                    after.commandFrame, current.commandFrame.offsetBy(dx: 0, dy: shift), scale: scale),
                OverviewInputDiscoveryGeometry.equivalent(
                    after.ownerFrame, baseline.ownerFrame.offsetBy(dx: 0, dy: baselineShift), scale: scale),
                OverviewInputDiscoveryGeometry.equivalent(
                    after.commandFrame, baseline.commandFrame.offsetBy(dx: 0, dy: baselineShift), scale: scale)
            else { break }
            current = after
        }
        retainOverviewInputRoute(in: app, owner: current.owner, facts: positions)
        XCTFail("The complete existing Overview input command must be reachable within16 native movements.")
        return nil
    }

    private func overviewInputRoute(_ identifier: String, in app: XCUIApplication) -> OverviewInputRouteObservation? {
        let roots = app.scrollViews.matching(identifier: "native.accounts")
        let bars = app.navigationBars.matching(identifier: "Overview")
        let windows = app.windows.containing(.scrollView, identifier: "native.accounts")
            .containing(.navigationBar, identifier: "Overview")
        let owners = roots.firstMatch.buttons.matching(identifier: identifier)
        let application = String(app.debugDescription.prefix { $0 != "\n" })
        guard roots.count == 1, bars.count == 1, windows.count == 1, owners.count == 1,
            app.buttons.matching(identifier: identifier).count == 1,
            let marker = application.range(of: "pid: "),
            let pid = Int32(application[marker.upperBound...].prefix(while: { $0.isNumber })), pid > 0,
            let viewport = nativeHeaderViewport(.overview, in: app), !app.keyboards.firstMatch.exists
        else { return nil }
        let owner = owners.firstMatch
        let command: XCUIElement
        if identifier == "native.overview.insight.open" {
            let captions = owner.staticTexts.matching(identifier: "Open the insight")
            guard captions.count == 1, captions.firstMatch.label == "Open the insight" else { return nil }
            command = captions.firstMatch
        } else {
            guard identifier == "native.overview.trips.open", owner.label == "Trips and events" else { return nil }
            command = owner
        }
        let observation = OverviewInputRouteObservation(
            pid: pid, window: windows.firstMatch, owner: owner, command: command,
            windowFrame: windows.firstMatch.frame, rootFrame: roots.firstMatch.frame, barFrame: bars.firstMatch.frame,
            viewport: viewport, ownerFrame: owner.frame, commandFrame: command.frame,
            ownerIdentifier: identifier, ownerLabel: owner.label)
        let frames = [
            observation.windowFrame, observation.rootFrame, observation.barFrame, viewport,
            observation.ownerFrame, observation.commandFrame,
        ]
        guard
            frames.allSatisfy({ frame in
                !frame.isEmpty && !frame.isNull && !frame.isInfinite
                    && [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy(\.isFinite)
            }), ShellFrameContainment.equivalentFrame(app.windows.firstMatch.frame, observation.windowFrame),
            observation.windowFrame.contains(viewport), observation.rootFrame.contains(viewport),
            observation.windowFrame.contains(observation.barFrame),
            observation.ownerFrame.contains(observation.commandFrame)
        else { return nil }
        return observation
    }

    private func verifyOverviewInputPixels(_ observation: OverviewInputRouteObservation) throws {
        let original = observation.command.screenshot()
        let pixels = XCTAttachment(screenshot: original)
        pixels.name = "Original Overview input command target pixels"
        pixels.lifetime = .keepAlways; add(pixels)
        guard observation.owner.identifier == "native.overview.insight.open" else { return }
        guard original.image.imageOrientation == .up else {
            throw NSError(domain: "OverviewCaptionOrientation", code: 1)
        }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: XCTUnwrap(original.image.cgImage), options: [:]).perform([request])
        var raw: [String] = []
        let lines = try (request.results ?? []).map { observation in
            let candidate = try XCTUnwrap(observation.topCandidates(1).first)
            raw.append(
                "text: \(candidate.string); confidence: \(candidate.confidence); bounds: \(observation.boundingBox)")
            return ShellTextReading.Line(text: candidate.string, bounds: observation.boundingBox)
        }
        let facts = XCTAttachment(string: raw.joined(separator: "\n"))
        facts.name = "Original Overview input caption OCR observations"
        facts.lifetime = .keepAlways
        add(facts)
        let reading = ShellTextReading.reading(lines)
        XCTAssertEqual(reading, "open the insight", "The complete original caption must be visible before its one tap.")
        guard reading == "open the insight",
            lines.allSatisfy({
                ShellFrameContainment.contains($0.bounds, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            })
        else { throw NSError(domain: "OverviewCaptionPixels", code: 1) }
    }

    private func retainOverviewInputRoute(in app: XCUIApplication, owner: XCUIElement, facts: [String]) {
        let trace = XCTAttachment(string: facts.joined(separator: "\n") + "\n\n" + app.debugDescription)
        trace.name = "Original Overview input route ownership and measured movement"
        trace.lifetime = .keepAlways
        add(trace)
        captureNativeHeader(owner, root: .overview, in: app, name: "Original Overview input route window")
    }
}

@MainActor
private struct OverviewInputRouteObservation {
    let pid: Int32
    let window: XCUIElement
    let owner: XCUIElement
    let command: XCUIElement
    let windowFrame: CGRect
    let rootFrame: CGRect
    let barFrame: CGRect
    let viewport: CGRect
    let ownerFrame: CGRect
    let commandFrame: CGRect
    let ownerIdentifier: String
    let ownerLabel: String

    var description: String {
        "public AUT PID: \(pid); owner: \(owner.identifier); label: \(ownerLabel); "
            + "window/root/bar/viewport: \(windowFrame)/\(rootFrame)/\(barFrame)/\(viewport); "
            + "owner/command frames: \(ownerFrame)/\(commandFrame); command label: \(command.label); "
            + "owner/command hittable: \(owner.isHittable)/\(command.isHittable)"
    }

    func matchesRoot(_ original: Self, scale: CGFloat) -> Bool {
        pid == original.pid && ownerIdentifier == original.ownerIdentifier && ownerLabel == original.ownerLabel
            && ShellFrameContainment.equivalentFrame(windowFrame, original.windowFrame)
            && OverviewInputDiscoveryGeometry.equivalent(rootFrame, original.rootFrame, scale: scale)
    }

    func positioned(scale: CGFloat) -> Bool {
        let targetPixels = ShellTextReading.pixelFrame(commandFrame, scale: scale)
        return commandFrame.width >= 44 && commandFrame.height >= 44 && owner.isEnabled && command.isEnabled
            && owner.isHittable && command.isHittable && ShellFrameContainment.contains(commandFrame, in: viewport)
            && ShellFrameContainment.contains(commandFrame, in: windowFrame)
            && ShellTextReading.pixelFrame(viewport, scale: scale).contains(targetPixels)
            && ShellTextReading.pixelFrame(windowFrame, scale: scale).contains(targetPixels)
    }
}

private enum OverviewInputDiscoveryGeometry {
    static func equivalent(_ frame: CGRect, _ original: CGRect, scale: CGFloat) -> Bool {
        guard scale.isFinite, scale > 0,
            [frame, original].allSatisfy({ frame in
                !frame.isNull && !frame.isInfinite
                    && frame.origin.x.isFinite && frame.origin.y.isFinite
                    && frame.size.width.isFinite && frame.size.height.isFinite
                    && frame.size.width > 0 && frame.size.height > 0
            })
        else { return false }
        let edges = [frame.minX, frame.minY, frame.maxX, frame.maxY]
        let originalEdges = [original.minX, original.minY, original.maxX, original.maxY]
        return zip(edges, originalEdges).allSatisfy { edge, originalEdge in
            let measured = edge * scale, reference = originalEdge * scale
            return measured.isFinite && reference.isFinite && abs(measured - reference) <= 1
        }
    }
}

@MainActor
extension NativeOverviewTests {
    func testOverviewDiscoveryGeometryAcceptsObservedG20Frames() {
        let pairs: [(CGRect, CGRect)] = [
            (
                CGRect(x: 0, y: 0, width: 402, height: 873.9999999999997),
                CGRect(x: 0, y: 0, width: 402, height: 873.9999999999999)
            ),
            (
                CGRect(x: 0, y: 0, width: 402, height: 873.9999999999997),
                CGRect(x: 0, y: 0, width: 402, height: 874)
            ),
            (
                CGRect(x: 20, y: 11063, width: 362, height: 827),
                CGRect(x: 20, y: 11063.000325520832, width: 362, height: 827)
            ),
            (
                CGRect(x: 56, y: 11732.666666666666, width: 229, height: 125.33333333333576),
                CGRect(x: 56, y: 11732.666666666666, width: 229, height: 125.33333333333212)
            ),
        ]
        for (frame, reference) in pairs {
            XCTAssertTrue(OverviewInputDiscoveryGeometry.equivalent(frame, reference, scale: 3))
        }
    }

    func testOverviewDiscoveryGeometryStopsAtOnePhysicalPixel() {
        let reference = CGRect(x: 0, y: 0, width: 402, height: 874)
        let boundary = CGFloat(874) + CGFloat(1) / 3
        let atBoundary = CGRect(x: 0, y: 0, width: 402, height: boundary)
        let beyond = CGRect(x: 0, y: 0, width: 402, height: boundary.nextUp)
        XCTAssertTrue(OverviewInputDiscoveryGeometry.equivalent(atBoundary, reference, scale: 3))
        XCTAssertFalse(OverviewInputDiscoveryGeometry.equivalent(beyond, reference, scale: 3))
        XCTAssertFalse(OverviewInputDiscoveryGeometry.equivalent(reference, beyond, scale: 3))
    }

    func testOverviewDiscoveryGeometryRejectsInvalidMeasurements() {
        let reference = CGRect(x: 0, y: 0, width: 402, height: 874)
        let scales: [CGFloat] = [0, -1, .nan, .infinity, -.infinity]
        for scale in scales {
            XCTAssertFalse(OverviewInputDiscoveryGeometry.equivalent(reference, reference, scale: scale))
        }
        let invalid: [CGRect] = [
            .zero, .null, .infinite,
            CGRect(x: CGFloat.nan, y: 0, width: 402, height: 874),
            CGRect(x: 0, y: CGFloat.infinity, width: 402, height: 874),
            CGRect(x: 0, y: 0, width: CGFloat.nan, height: 874),
            CGRect(x: 0, y: 0, width: CGFloat.infinity, height: 874),
            CGRect(x: 0, y: 0, width: -CGFloat.infinity, height: 874),
            CGRect(x: 0, y: 0, width: 402, height: CGFloat.nan),
            CGRect(x: 0, y: 0, width: 402, height: CGFloat.infinity),
            CGRect(x: 0, y: 0, width: 402, height: -CGFloat.infinity),
            CGRect(x: 0, y: 0, width: 0, height: 874),
            CGRect(x: 0, y: 0, width: 402, height: 0),
            CGRect(x: 0, y: 0, width: -402, height: 874),
            CGRect(x: 0, y: 0, width: 402, height: -874),
            CGRect(x: 0, y: 0, width: -402, height: -874),
        ]
        for frame in invalid {
            XCTAssertFalse(OverviewInputDiscoveryGeometry.equivalent(frame, frame, scale: 3))
            XCTAssertFalse(OverviewInputDiscoveryGeometry.equivalent(frame, reference, scale: 3))
            XCTAssertFalse(OverviewInputDiscoveryGeometry.equivalent(reference, frame, scale: 3))
        }
    }

    func testOverviewDiscoveryGeometryRejectsCumulativeBaselineDrift() {
        let baseline = CGRect(x: 0, y: 0, width: 44, height: 44)
        let previous = CGRect(x: 0, y: 0.25, width: 44, height: 44)
        let current = CGRect(x: 0, y: 0.5, width: 44, height: 44)
        XCTAssertTrue(OverviewInputDiscoveryGeometry.equivalent(previous, baseline, scale: 3))
        XCTAssertTrue(OverviewInputDiscoveryGeometry.equivalent(current, previous, scale: 3))
        XCTAssertFalse(OverviewInputDiscoveryGeometry.equivalent(current, baseline, scale: 3))
    }
}

private enum OverviewInputDiscoveryGesture {
    struct Plan {
        let upward: Bool
        let fast: Bool
        let fingerDistance: CGFloat
        let midpointDistance: CGFloat
        let remaining: CGFloat
    }

    static func plan(command: CGRect, viewport: CGRect) -> Plan? {
        guard
            [command, viewport].allSatisfy({ frame in
                frame.origin.x.isFinite && frame.origin.y.isFinite
                    && frame.size.width.isFinite && frame.size.height.isFinite
                    && frame.size.width > 0 && frame.size.height > 0
                    && [frame.minX, frame.minY, frame.maxX, frame.maxY, frame.midY].allSatisfy(\.isFinite)
            }), command.width <= viewport.width, command.height <= viewport.height
        else { return nil }
        let above = max(0, viewport.minY - command.minY)
        let below = max(0, command.maxY - viewport.maxY)
        guard above > 0 || below > 0 else { return nil }
        let upward = below > 0
        let remaining = upward ? below : above
        let midpointDistance = abs(command.midY - viewport.midY)
        guard midpointDistance.isFinite, remaining.isFinite else { return nil }
        let fast = midpointDistance > viewport.height
        let fingerDistance = fast ? viewport.height - 88 : min(viewport.height * 0.35, max(44, remaining + 4))
        guard fingerDistance.isFinite, fingerDistance > 0 else { return nil }
        return Plan(
            upward: upward, fast: fast, fingerDistance: fingerDistance,
            midpointDistance: midpointDistance, remaining: remaining)
    }
}

@MainActor
extension NativeOverviewTests {
    func testOverviewDiscoveryGestureUsesObservedWorkMidpoint() throws {
        let viewport = CGRect(x: 0, y: 116, width: 402, height: 675)
        let command = CGRect(x: 56, y: 1130.6666666666679, width: 229, height: 125.33333333333394)
        let plan = try XCTUnwrap(OverviewInputDiscoveryGesture.plan(command: command, viewport: viewport))
        XCTAssertTrue(plan.fast)
        XCTAssertTrue(plan.upward)
        XCTAssertEqual(plan.midpointDistance, 739.8333333333348)
        XCTAssertLessThan(plan.remaining, viewport.height)
        XCTAssertGreaterThan(plan.midpointDistance, viewport.height)
        XCTAssertEqual(plan.fingerDistance, 587)
    }

    func testOverviewDiscoveryGestureChangesOnlyBeyondOneViewportMidpointDistance() throws {
        let viewport = CGRect(x: 0, y: 0, width: 402, height: 600)
        let boundary = CGRect(x: 20, y: 850, width: 200, height: 100)
        let near = try XCTUnwrap(OverviewInputDiscoveryGesture.plan(command: boundary, viewport: viewport))
        XCTAssertEqual(near.midpointDistance, 600)
        XCTAssertFalse(near.fast)
        XCTAssertEqual(near.fingerDistance, 210)
        let beyond = CGRect(x: 20, y: CGFloat(850).nextUp, width: 200, height: 100)
        let far = try XCTUnwrap(OverviewInputDiscoveryGesture.plan(command: beyond, viewport: viewport))
        XCTAssertGreaterThan(far.midpointDistance, 600)
        XCTAssertTrue(far.fast)
        XCTAssertEqual(far.fingerDistance, 512)
    }

    func testOverviewDiscoveryGestureKeepsNearLimitsAndFarSpan() throws {
        let viewport = CGRect(x: 0, y: 0, width: 402, height: 600)
        let cases: [(CGFloat, CGFloat, CGFloat)] = [(590, 20, 44), (600, 50, 54), (800, 100, 210)]
        for (origin, height, expected) in cases {
            let command = CGRect(x: 20, y: origin, width: 200, height: height)
            let plan = try XCTUnwrap(OverviewInputDiscoveryGesture.plan(command: command, viewport: viewport))
            XCTAssertFalse(plan.fast)
            XCTAssertTrue(plan.upward)
            XCTAssertEqual(plan.fingerDistance, expected)
        }
        let lowerViewport = CGRect(x: 0, y: 1000, width: 402, height: 600)
        let justAbove = CGRect(x: 20, y: 950, width: 200, height: 100)
        let nearDown = try XCTUnwrap(OverviewInputDiscoveryGesture.plan(command: justAbove, viewport: lowerViewport))
        XCTAssertFalse(nearDown.fast)
        XCTAssertFalse(nearDown.upward)
        XCTAssertEqual(nearDown.remaining, 50)
        XCTAssertEqual(nearDown.fingerDistance, 54)
        let above = CGRect(x: 20, y: 0, width: 200, height: 100)
        let down = try XCTUnwrap(OverviewInputDiscoveryGesture.plan(command: above, viewport: lowerViewport))
        XCTAssertTrue(down.fast)
        XCTAssertFalse(down.upward)
        XCTAssertEqual(down.fingerDistance, 512)
        let inside = CGRect(x: 20, y: 200, width: 200, height: 100)
        XCTAssertNil(OverviewInputDiscoveryGesture.plan(command: inside, viewport: viewport))
    }

    func testOverviewDiscoveryGestureRejectsInvalidMeasurements() {
        let viewport = CGRect(x: 0, y: 0, width: 402, height: 600)
        let command = CGRect(x: 20, y: 1000, width: 200, height: 100)
        let invalid: [CGRect] = [
            .null, .infinite, .zero,
            CGRect(x: CGFloat.nan, y: 0, width: 100, height: 100),
            CGRect(x: 0, y: CGFloat.infinity, width: 100, height: 100),
            CGRect(x: 220, y: 1000, width: -200, height: 100),
            CGRect(x: 20, y: 1100, width: 200, height: -100),
            CGRect(x: 402, y: 0, width: -402, height: 600),
            CGRect(x: 0, y: 600, width: 402, height: -600),
            CGRect(x: 0, y: 0, width: CGFloat.infinity, height: 100),
            CGRect(x: 0, y: 0, width: 100, height: CGFloat.nan),
            CGRect(x: 0, y: CGFloat.greatestFiniteMagnitude, width: 100, height: CGFloat.greatestFiniteMagnitude),
        ]
        for frame in invalid {
            XCTAssertNil(OverviewInputDiscoveryGesture.plan(command: frame, viewport: viewport))
            XCTAssertNil(OverviewInputDiscoveryGesture.plan(command: command, viewport: frame))
        }
        XCTAssertNil(
            OverviewInputDiscoveryGesture.plan(
                command: CGRect(x: 20, y: 1e308, width: 200, height: 100),
                viewport: CGRect(x: 0, y: -1e308, width: 402, height: 600)))
        XCTAssertNil(
            OverviewInputDiscoveryGesture.plan(
                command: CGRect(x: 20, y: 1000, width: 403, height: 100), viewport: viewport))
        XCTAssertNil(
            OverviewInputDiscoveryGesture.plan(
                command: CGRect(x: 20, y: 1000, width: 200, height: 601), viewport: viewport))
        XCTAssertNil(
            OverviewInputDiscoveryGesture.plan(
                command: CGRect(x: 20, y: 1000, width: 200, height: 40),
                viewport: CGRect(x: 0, y: 0, width: 402, height: 80)))
    }
}

@MainActor
extension NativeOverviewTests {
    func selectAllOverviewInput(_ input: XCUIElement, field: String, editor: String, in app: XCUIApplication) -> Bool {
        let originalFrame = input.frame, originalValue = input.value as? String
        input.tap()
        guard
            let selectAll = nativeInputSelectAll(
                in: app,
                editorIsBound: {
                    self.overviewSelectionEditorIsBound(
                        field: field, editor: editor, originalFrame: originalFrame, originalValue: originalValue,
                        in: app)
                })
        else { return false }
        selectAll.tap()
        return true
    }

    func overviewSelectionEditorIsBound(
        field: String, editor: String, originalFrame: CGRect, originalValue: String?, in app: XCUIApplication
    ) -> Bool {
        // Each property read is one app query, so the check reads every frame and value once.
        let forms = app.collectionViews.matching(identifier: editor)
        let windows = app.windows.containing(.collectionView, identifier: editor)
            .containing(.button, identifier: field + ".done")
        let global = app.textFields.matching(identifier: field), keyboards = app.keyboards
        let counts = [forms.count, windows.count, global.count, keyboards.count]
        guard counts == [1, 1, 1, 1] else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Overview editor binding",
                facts: "Ambiguous Form/window/field/keyboard: \(counts)")
            XCTFail("Overview selection must stay bound to one editor, field and keyboard.")
            return false
        }
        let window = windows.firstMatch, form = forms.firstMatch
        let owned = form.textFields.matching(identifier: field),
            windowFields = window.textFields.matching(identifier: field)
        let bars = window.navigationBars.containing(.button, identifier: field + ".done")
        guard owned.count == 1, windowFields.count == 1, bars.count == 1 else {
            XCTFail("The original Overview Form and window must each own the same field below one action bar.")
            return false
        }
        let target = owned.firstMatch, keyboard = keyboards.firstMatch.frame
        let windowFrame = window.frame, formFrame = form.frame, bar = bars.firstMatch.frame
        let targetFrame = target.frame, targetIdentifier = target.identifier, targetValue = target.value
        let assistants = app.otherElements.matching(identifier: "SystemInputAssistantView")
            .allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty && $0.intersects(windowFrame) }
        let frames = [windowFrame, formFrame, bar, targetFrame, keyboard] + assistants
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isInfinite && $0.origin.x.isFinite && $0.origin.y.isFinite
                && $0.size.width.isFinite && $0.size.height.isFinite && $0.size.width > 0 && $0.size.height > 0
        }
        let clearBottom = min(keyboard.minY, assistants.map(\.minY).min() ?? keyboard.minY)
        let ready =
            finite && targetFrame == originalFrame && originalValue != nil
            && targetValue as? String == originalValue && targetIdentifier == field
            && global.firstMatch.frame == targetFrame && windowFields.firstMatch.frame == targetFrame
            && global.firstMatch.identifier == targetIdentifier
            && windowFields.firstMatch.identifier == targetIdentifier
            && ShellFrameContainment.contains(formFrame, in: windowFrame)
            && windowFrame.contains(bar) && windowFrame.contains(targetFrame)
            && formFrame.contains(targetFrame) && keyboard.intersects(windowFrame)
            && targetFrame.minY >= bar.maxY && targetFrame.maxY <= clearBottom && target.isEnabled
        if !ready {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Overview editor binding",
                facts: "field/editor: \(field)/\(editor); frames: \(frames); original frame: \(originalFrame); "
                    + "original/current raw: \(String(describing: originalValue))/\(String(describing: targetValue)); "
                    + "bound: \(ready)")
        }
        XCTAssertTrue(
            ready, "The same complete Overview input must stay above its keyboard with its original raw value.")
        return ready
    }

}

@MainActor
extension NativeOverviewTests {
    func createAccount(_ app: XCUIApplication) async {
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Overview source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap(); guard waitForNativeKeyboard(in: app) else { return }; opening.typeText("1000")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.buttons["shell.toolbar.add"].waitForExistence(timeout: shellTimeout))
    }

    func revealTripLinkedRecord(_ row: XCUIElement, in app: XCUIApplication) -> Bool {
        let identifier = row.identifier, label = row.label, value = row.value as? String
        guard let value,
            let baseline = tripLinkedRecord(identifier, label: label, value: value, in: app)
        else {
            captureNativeInputSelectionPage(in: app, checkpoint: "Trip picker ownership", facts: row.debugDescription)
            XCTFail("The Trip picker must expose one identified native control with complete ownership and bounds.")
            return false
        }
        var current = baseline
        for movement in 0...4 {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Trip picker reveal \(movement)", facts: current.description)
            guard current.matches(baseline) else { break }
            if current.isVisible { return true }
            guard movement < 4, current.cellFrame.height <= current.viewport.height,
                current.cellFrame.minX >= current.viewport.minX, current.cellFrame.maxX <= current.viewport.maxX
            else { break }
            let upward = current.cellFrame.maxY > current.viewport.maxY
            let overflow =
                upward
                ? current.cellFrame.maxY - current.viewport.maxY : current.viewport.minY - current.cellFrame.minY
            let distance = min(current.viewport.height - 88, min(current.viewport.height * 0.35, max(44, overflow + 4)))
            let gutterX = current.viewport.minX + 8
            let start = CGPoint(x: gutterX, y: upward ? current.viewport.maxY - 44 : current.viewport.minY + 44)
            let end = CGPoint(x: gutterX, y: start.y + (upward ? -distance : distance))
            guard overflow > 0, distance.isFinite, distance > 0, gutterX < current.cellFrame.minX,
                [start, end].allSatisfy({
                    current.viewport.contains($0) && current.windowFrame.contains($0)
                        && $0.y >= current.viewport.minY + 44 && $0.y <= current.viewport.maxY - 44
                })
            else { break }
            let origin = current.window.coordinate(withNormalizedOffset: .zero)
            let startCoordinate = origin.withOffset(
                CGVector(dx: start.x - current.windowFrame.minX, dy: start.y - current.windowFrame.minY))
            let endCoordinate = origin.withOffset(
                CGVector(dx: end.x - current.windowFrame.minX, dy: end.y - current.windowFrame.minY))
            startCoordinate.press(
                forDuration: 0.1, thenDragTo: endCoordinate, withVelocity: .slow, thenHoldForDuration: 0.1)
            let after = tripLinkedRecord(identifier, label: label, value: value, in: app)
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Trip picker after pan \(movement + 1)",
                facts: "gutter: \(start) -> \(end); before: \(current.description); "
                    + "after: \(after?.description ?? "ownership unavailable")")
            guard let after else { break }
            let shift = after.cellFrame.minY - current.cellFrame.minY
            // A pan to a fractional offset leaves roundoff in the frames.
            let same = ShellFrameContainment.equivalentFrame
            guard after.matches(baseline), shift.isFinite, (upward ? -shift : shift) > 0,
                same(after.cellFrame, current.cellFrame.offsetBy(dx: 0, dy: shift)),
                same(after.targetFrame, current.targetFrame.offsetBy(dx: 0, dy: shift)),
                same(after.controlFrame, current.controlFrame.offsetBy(dx: 0, dy: shift))
            else { break }
            current = after
        }
        XCTFail("The complete Trip record and its actual native control must be visible within four picker List pans.")
        return false
    }

    private func tripLinkedRecord(
        _ identifier: String, label: String, value: String, in app: XCUIApplication
    ) -> TripLinkedRecordObservation? {
        let windows = app.windows.containing(.collectionView, identifier: "native.overview.trip.links")
            .containing(.navigationBar, identifier: "Link existing records")
        guard windows.count == 1, !label.isEmpty,
            identifier.hasPrefix("native.overview.trip.link.")
        else { return nil }
        let window = windows.firstMatch
        let pickers = window.collectionViews.matching(identifier: "native.overview.trip.links")
        let bars = window.navigationBars.matching(identifier: "Link existing records")
        let global = app.switches.matching(identifier: identifier)
        guard pickers.count == 1, bars.count == 1, global.count == 1,
            app.collectionViews.matching(identifier: "native.overview.trip.links").count == 1,
            app.navigationBars.matching(identifier: "Link existing records").count == 1
        else { return nil }
        let picker = pickers.firstMatch, targets = picker.switches.matching(identifier: identifier)
        let cells = picker.cells.containing(.switch, identifier: identifier)
        guard targets.count == 1, cells.count == 1 else { return nil }
        let target = targets.firstMatch, cell = cells.firstMatch, bar = bars.firstMatch.frame
        // A native List Toggle row is the control: the identified Switch spans the cell and the native switch is
        // its one unlabeled child, found by frame as setShellSwitch does.
        let thumbs = picker.switches.allElementsBoundByIndex.filter {
            $0.identifier.isEmpty && $0.frame != cell.frame && cell.frame.contains($0.frame)
        }
        guard thumbs.count == 1 else { return nil }
        let control = thumbs[0].frame
        let frames = [window.frame, picker.frame, bar, cell.frame, target.frame, control]
        guard
            frames.allSatisfy({
                !$0.isNull && !$0.isInfinite && !$0.isEmpty
                    && [$0.minX, $0.maxX, $0.minY, $0.maxY, $0.width, $0.height].allSatisfy(\.isFinite)
            }),
            target.isEnabled, target.label == label, target.value as? String == value,
            target.frame == global.firstMatch.frame, target.frame.width >= 44, target.frame.height >= 44,
            cell.frame.contains(target.frame), cell.frame.contains(control), window.frame.contains(bar),
            // After a pan to a fractional offset the picker height reads as 812.0000000000001.
            ShellFrameContainment.contains(picker.frame, in: window.frame)
        else { return nil }
        let intersection = picker.frame.intersection(window.frame), top = max(intersection.minY, bar.maxY)
        let viewport = CGRect(x: intersection.minX, y: top, width: intersection.width, height: intersection.maxY - top)
        let occluders =
            app.keyboards.allElementsBoundByIndex.map(\.frame)
            + app.otherElements.matching(identifier: "SystemInputAssistantView").allElementsBoundByIndex.map(\.frame)
        let clear = occluders.allSatisfy {
            !$0.isNull && !$0.isInfinite
                && [$0.minX, $0.maxX, $0.minY, $0.maxY, $0.width, $0.height].allSatisfy(\.isFinite)
                && $0.width >= 0 && $0.height >= 0
                && ($0.isEmpty || !$0.intersects(viewport))
        }
        let application = String(app.debugDescription.prefix { $0 != "\n" })
        guard clear, !viewport.isEmpty, !viewport.isNull, !viewport.isInfinite,
            [viewport.minX, viewport.maxX, viewport.minY, viewport.maxY].allSatisfy(\.isFinite),
            let marker = application.range(of: "pid: "),
            let pid = Int32(application[marker.upperBound...].prefix(while: { $0.isNumber })), pid > 0
        else { return nil }
        return TripLinkedRecordObservation(
            pid: pid, window: window, cell: cell, target: target,
            windowFrame: window.frame, pickerFrame: picker.frame, barFrame: bar,
            cellFrame: cell.frame, targetFrame: target.frame, controlFrame: control, viewport: viewport,
            identifier: identifier, label: label, value: value, occluders: occluders)
    }
}

@MainActor
private struct TripLinkedRecordObservation {
    let pid: Int32
    let window: XCUIElement
    let cell: XCUIElement
    let target: XCUIElement
    let windowFrame: CGRect
    let pickerFrame: CGRect
    let barFrame: CGRect
    let cellFrame: CGRect
    let targetFrame: CGRect
    let controlFrame: CGRect
    let viewport: CGRect
    let identifier: String
    let label: String
    let value: String
    let occluders: [CGRect]

    var description: String {
        "pid/id/label/value: \(pid)/\(identifier)/\(label)/\(value); "
            + "window/picker/bar: \(windowFrame)/\(pickerFrame)/\(barFrame); "
            + "cell/identified/native switch/viewport: \(cellFrame)/\(targetFrame)/\(controlFrame)/\(viewport); "
            + "keyboard/assistant: \(occluders)"
    }

    var isVisible: Bool {
        viewport.contains(cellFrame) && viewport.contains(targetFrame) && viewport.contains(controlFrame)
            && target.isHittable
    }

    func matches(_ original: Self) -> Bool {
        pid == original.pid && identifier == original.identifier && label == original.label && value == original.value
            && windowFrame == original.windowFrame
            && ShellFrameContainment.equivalentFrame(pickerFrame, original.pickerFrame)
            && barFrame == original.barFrame && viewport == original.viewport
    }
}
