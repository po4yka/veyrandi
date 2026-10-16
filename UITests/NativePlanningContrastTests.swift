import UIKit
import XCTest

/// Measures installed native content. The system contrast audit and retained pixels are diagnostic evidence;
/// their result does not stand in for VoiceOver, other appearances, or every Planning owner.
@MainActor
final class NativePlanningContrastTests: XCTestCase {
    func testLightGoalRegularValuesAndMeaningfulCaptionContrast() async throws {
        let original = XCUIDevice.shared.appearance
        defer { XCUIDevice.shared.appearance = original }
        XCUIDevice.shared.appearance = .light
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
        XCTAssertTrue(target.label.contains("€300.00"))
        let funded = app.shellElement("native.goal.funded")
        XCTAssertTrue(funded.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(funded.label.contains("€0.00"))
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
        let original = XCUIDevice.shared.appearance
        defer { XCUIDevice.shared.appearance = original }
        XCUIDevice.shared.appearance = .light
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
        app.shellElement("native.budget.currency").tap()
        app.buttons["EUR"].firstMatch.tap()
        let limit = app.textFields["native.budget.limit"]
        limit.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        limit.typeText("150")
        app.buttons["native.budget.inputDone"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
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
        let periodHeaders = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", " – "))
            .allElementsBoundByIndex.filter { app.windows.firstMatch.frame.intersects($0.frame) }
        let edgeHeader = try XCTUnwrap(periodHeaders.max { $0.frame.minY < $1.frame.minY })
        let center = app.windows.firstMatch.frame.insetBy(dx: 8, dy: 200)
        for _ in 0..<10 {
            if center.contains(edgeHeader.frame) { break }
            let moveDown = edgeHeader.frame.midY < center.midY
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: moveDown ? 100 : -100)))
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
        try app.performAccessibilityAudit(for: .contrast) { issue in
            let element = issue.element
            let details = XCTAttachment(
                string: "type: \(issue.auditType.rawValue); compact: \(issue.compactDescription); "
                    + "details: \(issue.detailedDescription)\n"
                    + (element?.debugDescription ?? "No associated accessibility element"))
            details.name = "Every unhandled Budget contrast issue"; details.lifetime = .keepAlways; self.add(details)
            if let element, element.exists { self.capture(element, name: "Unhandled Budget issue element") }
            self.captureScreen(app, name: "Whole Budget screen for unhandled contrast issue")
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
