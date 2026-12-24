import ImageIO
import UIKit
import Vision
import XCTest

@MainActor
extension NativeInvestmentOpeningTests {
    func nativeActionReading(in image: CGImage, orientation: UIImage.Orientation) throws -> String {
        let cardinal: CGImagePropertyOrientation
        switch orientation {
        case .up: cardinal = .up
        case .down: cardinal = .down
        case .left: cardinal = .left
        case .right: cardinal = .right
        case .upMirrored: cardinal = .upMirrored
        case .downMirrored: cardinal = .downMirrored
        case .leftMirrored: cardinal = .leftMirrored
        case .rightMirrored: cardinal = .rightMirrored
        @unknown default:
            throw NSError(domain: "NativeActionOrientation", code: 1)
        }
        let metadata = XCTAttachment(
            string: "UIImage orientation: \(orientation.rawValue); Vision orientation: \(cardinal.rawValue); "
                + "original raster: \(image.width)x\(image.height); "
                + "bits: \(image.bitsPerComponent)/\(image.bitsPerPixel)"
        )
        metadata.name = "Original native action raster orientation"
        metadata.lifetime = .keepAlways; add(metadata)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate; request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: image, orientation: cardinal, options: [:]).perform([request])
        var raw: [String] = []
        let lines = try (request.results ?? []).map { observation in
            let candidate = try XCTUnwrap(observation.topCandidates(1).first)
            raw.append(
                "text: \(candidate.string); confidence: \(candidate.confidence); bounds: \(observation.boundingBox)")
            return ShellTextReading.Line(text: candidate.string, bounds: observation.boundingBox)
        }
        let attachment = XCTAttachment(string: raw.joined(separator: "\n"))
        attachment.name = "Original native action OCR observations"
        attachment.lifetime = .keepAlways; add(attachment)
        guard
            lines.allSatisfy({
                ShellFrameContainment.contains($0.bounds, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            })
        else { throw NSError(domain: "NativeActionTextBounds", code: 1) }
        return ShellTextReading.reading(lines)
    }

    func captureOpeningSettingsReach(_ target: XCUIElement, in app: XCUIApplication, checkpoint: String) {
        let forms = app.collectionViews.matching(identifier: "native.settings.form")
        let bars = app.navigationBars.matching(identifier: "Settings")
        let windows = app.windows.containing(.collectionView, identifier: "native.settings.form")
            .containing(.navigationBar, identifier: "Settings")
        let closes = app.buttons.matching(identifier: "shell.sheet.close")
        let targets = app.buttons.matching(identifier: "native.settings.reviews")
        let details =
            "checkpoint: \(checkpoint); form/window/bar/Close/target counts: "
            + "\(forms.count)/\(windows.count)/\(bars.count)/\(closes.count)/\(targets.count); "
            + "form frames: \(forms.allElementsBoundByIndex.map(\.frame)); "
            + "window frames: \(windows.allElementsBoundByIndex.map(\.frame)); "
            + "bar frames: \(bars.allElementsBoundByIndex.map(\.frame)); "
            + "Close frames: \(closes.allElementsBoundByIndex.map(\.frame)); "
            + "target exists/hittable: \(target.exists)/\(target.exists && target.isHittable); "
            + "target frames: \(targets.allElementsBoundByIndex.map(\.frame))"
        let tree = XCTAttachment(string: details + "\n\n" + app.debugDescription)
        tree.name = "Original retained Investment Settings reach full AX · " + checkpoint
        tree.lifetime = .keepAlways; add(tree)
        let windowsPixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        windowsPixels.name = "Original retained Investment Settings full window · " + checkpoint
        windowsPixels.lifetime = .keepAlways; add(windowsPixels)
    }

    func investmentSelectAll(
        field: String, originalFrame: CGRect, originalValue: String?, in app: XCUIApplication
    ) -> XCUIElement? {
        nativeInputSelectAll(in: app) {
            self.investmentSelectionEditorIsBound(
                field: field, originalFrame: originalFrame, originalValue: originalValue, in: app)
        }
    }

    private func investmentSelectionEditorIsBound(
        field: String, originalFrame: CGRect, originalValue: String?, in app: XCUIApplication
    ) -> Bool {
        let formID = "native.investment.opening.form"
        let forms = app.collectionViews.matching(identifier: formID)
        let windows = app.windows.containing(.collectionView, identifier: formID)
            .containing(.navigationBar, identifier: "Edit investment opening")
        let fields = forms.textFields.matching(identifier: field), global = app.textFields.matching(identifier: field)
        let keyboards = app.keyboards
        guard forms.count == 1, windows.count == 1, fields.count == 1, global.count == 1,
            keyboards.count == 1
        else {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Editor binding",
                facts: "form/window/owned field/global field/keyboard: "
                    + "\(forms.count)/\(windows.count)/\(fields.count)/\(global.count)/\(keyboards.count)")
            XCTFail("The original Investment selection must remain bound to one opening Form and field.")
            return false
        }
        let target = fields.firstMatch, window = windows.firstMatch
        let owned = window.textFields.matching(identifier: field)
        let bars = window.navigationBars.matching(identifier: "Edit investment opening")
        let assistants = app.otherElements.matching(identifier: "SystemInputAssistantView")
            .allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty && $0.intersects(window.frame) }
        let keyboard = keyboards.firstMatch.frame
        let frames = [window.frame, forms.firstMatch.frame, target.frame, keyboard] + assistants
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let clearBottom = min(keyboard.minY, assistants.map(\.minY).min() ?? keyboard.minY)
        let ready =
            finite && owned.count == 1 && bars.count == 1 && target.frame == global.firstMatch.frame
            && owned.firstMatch.frame == target.frame && owned.firstMatch.identifier == target.identifier
            && global.firstMatch.identifier == target.identifier
            && ShellFrameContainment.contains(forms.firstMatch.frame, in: window.frame)
            && window.frame.contains(target.frame) && forms.firstMatch.frame.contains(target.frame)
            && target.frame.minY >= bars.firstMatch.frame.maxY && target.frame.maxY <= clearBottom
            && target.isEnabled && target.frame.insetBy(dx: -0.5, dy: -0.5).contains(originalFrame)
            && originalValue != nil
            && target.value as? String == originalValue
        if !ready {
            captureNativeInputSelectionPage(
                in: app, checkpoint: "Editor binding",
                facts: "field: \(field); frames: \(frames); original frame: \(originalFrame); "
                    + "original raw: \(String(describing: originalValue)); "
                    + "current raw: \(String(describing: target.value)); "
                    + "bound: \(ready)"
            )
        }
        XCTAssertTrue(ready, "The same complete opening field must remain above its native keyboard.")
        return ready
    }

}

@MainActor
extension XCTestCase {
    struct HoldingInputObservation {
        let frame: CGRect
        let ready: Bool
        let matches: Int
        let details: String
    }

    func openingMovementDirection(
        _ field: String, in app: XCUIApplication, viewport: CGRect, positions: inout [String]
    ) -> Bool? {
        let order = [
            "native.investment.opening.quantity", "native.investment.opening.ownership",
            "native.investment.opening.cost",
        ]
        let forms = app.collectionViews.matching(identifier: "native.investment.opening.form")
        guard forms.count == 1, app.textFields.matching(identifier: field).allElementsBoundByIndex.isEmpty,
            let targetIndex = order.firstIndex(of: field)
        else {
            positions.append("Absent opening direction rejected: ambiguous Form, present target or unknown input.")
            return nil
        }
        var directions = Set<Bool>()
        for (index, identifier) in order.enumerated() where identifier != field {
            let count = forms.firstMatch.textFields.matching(identifier: identifier).count
            let globalCount = app.textFields.matching(identifier: identifier).count
            guard count <= 1, count == globalCount else {
                positions.append(
                    "Absent opening direction rejected: anchor \(identifier) counts \(count)/\(globalCount).")
                return nil
            }
            let anchor = holdingInputObservation(identifier, in: app)
            let clear = anchor.ready && viewport.contains(anchor.frame)
            positions.append("Opening direction anchor: \(identifier); clear: \(clear); \(anchor.details)")
            if clear { directions.insert(index < targetIndex) }
        }
        positions.append("Opening absent target: \(field); unique measured directions: \(directions)")
        return directions.count == 1 ? directions.first : nil
    }

    func holdingInputObservation(
        _ field: String, in app: XCUIApplication
    ) -> HoldingInputObservation {
        let opening = field.hasPrefix("native.investment.opening.")
        let formID = opening ? "native.investment.opening.form" : "native.investment.form"
        let tree = app.accessibilityTree
        let forms = tree?.all(.collectionView, formID) ?? []
        let fields = forms.flatMap { $0.all(.textField, field) }
        let cells = forms.flatMap { $0.all(.cell).filter { $0.contains(.textField, field) } }
        let count = fields.count, cellCount = cells.count
        let globalCount = tree?.all(.textField, field).count ?? 0
        let frame = count == 1 ? fields[0].frame : .null
        let caption = [
            "native.investment.quantity": "Quantity",
            "native.investment.ownership": "Your share, percent",
            "native.investment.cost": "Paid for the whole holding",
            "native.investment.opening.quantity": "Quantity",
            "native.investment.opening.ownership": "Your share, percent",
            "native.investment.opening.cost": "Paid for the whole holding",
        ][field]
        var captionFrame = frame
        var captionCount = 0
        if let caption {
            captionFrame = .null
            if cellCount == 1 {
                let labels = cells[0].all(.staticText).filter { $0.label == caption }
                captionCount = labels.count
                if captionCount == 1 { captionFrame = labels[0].frame }
            }
        }
        let hittable =
            count == 1 && app.collectionViews.matching(identifier: formID).textFields[field].firstMatch.isHittable
        let rectangles = [frame, captionFrame]
        let finite = rectangles.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let exact =
            forms.count == 1 && globalCount == 1 && count == 1 && cellCount == 1
            && (caption == nil || captionCount == 1)
        let details =
            "form/global/field/cell/label counts: \(forms.count)/\(globalCount)/\(count)/\(cellCount)/\(captionCount); "
            + "input: \(frame); caption: \(captionFrame); hittable: \(hittable); finite: \(finite)"
        return HoldingInputObservation(
            frame: finite ? frame.union(captionFrame) : .null, ready: exact && finite && hittable,
            matches: count, details: details)
    }
}

@MainActor
extension XCTestCase {
    func openHoldingAction(_ title: String, in app: XCUIApplication) {
        let russian = [
            "Stock split": "Дробление", "Edit opening": "Изменить начальные данные",
            "Edit asset details": "Изменить сведения об активе",
        ]
        let titles = [title, russian[title]].compactMap(\.self)
        lifeTap(app.buttons["native.investment.more"], in: app)
        lifeTap(app.buttons.matching(NSPredicate(format: "label IN %@", titles)).firstMatch, in: app)
    }
}

@MainActor
extension NativeInvestmentOpeningTests {
    func positionInvestmentReadout(_ identifier: String, in app: XCUIApplication) -> Bool {
        let order = [
            ["currentValue"], ownsWhole ? ["currentCost"] : [],
            ["trade.buy", "trade.sell", "selectedPrice", "price.edit", "currentQuantity", "quantityUnit"],
            ["currentOwnership"], ownsWhole ? [] : ["currentCost"], ["costCurrency", "positionDate"],
        ].flatMap(\.self).map { "native.investment." + $0 }
        guard let index = order.firstIndex(of: identifier) else {
            XCTFail("The current holding readout must have a known source position."); return false
        }
        let anchors = NSPredicate(format: "identifier IN %@", order)
        let candidates = app.collectionViews.containing(anchors)
        let windows = app.windows.containing(.navigationBar, identifier: "Investment holding")
        var observations: [String] = []
        var baseline: [CGRect] = []
        var originalPID: Int32?
        var visible = false
        for movement in 0...8 {
            let counts = [
                windows.count, candidates.count,
                app.navigationBars.matching(identifier: "Investment holding").count,
            ]
            observations.append("movement: \(movement)/8; target: \(identifier); global Window/List/bar: \(counts)")
            guard counts == [1, 1, 1] else { break }
            let window = windows.firstMatch, lists = window.collectionViews.containing(anchors)
            let bars = window.navigationBars.matching(identifier: "Investment holding"), tabs = window.tabBars
            observations.append("owned List/bar/tab counts: \(lists.count)/\(bars.count)/\(tabs.count)")
            guard lists.count == 1, bars.count == 1, tabs.count <= 1 else { break }
            let tabFrames = tabs.allElementsBoundByIndex.map(\.frame)
            let frames = [window.frame, lists.firstMatch.frame, bars.firstMatch.frame] + tabFrames
            let indicators = lists.firstMatch.otherElements.matching(
                NSPredicate(format: "label BEGINSWITH %@", "Vertical scroll bar")
            ).allElementsBoundByIndex.map(\.frame)
            let header = String(app.debugDescription.prefix { $0 != "\n" })
            observations.append("raw hosts: \(frames); native scroll bounds: \(indicators); application: \(header)")
            guard let marker = header.range(of: "pid: "),
                let pid = Int32(header[marker.upperBound...].prefix(while: { $0.isNumber })), pid > 0,
                !app.keyboards.firstMatch.exists,
                frames.allSatisfy({ !$0.isNull && !$0.isEmpty && !$0.isInfinite }),
                (frames + indicators).allSatisfy({
                    [$0.minX, $0.minY, $0.maxX, $0.maxY].allSatisfy { $0.isFinite }
                })
            else { break }
            if baseline.isEmpty { baseline = frames; originalPID = pid }
            let normalized = [baseline, frames].map { hosts in
                hosts.dropFirst().compactMap { ShellFrameContainment.comparisonFrame($0, in: frames[0]) }
            }
            observations.append("Window-normalized hosts: \(normalized)")
            guard originalPID == pid, ShellFrameContainment.equivalentFrame(baseline[0], frames[0]),
                normalized.allSatisfy({ hosts in
                    hosts.count == frames.count - 1 && hosts.allSatisfy({ frames[0].contains($0) })
                }),
                zip(normalized[0], normalized[1]).allSatisfy({ ShellFrameContainment.equivalentFrame($0, $1) })
            else { break }
            let body = frames[1].intersection(frames[0])
            let visibleIndicators = indicators.filter { !$0.isEmpty && $0.intersects(body) }
            let top = max(max(body.minY, frames[2].maxY), visibleIndicators.map(\.minY).max() ?? body.minY)
            let bottom = min(
                min(body.maxY, tabFrames.map(\.minY).min() ?? body.maxY),
                visibleIndicators.map(\.maxY).min() ?? body.maxY)
            let viewport = CGRect(x: body.minX, y: top, width: body.width, height: max(0, bottom - top))
            observations.append("clear detail viewport: \(viewport)")
            guard ShellFrameContainment.contains(viewport, in: frames[0]),
                let facts = openingReviewFactFrames(
                    order,
                    form: { tree in
                        tree.all(.window).first { $0.contains(.navigationBar, "Investment holding") }?
                            .all(.collectionView).first { list in order.contains { list.contains(nil, $0) } }
                    }, in: app, log: &observations)
            else { break }
            let direction = openingReviewFactDirection(index, facts: facts, viewport: viewport)
            observations.append("target frame: \(String(describing: facts[index])); direction: \(direction)")
            if direction.visible {
                let targets = lists.firstMatch.descendants(matching: .any).matching(identifier: identifier)
                let count = targets.count
                let hittable = count == 1 && targets.firstMatch.isHittable
                observations.append("owned visible readout count/hittable: \(count)/\(hittable)")
                visible = hittable
                break
            }
            guard movement < 8, let moveUp = direction.moveUp,
                moveOpeningReviewFact(
                    facts[index], moveUp: moveUp, in: lists.firstMatch, viewport: viewport, log: &observations)
            else { break }
        }
        attachFailureHierarchy(
            !visible, observations, named: "Current holding readout arrangement full AX · " + identifier, in: app)
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = "Current holding readout arrangement original window · " + identifier
        image.lifetime = .keepAlways; add(image)
        XCTAssertTrue(visible, "The current holding readout must have one known visible route in its actual List.")
        return visible
    }

    func positionOpeningReviewFact(
        _ identifier: String, in app: XCUIApplication, viewport: () -> (frame: CGRect, details: String)
    ) -> Bool {
        let order = ["original", "corrected"].flatMap { group in
            ["quantity", "ownership", "cost", "date", "policy", "account"].map {
                "native.investment.opening.\(group).\($0)"
            }
        }
        guard let index = order.firstIndex(of: identifier) else { return false }
        let forms = app.collectionViews.matching(identifier: "native.investment.opening.form")
        let bars = app.navigationBars.matching(identifier: "Edit investment opening")
        let saves = app.buttons.matching(identifier: "native.investment.opening.save")
        let windows = app.windows.containing(.collectionView, identifier: "native.investment.opening.form")
            .containing(.navigationBar, identifier: "Edit investment opening")
            .containing(.button, identifier: "native.investment.opening.save")
        let scale = XCUIScreen.main.screenshot().image.scale
        var observations = ["Original native capture scale: \(scale)"]
        var previousForm: CGRect?
        var baseline: [CGRect] = []
        var originalPID: Int32?
        var visible = false
        for movement in 0...4 {
            observations.append(
                "movement: \(movement)/4; target: \(identifier); Form/bar/Save/window counts: "
                    + "\(forms.count)/\(bars.count)/\(saves.count)/\(windows.count)")
            guard forms.count == 1, bars.count == 1, saves.count == 1, windows.count == 1 else { break }
            let body = viewport()
            let header = String(app.debugDescription.prefix { $0 != "\n" })
            let frames = [
                windows.firstMatch.frame, forms.firstMatch.frame, bars.firstMatch.frame, saves.firstMatch.frame,
            ]
            observations.append("hosts: \(frames); clear: \(body.frame); \(body.details); application: \(header)")
            guard let marker = header.range(of: "pid: "),
                let pid = Int32(header[marker.upperBound...].prefix(while: { $0.isNumber })), pid > 0,
                !app.keyboards.firstMatch.exists, !body.frame.isEmpty, !body.frame.isNull,
                saves.firstMatch.label == "Save", saves.firstMatch.isEnabled,
                saves.firstMatch.isHittable,
                (frames + [body.frame]).allSatisfy({
                    !$0.isNull && !$0.isEmpty && !$0.isInfinite
                        && [$0.minX, $0.minY, $0.maxX, $0.maxY].allSatisfy { $0.isFinite }
                })
            else { break }
            if baseline.isEmpty { baseline = frames; originalPID = pid }
            let normalized = [baseline, frames].map { hosts in
                hosts.dropFirst().compactMap { ShellFrameContainment.comparisonFrame($0, in: frames[0]) }
            }
            observations.append("Window-normalized hosts: \(normalized)")
            guard originalPID == pid,
                ShellFrameContainment.equivalentFrame(baseline[0], frames[0]),
                normalized.allSatisfy({ hosts in
                    hosts.count == frames.count - 1 && hosts.allSatisfy({ frames[0].contains($0) })
                }),
                InvestmentOpeningDiscoveryGeometry.equivalent(normalized[1][0], normalized[0][0], scale: scale),
                previousForm.map({
                    InvestmentOpeningDiscoveryGeometry.equivalent(normalized[1][0], $0, scale: scale)
                }) ?? true,
                zip(normalized[0].dropFirst(), normalized[1].dropFirst()).allSatisfy({
                    ShellFrameContainment.equivalentFrame($0, $1)
                }),
                let facts = openingReviewFactFrames(
                    order, form: { $0.all(.collectionView, "native.investment.opening.form").first }, in: app,
                    log: &observations, allowsNone: true)
            else { break }
            previousForm = normalized[1][0]
            var direction = openingReviewFactDirection(index, facts: facts, viewport: body.frame)
            if facts.isEmpty, let anchor = openingReviewLeadingAnchor(in: forms.firstMatch, viewport: body.frame) {
                observations.append("leading anchor: \(anchor)")
                direction = (true, false)
            }
            observations.append("target frame: \(String(describing: facts[index])); direction: \(direction)")
            if direction.visible { visible = true; break }
            guard movement < 4, let moveUp = direction.moveUp else { break }
            guard
                moveOpeningReviewFact(
                    facts[index], moveUp: moveUp, in: forms.firstMatch, viewport: body.frame, log: &observations)
            else { break }
        }
        attachFailureHierarchy(
            !visible, observations, named: "Direct opening Review fact reach full AX · " + identifier, in: app)
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = "Direct opening Review fact reach original window · " + identifier
        image.lifetime = .keepAlways; add(image)
        XCTAssertTrue(visible, "The direct Review fact must have unique owners and a measured visible native route.")
        return visible
    }

    private func moveOpeningReviewFact(
        _ frame: CGRect?, moveUp: Bool, in form: XCUIElement, viewport: CGRect, log: inout [String]
    ) -> Bool {
        let distance =
            frame.map { $0.midY - viewport.midY }
            ?? (moveUp ? viewport.height - 88 : 88 - viewport.height)
        let travel = frame == nil ? abs(distance) : min(abs(distance), viewport.height / 2)
        let direction: CGFloat = distance > 0 ? 1 : -1
        let startY = direction > 0 ? viewport.maxY - 44 : viewport.minY + 44
        let endY = startY - direction * travel
        let startPoint = CGPoint(x: viewport.midX, y: startY)
        let endPoint = CGPoint(x: viewport.midX, y: endY)
        let basis = frame == nil ? "ordered-anchor clear span" : "realized fact center distance"
        log.append(
            "\(basis): \(distance); native drag requested: \(travel); "
                + "start/end: \(startPoint)/\(endPoint)")
        guard distance.isFinite, travel.isFinite, travel > 0, viewport.height > 88,
            viewport.contains(startPoint), viewport.contains(endPoint)
        else { return false }
        let host = form.frame, origin = form.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: startPoint.x - host.minX, dy: startPoint.y - host.minY))
        let end = origin.withOffset(CGVector(dx: endPoint.x - host.minX, dy: endPoint.y - host.minY))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        return true
    }

    private func openingReviewFactFrames(
        _ order: [String], form: (NativeAXNode) -> NativeAXNode?, in app: XCUIApplication, log: inout [String],
        allowsNone: Bool = false
    ) -> [Int: CGRect]? {
        guard let tree = app.accessibilityTree, let host = form(tree) else { return nil }
        var frames: [Int: CGRect] = [:]
        for (index, identifier) in order.enumerated() {
            let local = host.all(nil, identifier), global = tree.all(nil, identifier)
            log.append("fact \(identifier); scoped/global counts: \(local.count)/\(global.count)")
            guard local.count <= 1, global.count == local.count else { return nil }
            if local.count == 1 {
                let frame = local[0].frame
                log.append("realized fact \(identifier): \(frame)")
                guard frame == global[0].frame, !frame.isNull, !frame.isEmpty, !frame.isInfinite,
                    [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy({ $0.isFinite })
                else { return nil }
                frames[index] = frame
            }
        }
        return frames.isEmpty && !allowsNone ? nil : frames
    }

    private func openingReviewLeadingAnchor(in form: XCUIElement, viewport: CGRect) -> CGRect? {
        let feedback = form.staticTexts.matching(NSPredicate(format: "label == %@", "Changes were not saved"))
        if feedback.count == 1, feedback.firstMatch.frame.intersects(viewport) { return feedback.firstMatch.frame }
        let heading = form.staticTexts["Original opening"]
        return heading.exists && heading.frame.minY >= viewport.midY ? heading.frame : nil
    }

    private func openingReviewFactDirection(
        _ target: Int, facts: [Int: CGRect], viewport: CGRect
    ) -> (moveUp: Bool?, visible: Bool) {
        if let frame = facts[target] {
            guard frame.height <= viewport.height, frame.minX >= viewport.minX, frame.maxX <= viewport.maxX
            else { return (nil, false) }
            if ShellFrameContainment.contains(frame, in: viewport) { return (nil, true) }
            if frame.maxY > viewport.maxY { return (true, false) }
            if frame.minY < viewport.minY { return (false, false) }
            return (nil, false)
        }
        let directions = Set(
            facts.compactMap { index, frame -> Bool? in
                frame.intersects(viewport) ? index < target : nil
            })
        return (directions.count == 1 ? directions.first : nil, false)
    }
}

private enum InvestmentOpeningDiscoveryGeometry {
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
extension NativeInvestmentOpeningTests {
    func testOpeningDiscoveryGeometryAcceptsObservedG20Form() {
        let baseline = CGRect(x: 0, y: 62, width: 402, height: 812)
        let observed = CGRect(x: 0, y: 62, width: 402, height: 811.9999999999997)
        XCTAssertTrue(InvestmentOpeningDiscoveryGeometry.equivalent(observed, baseline, scale: 3))
        XCTAssertTrue(InvestmentOpeningDiscoveryGeometry.equivalent(baseline, observed, scale: 3))
        let original = CGRect(x: 0, y: 62, width: 402, height: 812.0000000000001)
        XCTAssertTrue(InvestmentOpeningDiscoveryGeometry.equivalent(observed, original, scale: 3))
    }

    func testOpeningDiscoveryGeometryStopsAtOnePhysicalPixel() {
        let baseline = CGRect(x: 0, y: 0, width: 402, height: 874)
        let boundary = CGFloat(874) + CGFloat(1) / 3
        let atBoundary = CGRect(x: 0, y: 0, width: 402, height: boundary)
        let beyond = CGRect(x: 0, y: 0, width: 402, height: boundary.nextUp)
        XCTAssertTrue(InvestmentOpeningDiscoveryGeometry.equivalent(atBoundary, baseline, scale: 3))
        XCTAssertFalse(InvestmentOpeningDiscoveryGeometry.equivalent(beyond, baseline, scale: 3))
        XCTAssertFalse(InvestmentOpeningDiscoveryGeometry.equivalent(baseline, beyond, scale: 3))
    }

    func testOpeningDiscoveryGeometryRejectsInvalidAndOverflowingMeasurements() {
        let baseline = CGRect(x: 0, y: 0, width: 402, height: 874)
        let scales: [CGFloat] = [0, -1, .nan, .infinity, -.infinity, .greatestFiniteMagnitude]
        for scale in scales {
            XCTAssertFalse(InvestmentOpeningDiscoveryGeometry.equivalent(baseline, baseline, scale: scale))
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
            CGRect(x: CGFloat.greatestFiniteMagnitude, y: 0, width: CGFloat.greatestFiniteMagnitude, height: 1),
        ]
        for frame in invalid {
            XCTAssertFalse(InvestmentOpeningDiscoveryGeometry.equivalent(frame, frame, scale: 3))
            XCTAssertFalse(InvestmentOpeningDiscoveryGeometry.equivalent(frame, baseline, scale: 3))
            XCTAssertFalse(InvestmentOpeningDiscoveryGeometry.equivalent(baseline, frame, scale: 3))
        }
    }

    func testOpeningDiscoveryGeometryRejectsCumulativeBaselineDrift() {
        let baseline = CGRect(x: 0, y: 62, width: 402, height: 812)
        let previous = CGRect(x: 0, y: 62.25, width: 402, height: 812)
        let current = CGRect(x: 0, y: 62.5, width: 402, height: 812)
        XCTAssertTrue(InvestmentOpeningDiscoveryGeometry.equivalent(previous, baseline, scale: 3))
        XCTAssertTrue(InvestmentOpeningDiscoveryGeometry.equivalent(current, previous, scale: 3))
        XCTAssertFalse(InvestmentOpeningDiscoveryGeometry.equivalent(current, baseline, scale: 3))
    }
}

@MainActor
extension NativeInvestmentOpeningTests {
    func positionOpeningField(_ target: XCUIElement, in app: XCUIApplication) {
        let form = app.collectionViews["native.investment.opening.form"]
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        func viewport() -> CGRect {
            let bounds = form.frame.intersection(app.windows.firstMatch.frame)
            let top = max(bounds.minY, app.navigationBars["Edit investment opening"].frame.maxY) + 4
            let action = app.buttons["native.investment.opening.review"]
            let bottom = action.exists ? min(bounds.maxY, action.frame.minY) - 4 : bounds.maxY - 4
            return CGRect(x: bounds.minX, y: top, width: bounds.width, height: max(0, bottom - top))
        }
        if target.exists && target.isHittable && viewport().contains(target.frame) { return }
        attach(app, named: "Opening field positioning failure")
        XCTAssertTrue(target.exists); XCTAssertTrue(target.isHittable)
        XCTAssertTrue(
            viewport().contains(target.frame),
            "The complete native opening field must fit between the title and pinned Review before its one tap.")
    }
}

@MainActor
extension NativeInvestmentOpeningTests {
    func assertCash(in app: XCUIApplication) {
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("€500.00"))
    }
}

@MainActor
extension NativeInvestmentOpeningTests {
    func attach(_ app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name; screenshot.lifetime = .keepAlways; add(screenshot)
    }
}

@MainActor
extension XCTestCase {
    func positionHoldingControl(_ field: String, in app: XCUIApplication) -> Bool {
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
        let name = opening ? "Opening control" : "Holding control"
        attachFailureHierarchy(!clear, positions, named: name + " complete row before one tap · " + field, in: app)
        let pixels = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        pixels.name = name + " original native window before one tap · " + field
        pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertTrue(clear, "The unique complete control and its caption must be clear before one ordinary tap.")
        XCTAssertTrue(clear, "The complete original input row must fit its current native viewport before one tap.")
        return clear
    }

    private func holdingKnownCostObservation(in app: XCUIApplication) -> HoldingInputObservation {
        let identifier = "native.investment.knownCost"
        let controls = app.switches.matching(identifier: identifier)
        let cells = app.cells.containing(.switch, identifier: identifier)
        let count = controls.count, cellCount = cells.count
        let frame = count == 1 ? controls.firstMatch.frame : .null
        let labels = cells.staticTexts.matching(NSPredicate(format: "label == %@", "I know what I paid"))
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

    func chooseHoldingCurrency(in app: XCUIApplication) -> Bool {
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
        attachFailureHierarchy(
            !clear, positions, named: "Holding currency bounded arrangement and original full hierarchy", in: app)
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

    func investmentInputViewport(in app: XCUIApplication, opening: Bool) -> (frame: CGRect, details: String) {
        let formID = opening ? "native.investment.opening.form" : "native.investment.form"
        let barID = opening ? "Edit investment opening" : "New investment holding"
        guard let tree = app.accessibilityTree else { return (.null, "no accessibility snapshot") }
        let forms = tree.all(.collectionView, formID), bars = tree.all(.navigationBar, barID)
        let windows = tree.all(.window).filter {
            $0.contains(.collectionView, formID) && $0.contains(.navigationBar, barID)
        }
        let actionIDs =
            opening
            ? ["native.investment.opening.review", "native.investment.opening.save"] : ["native.investment.save"]
        let actions = tree.all(.button).filter { actionIDs.contains($0.identifier) }
        let counts = "window/form/nav/command counts: \(windows.count)/\(forms.count)/\(bars.count)/\(actions.count)"
        guard windows.count == 1, forms.count == 1, bars.count == 1, actions.count == 1 else { return (.null, counts) }
        let ownedActions = windows[0].all(.button).filter { actionIDs.contains($0.identifier) }
        guard ownedActions.count == 1, ownedActions[0].identifier == actions[0].identifier,
            ownedActions[0].frame == actions[0].frame
        else { return (.null, counts + "; window command count: \(ownedActions.count)") }
        let window = windows[0].frame
        let form = forms[0].frame, bar = bars[0].frame, save = ownedActions[0].frame
        let indicators = forms[0].all(.other).filter { $0.label.hasPrefix("Vertical scroll bar") }.map(\.frame)
        let details =
            counts + "; command: \(ownedActions[0].identifier); window: \(window); form: \(form); "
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

extension NativeTestBook {
    static let investmentCash = NativeTestBook(currency: "EUR").account("Investment cash", opening: "500")
    static let deliveryCash = NativeTestBook(currency: "EUR").account("Delivery cash", opening: "500")
}

@MainActor
extension XCTestCase {
    func attachFailureHierarchy(_ failed: Bool, _ facts: [String], named name: String, in app: XCUIApplication) {
        guard failed else { return }
        let hierarchy = XCTAttachment(string: facts.joined(separator: "\n") + "\n\n" + app.debugDescription)
        hierarchy.name = name; hierarchy.lifetime = .keepAlways; add(hierarchy)
    }
}

@MainActor
func dragInvestmentForm(
    toward target: XCUIElement, viewport: CGRect, absentStep: CGFloat, down: Bool, in app: XCUIApplication
) {
    let room = viewport.isNull || viewport.isEmpty ? 2 * absentStep : viewport.height * 0.6
    var distance = absentStep
    if target.exists, !viewport.isNull, !viewport.isEmpty {
        let frame = target.frame
        let overflow = down ? viewport.minY - frame.minY : frame.maxY - viewport.maxY
        distance = min(room, max(60, overflow + 24))
    }
    let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: down ? distance : -distance)))
}
