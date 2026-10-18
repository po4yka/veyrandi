import Foundation
import ImageIO
import UIKit
import XCTest

/// Measures installed native content. Budget coverage uses exact visible glyphs and the four semantic audits.
/// This does not stand in for VoiceOver, other appearances, or every Planning owner.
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
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let observation = try NativeObservationRequestSupport()
        let app = await createBackingAccount(arguments: observation.launchArguments)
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
        let acceptedDates = try acceptedBudgetDates(in: app)
        let save = app.buttons["native.budget.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        captureScreen(app, name: "Planning root before opening Budget")
        row.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        defer {
            let back = app.navigationBars.buttons.firstMatch
            XCTAssertTrue(back.exists && back.isHittable)
            back.tap()
            XCTAssertTrue(app.navigationBars["Planning"].waitForExistence(timeout: shellTimeout))
            captureScreen(app, name: "Planning root after popping Budget")
        }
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
        try await observation.nativeChrome(in: app, test: self)
        try assertAllBudgetText(in: app, acceptedDates: acceptedDates)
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

    private func createBackingAccount(
        arguments: [String] = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
    ) async -> XCUIApplication {
        let app = launchShell(arguments)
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

/// The system contrast auditor includes covered List nodes. This boundary requires the actual accepted text
/// in each unobscured native crop, and proves complete traversal rather than accepting a visible subset.
@MainActor
extension NativePlanningContrastTests {
    private func acceptedBudgetDates(in app: XCUIApplication) throws -> (anchor: Date, horizon: Date) {
        let form = app.collectionViews["native.budget.form"]
        let window = app.windows.firstMatch.frame
        let top = max(window.minY, app.navigationBars.firstMatch.frame.maxY) + 8
        let bottom = min(window.maxY, app.buttons["native.budget.save"].frame.minY) - 8
        let viewport = CGRect(x: window.minX, y: top, width: window.width, height: bottom - top)
        XCTAssertTrue(form.exists && viewport.height > 0)
        var dates: [Date] = []
        let purposes = [("native.budget.anchor", "Anchor date"), ("native.budget.horizon", "Horizon end")]
        for (identifier, purpose) in purposes {
            let picker = app.shellElement(identifier)
            for _ in 0..<8 {
                if picker.exists && viewport.contains(picker.frame) { break }
                let start = app.coordinate(withNormalizedOffset: .zero).withOffset(
                    CGVector(dx: viewport.midX, dy: viewport.midY + viewport.height / 6))
                start.press(
                    forDuration: 0.1,
                    thenDragTo: start.withOffset(CGVector(dx: 0, dy: -viewport.height / 3)),
                    withVelocity: .slow, thenHoldForDuration: 0.1)
            }
            _ = try XCTUnwrap(
                picker.exists && viewport.contains(picker.frame) ? picker : nil,
                "Capture the complete accepted DatePicker before Save without changing its value.")
            XCTAssertEqual(picker.label, purpose, "Expose the actual date control purpose to assistive technology.")
            capture(picker, name: "Accepted Budget form date before Save " + identifier)
            let readings =
                [picker.value as? String].compactMap { $0 }
                + picker.buttons.allElementsBoundByIndex.map(\.label)
                + picker.staticTexts.allElementsBoundByIndex.map(\.label)
            dates.append(try budgetPickerDate(readings))
        }
        let anchor = try XCTUnwrap(dates.first), horizon = try XCTUnwrap(dates.last)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        XCTAssertEqual(
            calendar.dateComponents([.day], from: anchor, to: horizon).day, 365,
            "Keep the original full 365-day creation horizon.")
        captureScreen(app, name: "Accepted Budget form dates before original Save")
        return (anchor, horizon)
    }

    private func budgetPickerDate(_ readings: [String]) throws -> Date {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX"); format.calendar = Calendar(identifier: .gregorian)
        format.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0)); format.isLenient = false
        var dates = Set<Date>()
        for pattern in ["MMM d, yyyy", "MMMM d, yyyy"] {
            format.dateFormat = pattern
            for reading in readings {
                if let date = format.date(from: reading), format.string(from: date) == reading { dates.insert(date) }
            }
        }
        let evidence = XCTAttachment(string: "Actual pre-Save DatePicker text: \(readings); parsed dates: \(dates)")
        evidence.name = "Independent Budget accepted creation date"; evidence.lifetime = .keepAlways; add(evidence)
        return try XCTUnwrap(dates.count == 1 ? dates.first : nil, "The actual form must expose one complete date.")
    }

    private func assertAllBudgetText(
        in app: XCUIApplication, acceptedDates: (anchor: Date, horizon: Date)
    ) throws {
        let list = app.collectionViews["native.budget.detail"]
        XCTAssertTrue(list.exists)
        let expected = try budgetTextInventory(in: list, acceptedDates: acceptedDates)
        try app.performAccessibilityAudit(for: [
            .elementDetection, .hitRegion, .sufficientElementDescription, .trait,
        ])
        var measured = Set<Int>()
        var previousBottom: [String]?
        var reachedBottom = false
        for step in 0..<64 {
            let viewport = try budgetViewport(in: app)
            let cells = list.cells.allElementsBoundByIndex.sorted { $0.frame.minY < $1.frame.minY }
            let signature = try measureBudgetCells(
                cells, expected: expected, viewport: viewport, measured: &measured)
            try measureBudgetChrome(in: app, step: step)
            let screen = XCTAttachment(screenshot: app.screenshot())
            screen.name = "Budget complete contrast traversal step \(step)"
            screen.lifetime = .keepAlways; add(screen)
            if measured.count == expected.count, signature == previousBottom, !signature.isEmpty {
                reachedBottom = true
                break
            }
            previousBottom = measured.count == expected.count ? signature : nil
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: viewport.midX, dy: viewport.midY + viewport.height / 6))
            start.press(
                forDuration: 0.1,
                thenDragTo: start.withOffset(CGVector(dx: 0, dy: -viewport.height / 3)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTAssertTrue(reachedBottom, "A bounded native traversal must reach the actual stable List end.")
        XCTAssertEqual(measured, Set(expected.indices), "Every original term, period and fact must be measured.")
        let report = XCTAttachment(
            string: "Measured row indices: \(measured.sorted()); expected rows: \(expected.count); "
                + "stable native bottom: \(reachedBottom)\n"
                + expected.enumerated().map { "\($0.offset): \($0.element)" }.joined(separator: "\n"))
        report.name = "Complete Budget native text contrast coverage"; report.lifetime = .keepAlways; add(report)
        try app.performAccessibilityAudit(for: [
            .elementDetection, .hitRegion, .sufficientElementDescription, .trait,
        ])
    }

    private func budgetTextInventory(
        in list: XCUIElement, acceptedDates: (anchor: Date, horizon: Date)
    ) throws -> [[String]] {
        func acceptedDate(_ label: String) throws -> String {
            let cell = list.cells.containing(.staticText, identifier: label).firstMatch
            XCTAssertTrue(cell.exists)
            let labels = try budgetLeaves(in: cell).map(\.label)
            XCTAssertEqual(labels.count, 2, "The accepted date row must contain its label and complete date.")
            XCTAssertEqual(labels.first, label)
            return try XCTUnwrap(labels.count == 2 ? labels.last : nil)
        }
        let detailAnchor = try acceptedDate("Anchor date"), detailHorizon = try acceptedDate("Horizon end")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX"); format.calendar = calendar
        format.timeZone = calendar.timeZone; format.dateFormat = "MMM d, yyyy"; format.isLenient = false
        let start = acceptedDates.anchor, end = acceptedDates.horizon
        let anchor = format.string(from: start), horizon = format.string(from: end)
        XCTAssertEqual(detailAnchor, anchor, "Persist the independently captured form anchor unchanged.")
        XCTAssertEqual(detailHorizon, horizon, "Persist the independently captured form horizon unchanged.")
        XCTAssertEqual(calendar.dateComponents([.day], from: start, to: end).day, 365)
        var rows = [
            ["Expense limit"], ["Currency", "EUR"], ["Limit", "€150.00"], ["Repeat every", "1 month"],
            ["Anchor date", anchor], ["Horizon end", horizon], ["No rollover"],
        ]
        var completedHorizon = false
        for index in 0..<24 {
            let boundary = try XCTUnwrap(calendar.date(byAdding: .month, value: index, to: start))
            if boundary > end { completedHorizon = true; break }
            let next = try XCTUnwrap(calendar.date(byAdding: .month, value: index + 1, to: start))
            let lastDay = try XCTUnwrap(calendar.date(byAdding: .day, value: -1, to: next))
            rows += [
                [format.string(from: boundary) + " – " + format.string(from: lastDay)],
                ["Spending", "€0.00"], ["Outgoing carry", "€0.00"], ["Remaining", "€150.00"],
            ]
        }
        XCTAssertTrue(completedHorizon && rows.count > 7, "The complete accepted horizon must fit the fixture bound.")
        return rows
    }

    private func measureBudgetCells(
        _ cells: [XCUIElement], expected: [[String]], viewport: CGRect, measured: inout Set<Int>
    ) throws -> [String] {
        var period: Int?
        var visibleRows = Set<Int>()
        var signature: [String] = []
        for cell in cells {
            let leaves = try budgetLeaves(in: cell)
            let labels = leaves.map(\.label)
            let first = try XCTUnwrap(labels.first, "Every native Budget cell must expose its complete text.")
            if first.contains(" – ") {
                let matches = expected.indices.filter { expected[$0] == labels }
                let next = try XCTUnwrap(matches.count == 1 ? matches.first : nil, "Unexpected period.")
                if let period { XCTAssertGreaterThan(next, period, "Period headers must stay unique and ordered.") }
                period = next
            }
            guard viewport.contains(cell.frame) else { continue }
            let row = try budgetRowIndex(labels, expected: expected, period: period)
            signature.append("\(labels) \(cell.frame)")
            XCTAssertTrue(visibleRows.insert(row).inserted, "A visible Budget row must not be duplicated.")
            XCTAssertEqual(labels, expected[row], "Each complete cell must retain both accepted label and value.")
            guard !measured.contains(row) else { continue }
            for (leaf, text) in zip(leaves, expected[row]) {
                try measureBudgetLeaf(leaf, expected: text, viewport: viewport, name: "Budget row \(row) \(text)")
            }
            measured.insert(row)
        }
        return signature
    }

    private func budgetRowIndex(_ labels: [String], expected: [[String]], period: Int?) throws -> Int {
        if let term = expected.prefix(7).firstIndex(of: labels) { return term }
        let first = try XCTUnwrap(labels.first, "A visible Budget cell must have text.")
        let context = try XCTUnwrap(period, "Every visible fact must have an actual preceding period header.")
        if first.contains(" – ") { return context }
        let offset = try XCTUnwrap(
            ["Spending", "Outgoing carry", "Remaining"].firstIndex(of: first),
            "Unexpected visible Budget content: \(labels)")
        return context + offset + 1
    }

    private func budgetLeaves(in cell: XCUIElement) throws -> [XCUIElement] {
        try cell.staticTexts.allElementsBoundByIndex.filter { try $0.snapshot().children.isEmpty }.sorted {
            if abs($0.frame.minY - $1.frame.minY) > 1 { return $0.frame.minY < $1.frame.minY }
            return $0.frame.minX < $1.frame.minX
        }
    }

    private func budgetViewport(in app: XCUIApplication) throws -> CGRect {
        let window = app.windows.firstMatch.frame
        let navigation = app.navigationBars.firstMatch, tabs = app.tabBars.firstMatch
        XCTAssertTrue(navigation.exists && tabs.exists)
        let top = max(window.minY, navigation.frame.maxY) + 8
        let bottom = min(window.maxY, tabs.frame.minY) - 8
        let viewport = CGRect(x: window.minX, y: top, width: window.width, height: bottom - top)
        return try XCTUnwrap(viewport.height > 0 ? viewport : nil, "The native content viewport must be nonempty.")
    }

    private func measureBudgetLeaf(_ leaf: XCUIElement, expected: String, viewport: CGRect, name: String) throws {
        XCTAssertTrue(leaf.exists && viewport.contains(leaf.frame), "Measure the entire leaf clear of native chrome.")
        XCTAssertFalse(expected.isEmpty, "Empty text cannot supply contrast evidence.")
        XCTAssertEqual(leaf.label, expected)
        if expected.contains(" – ") {
            let pixels = try XCTUnwrap(leaf.screenshot().image.cgImage)
            try NativeExactValuePixels.dateInterval(expected, in: pixels)
        } else {
            try assertRenderedShellText(
                leaf, iconFrame: nil, equals: expected, language: "en-US", appearance: .light, viewport: viewport)
            try measure(leaf, expected: expected, name: name)
        }
    }

    private func measureBudgetChrome(in app: XCUIApplication, step: Int) throws {
        let navigation = app.navigationBars.firstMatch, tabs = app.tabBars.firstMatch
        let title = navigation.staticTexts["Contrast limit"].firstMatch
        try measureBudgetTitle(title, in: app, viewport: navigation.frame, step: step)
        let edit = navigation.buttons["native.budget.edit"].firstMatch
        XCTAssertEqual(edit.label, "Edit")
        XCTAssertTrue(edit.exists && edit.isHittable && navigation.frame.contains(edit.frame))
        try measure(edit, expected: "Edit", name: "Budget native Edit step \(step)")
        let back = navigation.buttons["BackButton"].firstMatch
        XCTAssertEqual(back.label, "Planning")
        XCTAssertTrue(back.exists && back.isHittable && navigation.frame.contains(back.frame))
        // The native Back label is spoken. Its visible chevron is an icon, so measure actual ink, not invented text.
        let backPixels = try XCTUnwrap(back.screenshot().image.cgImage)
        let rawBack = XCTAttachment(image: UIImage(cgImage: backPixels))
        rawBack.name = "Budget native Back original button step \(step)"; rawBack.lifetime = .keepAlways; add(rawBack)
        let backGlyph = try NativeExactValuePixels.symbol(in: backPixels)
        let backRatio = try NativeExactValuePixels.contrast(backGlyph)
        let glyphBack = XCTAttachment(image: UIImage(cgImage: backGlyph))
        glyphBack.name = "Budget native Back actual chevron step \(step)"; glyphBack.lifetime = .keepAlways
        add(glyphBack)
        let backReading = XCTAttachment(string: "Actual native chevron contrast: \(backRatio); floor: 4.5")
        backReading.name = "Budget native Back contrast step \(step)"; backReading.lifetime = .keepAlways
        add(backReading)
        XCTAssertGreaterThanOrEqual(backRatio, 4.5, "Actual native Back chevron glyphs must meet DESIGN.md.")
        let buttons = tabs.buttons.allElementsBoundByIndex
        XCTAssertEqual(buttons.map(\.label), ["Overview", "Transactions", "Planning", "Capital", "Analytics"])
        for button in buttons {
            XCTAssertTrue(button.isHittable && tabs.frame.contains(button.frame))
            try measure(button, expected: button.label, name: "Budget native tab \(button.label) step \(step)")
        }
    }

    private func measureBudgetTitle(_ title: XCUIElement, in app: XCUIApplication, viewport: CGRect, step: Int) throws {
        let frame = title.frame, captureFrame = app.frame
        XCTAssertTrue(title.exists && viewport.contains(frame), "Measure the entire title inside native chrome.")
        XCTAssertEqual(title.label, "Contrast limit")
        let screenshot = app.screenshot()
        let image = screenshot.image
        let raster = try XCTUnwrap(image.cgImage)
        XCTAssertEqual(image.size.width, captureFrame.width, accuracy: 1, "The capture must cover the actual app.")
        XCTAssertEqual(image.size.height, captureFrame.height, accuracy: 1, "The capture must cover the actual app.")
        _ = try XCTUnwrap(
            image.scale.isFinite && image.scale > 0 && captureFrame.contains(frame) ? true : nil,
            "The complete title must lie inside a finite scaled app capture.")
        let region = try XCTUnwrap(
            ShellTextReading.visibleRegion(framePixels: captureFrame, viewportPixels: frame),
            "The exact title frame must define a finite positive capture region.")
        let orientation = try budgetCaptureOrientation(image.imageOrientation)
        let crop = try XCTUnwrap(
            ShellTextReading.recognitionCrop(
                region: region, rasterSize: CGSize(width: raster.width, height: raster.height), orientation: orientation
            ),
            "The exact native title must define a nonempty crop inside the actual full-app raster.")
        let pixels = try XCTUnwrap(raster.cropping(to: crop))
        let original = XCTAttachment(screenshot: screenshot)
        original.name = "Budget native title full app capture step \(step)"
        original.lifetime = .keepAlways; add(original)
        let geometry = XCTAttachment(
            string: "Actual app frame: \(captureFrame); title AX frame: \(frame); native navigation: \(viewport); "
                + "image point size: \(image.size); scale: \(image.scale); "
                + "orientation: \(image.imageOrientation.rawValue); raster: \(raster.width) × \(raster.height); "
                + "display-normalized title ROI: \(region); raw crop: \(crop)"
        )
        geometry.name = "Budget native title full capture geometry step \(step)"
        geometry.lifetime = .keepAlways; add(geometry)
        let actual = XCTAttachment(
            image: UIImage(cgImage: pixels, scale: image.scale, orientation: image.imageOrientation))
        actual.name = "Budget native title actual AX crop step \(step)"
        actual.lifetime = .keepAlways; add(actual)
        let glyphs = try NativeExactValuePixels.completeLightText(
            "Contrast limit", in: pixels, orientation: orientation)
        let ratio = try NativeExactValuePixels.contrast(glyphs)
        let measured = XCTAttachment(image: UIImage(cgImage: glyphs))
        measured.name = "Budget native title measured glyphs step \(step)"
        measured.lifetime = .keepAlways; add(measured)
        let reading = XCTAttachment(string: "Actual native title glyph contrast: \(ratio); floor: 4.5")
        reading.name = "Budget native title contrast step \(step)"; reading.lifetime = .keepAlways; add(reading)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Actual complete native title glyphs must meet DESIGN.md.")
    }

    private func budgetCaptureOrientation(_ orientation: UIImage.Orientation) throws -> CGImagePropertyOrientation {
        switch orientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default:
            return try XCTUnwrap(
                nil as CGImagePropertyOrientation?, "The actual app orientation needs an explicit mapping.")
        }
    }
}
