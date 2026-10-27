import UIKit
import Vision
import XCTest

@MainActor
extension NativeOverviewTests {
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
            let above = max(0, current.viewport.minY - current.commandFrame.minY)
            let below = max(0, current.commandFrame.maxY - current.viewport.maxY)
            guard above > 0 || below > 0 else { break }
            let upward = below > 0
            let remaining = upward ? below : above
            let fast = remaining > current.viewport.height
            let distance =
                fast ? current.viewport.height - 88 : min(current.viewport.height * 0.35, max(44, remaining + 4))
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
                    + "remaining before: \(remaining); gutter start/end: \(startPoint)/\(endPoint)")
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
        pixels.lifetime = .keepAlways
        add(pixels)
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
}
