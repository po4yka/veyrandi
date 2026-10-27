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
        guard
            investmentSelectionEditorIsBound(
                field: field, originalFrame: originalFrame, originalValue: originalValue, in: app)
        else { return nil }
        let inline = app.menuItems["Select All"]
        if inline.exists {
            let available = inline.waitForExistence(timeout: shellTimeout)
            XCTAssertTrue(available)
            return available ? inlineInvestmentSelectAll(in: app) : nil
        }
        guard revealInvestmentSelectionPage(in: app) else { return nil }
        guard
            investmentSelectionEditorIsBound(
                field: field, originalFrame: originalFrame, originalValue: originalValue, in: app)
        else { return nil }
        return expandedInvestmentSelectAll(in: app)
    }

    private func inlineInvestmentSelectAll(in app: XCUIApplication) -> XCUIElement? {
        let label = NSPredicate(format: "label == %@", "Select All")
        let global = app.menuItems.matching(label)
        let windows = app.windows.containing(.menuItem, identifier: "Select All")
        guard global.count == 1, windows.count == 1 else {
            captureInvestmentSelectionPage(in: app, checkpoint: "Inline Select All", facts: "Ambiguous action/window.")
            XCTFail("The inline native Select All must remain unique in one app window.")
            return nil
        }
        let window = windows.firstMatch
        let owners = window.collectionViews.containing(.menuItem, identifier: "Select All")
            .allElementsBoundByIndex.filter { $0.children(matching: .menuItem).matching(label).count == 1 }
        guard owners.count == 1, app.keyboards.count == 1 else {
            captureInvestmentSelectionPage(in: app, checkpoint: "Inline Select All", facts: "Ambiguous owner/keyboard.")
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
        captureInvestmentSelectionPage(
            in: app, checkpoint: "Inline Select All", facts: "frames: \(frames); complete bound action: \(ready)")
        XCTAssertTrue(ready, "The complete inline Select All must be uniquely owned, clear, enabled and hittable.")
        return ready ? target : nil
    }

    private func expandedInvestmentSelectAll(in app: XCUIApplication) -> XCUIElement? {
        let exactLabel = NSPredicate(format: "label == %@", "Select All")
        let global = app.buttons.matching(exactLabel)
        let appeared = global.firstMatch.waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(appeared)
        let windows = app.windows.containing(.button, identifier: "Select All")
        guard appeared, global.count == 1, windows.count == 1 else {
            captureInvestmentSelectionPage(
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
            captureInvestmentSelectionPage(
                in: app, checkpoint: "Expanded Select All",
                facts: "CollectionView/window Button/keyboard counts: "
                    + "\(collections.count)/\(windowButtons.count)/\(keyboards.count)")
            XCTFail("One expanded CollectionView must own the exact action above one native keyboard.")
            return nil
        }
        let collection = collections.firstMatch, owned = collection.buttons.matching(exactLabel)
        guard owned.count == 1 else {
            captureInvestmentSelectionPage(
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
        captureInvestmentSelectionPage(
            in: app, checkpoint: "Expanded Select All",
            facts: "global/window/collection/owned/keyboard counts: "
                + "\(global.count)/\(windowButtons.count)/\(collections.count)/\(owned.count)/\(keyboards.count); "
                + "same action: \(sameAction); window/collection/Button/keyboard/assistants: \(frames); "
                + "complete above clear bottom: \(ready)/\(clearBottom)")
        XCTAssertTrue(ready, "The complete unique expanded Select All must be enabled, hittable and at least44points.")
        return ready ? target : nil
    }

    private func revealInvestmentSelectionPage(in app: XCUIApplication) -> Bool {
        if app.menuItems["Select All"].exists { return true }
        let nextLabel = NSPredicate(format: "label == %@", "Next Page")
        let globalNext = app.buttons.matching(nextLabel)
        let globalNextCount = globalNext.count
        let windows = app.windows.containing(.button, identifier: "Next Page")
        let windowCount = windows.count
        guard windowCount == 1, globalNextCount == 1 else {
            captureInvestmentSelectionPage(
                in: app, checkpoint: "Before Next Page",
                facts: "menu window/global Next counts: \(windowCount)/\(globalNextCount)")
            XCTFail("The native Investment edit menu must belong to one app window.")
            return false
        }
        let window = windows.firstMatch
        let owners = window.otherElements.containing(.button, identifier: "Next Page").allElementsBoundByIndex.filter {
            $0.descendants(matching: .menuItem).count >= 1
                && $0.children(matching: .button).matching(nextLabel).count == 1
        }
        guard owners.count == 1 else {
            captureInvestmentSelectionPage(
                in: app, checkpoint: "Before Next Page", facts: "menu owner count: \(owners.count)")
            XCTFail("One native edit-menu Other must own MenuItems and a direct-child Next Page Button.")
            return false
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
        captureInvestmentSelectionPage(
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
        guard ready else { return false }
        next.firstMatch.tap()
        captureInvestmentSelectionPage(
            in: app, checkpoint: "After one Next Page", facts: "One native Next Page tap completed.")
        return true
    }

    private func captureInvestmentSelectionPage(in app: XCUIApplication, checkpoint: String, facts: String) {
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Original Investment native selection page · " + checkpoint
        pixels.lifetime = .keepAlways; add(pixels)
        let tree = XCTAttachment(string: facts + "\n\n" + app.debugDescription)
        tree.name = "Original Investment native selection page full AX · " + checkpoint
        tree.lifetime = .keepAlways; add(tree)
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
            captureInvestmentSelectionPage(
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
            && target.isEnabled && target.frame == originalFrame && originalValue != nil
            && target.value as? String == originalValue
        captureInvestmentSelectionPage(
            in: app, checkpoint: "Editor binding",
            facts: "field: \(field); frames: \(frames); original frame: \(originalFrame); "
                + "original raw: \(String(describing: originalValue)); "
                + "current raw: \(String(describing: target.value)); "
                + "bound: \(ready)"
        )
        XCTAssertTrue(ready, "The same complete opening field must remain above its native keyboard.")
        return ready
    }

}

@MainActor
extension NativeInvestmentOpeningTests {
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
        let forms = app.collectionViews.matching(
            identifier: opening ? "native.investment.opening.form" : "native.investment.form")
        let fields = forms.textFields.matching(identifier: field)
        let cells = forms.cells.containing(.textField, identifier: field)
        let count = fields.count, cellCount = cells.count
        let globalCount = app.textFields.matching(identifier: field).count
        let frame = count == 1 ? fields.firstMatch.frame : .null
        let caption = [
            "native.investment.quantity": "Position quantity",
            "native.investment.ownership": "Ownership percent",
            "native.investment.cost": "Full position cost basis",
            "native.investment.opening.quantity": "Position quantity",
            "native.investment.opening.ownership": "Ownership percent",
            "native.investment.opening.cost": "Full position cost basis",
        ][field]
        var captionFrame = frame
        var captionCount = 0
        if let caption {
            captionFrame = .null
            if cellCount == 1 {
                let labels = cells.firstMatch.staticTexts.matching(NSPredicate(format: "label == %@", caption))
                captionCount = labels.count
                if captionCount == 1 { captionFrame = labels.firstMatch.frame }
            }
        }
        let hittable = count == 1 && fields.firstMatch.isHittable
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
extension NativeInvestmentOpeningTests {
    func positionInvestmentReadout(_ identifier: String, in app: XCUIApplication) -> Bool {
        let order = [
            "quantityUnit", "costCurrency", "currentQuantity", "currentOwnership", "currentCost", "currentValue",
            "positionDate", "opening.edit", "asset.edit", "trade.buy", "trade.sell", "selectedPrice", "price.edit",
            "price.new",
        ].map { "native.investment." + $0 }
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
        for movement in 0...4 {
            let counts = [
                windows.count, candidates.count,
                app.navigationBars.matching(identifier: "Investment holding").count,
            ]
            observations.append("movement: \(movement)/4; target: \(identifier); global Window/List/bar: \(counts)")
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
                !app.keyboards.firstMatch.exists, lists.firstMatch.isHittable,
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
                let facts = openingReviewFactFrames(order, form: lists.firstMatch, in: app, log: &observations)
            else { break }
            let direction = openingReviewFactDirection(index, facts: facts, viewport: viewport)
            observations.append("target frame: \(String(describing: facts[index])); direction: \(direction)")
            if direction.visible { visible = true; break }
            guard movement < 4, let moveUp = direction.moveUp,
                moveOpeningReviewFact(
                    facts[index], moveUp: moveUp, in: lists.firstMatch, viewport: viewport, log: &observations)
            else { break }
        }
        let facts = XCTAttachment(string: observations.joined(separator: "\n") + "\n\n" + app.debugDescription)
        facts.name = "Current holding readout arrangement full AX · " + identifier
        facts.lifetime = .keepAlways; add(facts)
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
                let facts = openingReviewFactFrames(order, form: forms.firstMatch, in: app, log: &observations)
            else { break }
            previousForm = normalized[1][0]
            let direction = openingReviewFactDirection(index, facts: facts, viewport: body.frame)
            observations.append("target frame: \(String(describing: facts[index])); direction: \(direction)")
            if direction.visible { visible = true; break }
            guard movement < 4, let moveUp = direction.moveUp else { break }
            guard
                moveOpeningReviewFact(
                    facts[index], moveUp: moveUp, in: forms.firstMatch, viewport: body.frame, log: &observations)
            else { break }
        }
        let facts = XCTAttachment(string: observations.joined(separator: "\n") + "\n\n" + app.debugDescription)
        facts.name = "Direct opening Review fact reach full AX · " + identifier
        facts.lifetime = .keepAlways; add(facts)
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
        _ order: [String], form: XCUIElement, in app: XCUIApplication, log: inout [String]
    ) -> [Int: CGRect]? {
        var frames: [Int: CGRect] = [:]
        for (index, identifier) in order.enumerated() {
            let local = form.descendants(matching: .any).matching(identifier: identifier)
            let global = app.descendants(matching: .any).matching(identifier: identifier)
            log.append("fact \(identifier); scoped/global counts: \(local.count)/\(global.count)")
            guard local.count <= 1, global.count == local.count else { return nil }
            if local.count == 1 {
                let frame = local.firstMatch.frame
                log.append("realized fact \(identifier): \(frame)")
                guard frame == global.firstMatch.frame, !frame.isNull, !frame.isEmpty, !frame.isInfinite,
                    [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy({ $0.isFinite })
                else { return nil }
                frames[index] = frame
            }
        }
        return frames.isEmpty ? nil : frames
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
                ShellFrameContainment.contains(frame, in: viewport) ? index < target : nil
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
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = name + " hierarchy"; hierarchy.lifetime = .keepAlways; add(hierarchy)
    }
}
