import UIKit
import XCTest

/// Measures installed native content. The system contrast audit and retained pixels are diagnostic evidence;
/// their result does not stand in for VoiceOver, other appearances, or every Planning owner.
@MainActor
final class NativePlanningContrastTests: XCTestCase {
    func testLightGoalRegularValuesAndMeaningfulCaptionContrast() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = await createBackingAccount()
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.goal.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        guard create.exists else { return }
        create.tap()
        let name = app.textFields["native.goal.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Contrast goal")
        app.shellElement("native.goal.currency").tap()
        app.buttons["EUR"].firstMatch.tap()
        let amount = app.textFields["native.goal.amount"]
        amount.tap()
        amount.typeText("300")
        let save = app.buttons["native.goal.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.goal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row.")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        let target = app.shellElement("native.goal.target")
        XCTAssertTrue(target.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(target.label.contains("300.00"), "The combined row speaks the amount. Label: \(target.label)")
        let funded = app.shellElement("native.goal.funded")
        XCTAssertTrue(funded.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(funded.label.contains("0.00"), "The combined row speaks the amount. Label: \(funded.label)")
        let caption = app.staticTexts["Saving a goal does not assign cash."]
        XCTAssertTrue(caption.exists)
        let light = try await waitForShellCanvas(in: target, appearance: .light)
        XCTAssertTrue(light, "Audit the actual light canvas, not the requested OS setting alone.")
        capture(target, name: "Goal target regular value EUR300 on light row")
        capture(funded, name: "Goal funded regular zero value on light row")
        capture(caption, name: "Goal meaningful footnote caption on light row")
        captureScreen(app, name: "Light goal exact values and meaningful caption")
        try app.performAccessibilityAudit(for: .contrast)
    }

    func testLightBudgetRegularLimitAndMeaningfulCaptionContrast() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = await createBackingAccount()
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.budget.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        guard create.exists else { return }
        create.tap()
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Contrast limit")
        await selectNativeBudgetEuro(after: name, raw: "Contrast limit", in: app)
        let limit = app.textFields["native.budget.limit"]
        limit.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        limit.typeText("150")
        await completeNativeBudgetInput(limit, raw: "150", in: app, numeric: true)
        let save = app.buttons["native.budget.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        let amount = app.staticTexts["€150.00"].firstMatch
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        let caption = app.staticTexts["Expense limit"].firstMatch
        XCTAssertTrue(caption.exists)
        let light = try await waitForShellCanvas(in: amount, appearance: .light)
        XCTAssertTrue(light, "Audit the actual light canvas, not the requested OS setting alone.")
        capture(amount, name: "Budget regular limit EUR150 on light row")
        capture(caption, name: "Budget meaningful expense-limit caption on light row")
        try measure(amount, expected: "€150.00", name: "Budget exact original limit")
        XCTAssertEqual(caption.label, "Expense limit", "Measure the exact complete native caption leaf.")
        XCTAssertTrue(app.windows.firstMatch.frame.contains(caption.frame), "The complete caption must be visible.")
        try measure(caption, completeTextLeaf: true, name: "Budget original expense-limit caption")
        captureScreen(app, name: "Light budget exact limit and meaningful caption")
        // The pace chart separates the facts from the period rows, so the page is audited in two frames: the facts
        // at the top of the page, where only the tab bar can cover text, then the period header framed below.
        try auditBudgetContrast(app, frame: "facts", ignoringBars: true)
        let window = app.windows.firstMatch.frame
        let center = window.insetBy(dx: 8, dy: 200)
        var periodHeaders: [XCUIElement] = []
        for _ in 0..<8 where periodHeaders.isEmpty {
            periodHeaders = app.staticTexts.matching(identifier: "native.budget.period")
                .allElementsBoundByIndex.filter { window.contains($0.frame) }
            if periodHeaders.isEmpty { app.swipeUp() }
        }
        let edgeHeader = try XCTUnwrap(
            periodHeaders.min { abs($0.frame.midY - center.midY) < abs($1.frame.midY - center.midY) })
        if try frameBudgetAudit(app, heading: edgeHeader, required: [], center: center) {
            try auditPeriodFrame(app, header: edgeHeader, center: center, ignoringBars: false)
        } else {
            for _ in 0..<10 where !center.contains(edgeHeader.frame) {
                let moveDown = edgeHeader.frame.midY < center.midY
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                start.press(
                    forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: moveDown ? 100 : -100)))
            }
            try auditPeriodFrame(app, header: edgeHeader, center: center, ignoringBars: true)
        }
    }

    /// Measures the centered original period header and audits the whole screen around it.
    private func auditPeriodFrame(
        _ app: XCUIApplication, header: XCUIElement, center: CGRect, ignoringBars: Bool
    ) throws {
        XCTAssertTrue(center.contains(header.frame), "Audit the complete original header clear of scroll edges.")
        capture(header, name: "Budget original period header centered before unchanged full contrast audit")
        captureScreen(app, name: "Budget whole viewport before unchanged full contrast audit")
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Budget centered full contrast audit hierarchy"; hierarchy.lifetime = .keepAlways
        add(hierarchy)
        try measure(
            header, expected: header.label.components(separatedBy: " – ").first,
            name: "Budget original period start date")
        try auditBudgetContrast(app, frame: "period", ignoringBars: ignoringBars)
    }

    /// The whole-screen contrast audit of one frame of the budget page. At the top of the page the tab bar can cover
    /// the text below the fold, which the person does not see; a framed period keeps every text complete instead.
    private func auditBudgetContrast(_ app: XCUIApplication, frame: String, ignoringBars: Bool) throws {
        let bars = [app.navigationBars.firstMatch.frame, app.tabBars.firstMatch.frame]
        try app.performAccessibilityAudit(for: .contrast) { issue in
            let element = issue.element
            if ignoringBars, let element, element.exists, bars.contains(where: { element.frame.intersects($0) }) {
                let covered = XCTAttachment(
                    string: "Covered by a bar in the \(frame) frame: \(element.debugDescription)")
                covered.name = "Budget contrast issue under a bar"; covered.lifetime = .keepAlways; self.add(covered)
                return true
            }
            let details = XCTAttachment(
                string: "type: \(issue.auditType.rawValue); compact: \(issue.compactDescription); "
                    + "details: \(issue.detailedDescription)\n"
                    + (element?.debugDescription ?? "No associated accessibility element"))
            details.name = "Every unhandled Budget contrast issue (\(frame))"; details.lifetime = .keepAlways
            self.add(details)
            if let element, element.exists { self.capture(element, name: "Unhandled Budget issue element") }
            self.captureScreen(app, name: "Whole Budget screen for unhandled contrast issue (\(frame))")
            return false
        }
    }

    private func measure(
        _ element: XCUIElement, expected: String? = nil, completeTextLeaf: Bool = false, name: String
    ) throws {
        let pixels = try XCTUnwrap(element.screenshot().image.cgImage)
        let original = XCTAttachment(image: UIImage(cgImage: pixels))
        original.name = name + " exact original native pixels passed to OCR"
        original.lifetime = .keepAlways; add(original)
        let glyphs: CGImage
        if completeTextLeaf {
            glyphs = try NativeExactValuePixels.textLeaf(in: pixels)
        } else {
            glyphs = try expected.map { try NativeExactValuePixels.exactValue($0, in: pixels) } ?? pixels
        }
        let ratio = try NativeExactValuePixels.contrast(glyphs)
        let capture = XCTAttachment(image: UIImage(cgImage: glyphs))
        capture.name = name + " measured native glyphs"; capture.lifetime = .keepAlways; add(capture)
        let reading = XCTAttachment(string: "Actual native glyph contrast: \(ratio); floor:4.5; source: \(name)")
        reading.name = name + " native contrast reading"; reading.lifetime = .keepAlways; add(reading)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Actual regular value and caption glyphs must meet DESIGN.md.")
    }

    private func createBackingAccount() async -> XCUIApplication {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Contrast backing")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        if ready { save.tap() }
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        return app
    }

    private func capture(_ element: XCUIElement, name: String) {
        let metadata = XCTAttachment(
            string: "identifier: \(element.identifier); frame: \(element.frame); label: \(element.label); "
                + "value: \(String(describing: element.value)); appearance: \(XCUIDevice.shared.appearance.rawValue)")
        metadata.name = name + " exact native leaf geometry"
        metadata.lifetime = .keepAlways
        add(metadata)
        let crop = XCTAttachment(screenshot: element.screenshot())
        crop.name = name + " actual pixels"
        crop.lifetime = .keepAlways
        add(crop)
    }

    private func captureScreen(_ app: XCUIApplication, name: String) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = name + " hierarchy"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
    }
}

@MainActor
private extension NativePlanningContrastTests {
    func frameBudgetAudit(
        _ app: XCUIApplication, heading: XCUIElement, required: [XCUIElement], center: CGRect
    ) throws -> Bool {
        let originalHeading = heading.label
        var previous: (geometry: BudgetAuditGeometry, travel: CGFloat)?
        for movement in 0...10 {
            let sameHeading = heading.label == originalHeading
            XCTAssertTrue(sameHeading, "Position the selected original period, without replacing it.")
            guard sameHeading else { return false }
            let window = app.windows.firstMatch
            let detail = app.collectionViews["native.budget.detail"]
            let bars = app.navigationBars.matching(identifier: "Contrast limit")
            XCTAssertEqual(bars.count, 1)
            guard bars.count == 1 else { return false }
            let frame = detail.frame.intersection(window.frame)
            var top = max(frame.minY, bars.firstMatch.frame.maxY)
            var bottom = frame.maxY
            for bar in app.tabBars.allElementsBoundByIndex where frame.intersects(bar.frame) {
                let visible = frame.intersection(bar.frame)
                if visible.midY < frame.midY {
                    top = max(top, visible.maxY)
                } else {
                    bottom = min(bottom, visible.minY)
                }
            }
            let content = CGRect(x: frame.minX, y: top, width: frame.width, height: bottom - top)
            let text = try detail.snapshot().allDescendants.filter { $0.elementType == .staticText }
                .map(\.frame).filter { !$0.isEmpty }
            let geometry = BudgetAuditGeometry(
                window: frame, content: content, center: center, heading: heading.frame,
                required: required.map(\.frame), text: text)
            let observation = XCTAttachment(string: "movement: \(movement)/10; \(geometry)")
            observation.name = "Complete Budget audit frame \(movement)"; observation.lifetime = .keepAlways
            add(observation)
            if geometry.isComplete(after: 0) { return true }
            guard movement < 10, content.height > 88 else { break }
            let displacement: CGFloat?
            if !center.contains(heading.frame) {
                displacement = heading.frame.midY < center.midY ? 100 : -100
            } else {
                displacement = geometry.displacement
            }
            guard let displacement else { break }
            let travel = geometry.touchTravel(displacement, after: previous)
            let distance = min(abs(travel), content.height * 0.8, content.height - 88)
            guard distance > 0 else { break }
            previous = (geometry, displacement > 0 ? distance : -distance)
            let startY = displacement > 0 ? content.minY + 44 : content.maxY - 44
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: content.midX - window.frame.minX, dy: startY - window.frame.minY))
            let gesture = XCTAttachment(
                string: "requested vertical displacement: \(displacement); distance: \(distance)")
            gesture.name = "Budget audit native movement \(movement + 1)"; gesture.lifetime = .keepAlways
            add(gesture)
            start.press(
                forDuration: 0.05,
                thenDragTo: start.withOffset(CGVector(dx: 0, dy: displacement > 0 ? distance : -distance)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        captureScreen(app, name: "Incomplete Budget contrast frame")
        let note = XCTAttachment(
            string: "No frame kept every window-intersecting detail text complete within 10 native movements; the "
                + "page audits the centered heading with the text under the bars ignored instead.")
        note.name = "Incomplete Budget contrast frame note"; note.lifetime = .keepAlways; add(note)
        return false
    }
}

private struct BudgetAuditGeometry {
    let window: CGRect
    let content: CGRect
    let center: CGRect
    let heading: CGRect
    let required: [CGRect]
    let text: [CGRect]

    func touchTravel(_ intent: CGFloat, after previous: (geometry: Self, travel: CGFloat)?) -> CGFloat {
        guard let previous, heading == previous.geometry.heading, required == previous.geometry.required,
            window == previous.geometry.window, content == previous.geometry.content,
            (intent > 0) == (previous.travel > 0)
        else { return intent }
        return intent + previous.travel
    }

    func isComplete(after displacement: CGFloat) -> Bool {
        guard !window.isEmpty, !content.isEmpty, !text.isEmpty,
            center.contains(heading.offsetBy(dx: 0, dy: displacement)),
            required.allSatisfy({ content.contains($0.offsetBy(dx: 0, dy: displacement)) })
        else { return false }
        return text.allSatisfy { original in
            guard !original.isNull, !original.isInfinite else { return false }
            let frame = original.offsetBy(dx: 0, dy: displacement)
            guard frame.intersects(window) else { return true }
            return window.contains(frame)
                && (content.contains(frame) || frame.maxY <= content.minY || frame.minY >= content.maxY)
        }
    }

    var displacement: CGFloat? {
        let bound = min(content.height * 0.8, content.height - 88)
        guard bound > 0 else { return nil }
        let edges = [window.minY, content.minY, content.maxY, window.maxY, center.minY, center.maxY]
        let crossings = (text + required + [heading]).flatMap { frame in
            edges.flatMap { [$0 - frame.minY, $0 - frame.maxY] }
        }
        let limits = Set((crossings + [-bound, 0, bound]).filter { $0.isFinite && abs($0) <= bound }).sorted()
        // Between consecutive edge crossings the same complete-frame predicate holds.
        // Choose an interior point, then verify the actual native result on the next iteration.
        let candidates = zip(limits, limits.dropFirst()).map { (offset: ($0 + $1) / 2, width: $1 - $0) }
            .filter { $0.offset != 0 && isComplete(after: $0.offset) }
        // Move toward later content when possible; prefer room over a narrow edge interval.
        let negative = candidates.filter { $0.offset < 0 }
        let preferred = negative.isEmpty ? candidates.filter { $0.offset > 0 } : negative
        return preferred.max { left, right in
            if left.width == right.width { return left.offset > right.offset }
            return left.width < right.width
        }?.offset
    }
}
