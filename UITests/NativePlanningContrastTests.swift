import Foundation
import UIKit
import XCTest

/// Measures installed native content. The system contrast audit and retained pixels are diagnostic evidence;
/// their result does not stand in for VoiceOver, other appearances, or every Planning owner.
@MainActor
final class NativePlanningContrastTests: XCTestCase {
    private var originalBudgetRowID: String?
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
        guard NativeGoalInputArrangement.prepareName(aligningName: false, in: app, test: self) else { return }
        name.tap()
        name.typeText("Contrast goal")
        guard await NativeGoalInputReflow.selectEuros(name: "Contrast goal", in: app, test: self) else { return }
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
        let target = try exactGoalSpokenValue("native.goal.target", spoken: "300.00 euros", in: app)
        let funded = try exactGoalSpokenValue("native.goal.funded", spoken: "0.00 euros", in: app)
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

    private func exactGoalSpokenValue(
        _ identifier: String, spoken amount: String, in app: XCUIApplication
    ) throws -> XCUIElement {
        let matches = app.descendants(matching: .any).matching(identifier: identifier)
        XCTAssertTrue(matches.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(matches.count, 1, "The exact goal amount must have one native accessibility owner.")
        let value = try XCTUnwrap(matches.count == 1 ? matches.firstMatch : nil)
        let pattern =
            #"(?<![\p{L}\p{N}\p{Sc}.,+−-])"# + NSRegularExpression.escapedPattern(for: amount)
            + #"(?![\p{L}\p{N}\p{Sc}.,+−-])"#
        XCTAssertNotNil(
            value.label.range(of: pattern, options: .regularExpression),
            "Expected exact positive spoken amount \(amount) on \(identifier); actual AX: \(value.label)")
        return value
    }

    func testLightBudgetRegularLimitAndMeaningfulCaptionContrast() async throws {
        let systemAppearance = try ShellSystemAppearance()
        addTeardownBlock { @MainActor in systemAppearance.restore() }
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = await createBudgetDetail()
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
        let window = app.windows.firstMatch.frame
        let center = window.insetBy(dx: 8, dy: 200)
        let periodHeaders = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", " – "))
            .allElementsBoundByIndex.filter { window.contains($0.frame) }
        let edgeHeader = try XCTUnwrap(
            periodHeaders.min { abs($0.frame.midY - center.midY) < abs($1.frame.midY - center.midY) })
        guard try frameBudgetAudit(app, heading: edgeHeader, amount: amount, caption: caption, center: center) else {
            return
        }
        XCTAssertTrue(center.contains(edgeHeader.frame), "Audit the complete original header clear of scroll edges.")
        capture(edgeHeader, name: "Budget original period header centered before unchanged full contrast audit")
        captureScreen(app, name: "Budget whole viewport before unchanged full contrast audit")
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Budget centered full contrast audit hierarchy"; hierarchy.lifetime = .keepAlways
        add(hierarchy)
        try measure(
            edgeHeader, expected: edgeHeader.label.components(separatedBy: " – ").first,
            name: "Budget original period start date")
        // Fresh EUR150, no accepted expenses and no rollover: expectations come from this real fixture.
        let adjudication = NativeBudgetContrastAdjudication(
            app: app, anchor: edgeHeader,
            expectedValues: ["spending": "€0.00", "carry": "€0.00", "remaining": "€150.00"], test: self)
        try app.performAccessibilityAudit(for: .contrast) { issue in
            let element = issue.element
            let details = XCTAttachment(
                string: "type: \(issue.auditType.rawValue); compact: \(issue.compactDescription); "
                    + "details: \(issue.detailedDescription)\n"
                    + (element?.debugDescription ?? "No associated accessibility element"))
            details.name = "Every original Budget contrast issue"; details.lifetime = .keepAlways; self.add(details)
            if let element, element.exists { self.capture(element, name: "Original Budget issue element") }
            self.captureScreen(app, name: "Whole Budget screen for original contrast issue")
            return adjudication.admit(issue)
        }
        try await adjudication.revalidate()
    }

    func testDarkBudgetRegularLimitAndMeaningfulCaptionVisualAudit() async throws {
        let systemAppearance = try ShellSystemAppearance()
        addTeardownBlock { @MainActor in systemAppearance.restore() }
        defer { systemAppearance.restore() }
        try systemAppearance.set(.dark)
        let app = await createBudgetDetail()
        let amount = app.staticTexts["€150.00"].firstMatch
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.label, "€150.00")
        let caption = app.staticTexts["Expense limit"].firstMatch
        XCTAssertTrue(caption.exists)
        XCTAssertEqual(caption.label, "Expense limit", "Review the exact complete native caption leaf.")
        XCTAssertTrue(app.windows.firstMatch.frame.contains(caption.frame), "The complete caption must be visible.")
        let dark = try await waitForShellCanvas(in: amount, appearance: .dark)
        XCTAssertTrue(dark, "Review the actual dark canvas, not the requested OS setting alone.")
        let visibleEdit = NativeBudgetVisibleEdit(
            app: app, rowID: originalBudgetRowID, darkCanvas: dark, test: self)
        capture(amount, name: "Dark Budget regular limit EUR150 original pixels")
        capture(caption, name: "Dark Budget complete expense-limit caption original pixels")
        let window = app.windows.firstMatch.frame
        let center = window.insetBy(dx: 8, dy: 200)
        let periodHeaders = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", " – "))
            .allElementsBoundByIndex.filter { window.contains($0.frame) }
        let edgeHeader = try XCTUnwrap(
            periodHeaders.min { abs($0.frame.midY - center.midY) < abs($1.frame.midY - center.midY) })
        guard try frameBudgetAudit(app, heading: edgeHeader, amount: amount, caption: caption, center: center) else {
            return
        }
        XCTAssertTrue(center.contains(edgeHeader.frame), "Audit the complete original header clear of scroll edges.")
        capture(edgeHeader, name: "Dark Budget original period header before full contrast audit")
        let original = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        original.name = "Dark Budget original full screen before full contrast audit"
        original.lifetime = .keepAlways; add(original)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Dark Budget complete hierarchy before full contrast audit"
        hierarchy.lifetime = .keepAlways; add(hierarchy)
        // The same strict financial-text boundary requires native VO, complete geometry and own glyph proof.
        let adjudication = NativeBudgetContrastAdjudication(
            app: app, anchor: edgeHeader,
            expectedValues: ["spending": "€0.00", "carry": "€0.00", "remaining": "€150.00"], test: self)
        try app.performAccessibilityAudit(for: .contrast) { issue in
            let element = issue.element
            let details = XCTAttachment(
                string: "type: \(issue.auditType.rawValue); compact: \(issue.compactDescription); "
                    + "details: \(issue.detailedDescription)\n"
                    + (element?.debugDescription ?? "No associated accessibility element"))
            details.name = "Every original Dark Budget contrast issue"
            details.lifetime = .keepAlways; self.add(details)
            if let element, element.exists { self.capture(element, name: "Original Dark Budget issue element") }
            let screen = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screen.name = "Dark Budget original full screen for original issue"
            screen.lifetime = .keepAlways; self.add(screen)
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "Dark Budget complete hierarchy for original issue"
            tree.lifetime = .keepAlways; self.add(tree)
            if adjudication.admit(issue) { return true }
            return visibleEdit.admit(issue)
        }
        try await adjudication.revalidate()
        // Complete every original financial finding before corner probes or any Edit mutation.
        try await visibleEdit.revalidate()
    }

    private func createBudgetDetail() async -> XCUIApplication {
        let app = await createBackingAccount()
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.budget.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        guard create.exists else { return app }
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
        guard ready else { return app }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row."))
        originalBudgetRowID = rows.count == 1 ? row.identifier : nil
        row.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        return app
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
        guard waitForNativeKeyboard(in: app) else { return app }
        opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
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
        _ app: XCUIApplication, heading: XCUIElement, amount: XCUIElement, caption: XCUIElement, center: CGRect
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
                required: [amount.frame, caption.frame], text: text)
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
        XCTFail("Keep the original measured facts clear and every window-intersecting detail text frame complete.")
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
