import ImageIO
import UIKit
import XCTest

/// Measures installed native content with the full system contrast audit, exact glyphs and semantic audits.
/// This does not stand in for VoiceOver, other appearances, or every Planning owner.
@MainActor
final class NativePlanningContrastTests: XCTestCase {
    private var originalBudgetRowID: String?
    func testLightGoalRegularValuesAndMeaningfulCaptionContrast() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = await createBackingAccount()
        shellTabButton(.planning, in: app).tap()
        let create = revealRootMoreItem("native.goal.new", in: app)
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
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        let targets = app.descendants(matching: .any).matching(identifier: "native.goal.target")
        let target = targets.firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(targets.count, 1, "The exact goal amount must have one native accessibility owner.")
        let fundedValues = app.descendants(matching: .any).matching(identifier: "native.goal.funded")
        let funded = fundedValues.firstMatch
        XCTAssertTrue(funded.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(fundedValues.count, 1, "The exact goal amount must have one native accessibility owner.")
        capture(target, name: "Goal target regular value EUR300 on light row")
        capture(funded, name: "Goal funded regular zero value on light row")
        XCTAssertEqual(target.label, "Target amount, 300.00 euros")
        XCTAssertEqual(funded.label, "Funded, 0.00 euros")
        let caption = app.staticTexts["Saving a goal does not assign cash."]
        XCTAssertTrue(caption.exists)
        let light = try await waitForShellCanvas(in: target, appearance: .light)
        XCTAssertTrue(light, "Audit the actual light canvas, not the requested OS setting alone.")
        try measure(target, expected: "€300.00", name: "Goal exact original target")
        try measure(funded, expected: "€0.00", name: "Goal exact original funded zero")
        capture(caption, name: "Goal meaningful footnote caption on light row")
        captureScreen(app, name: "Light goal exact values and meaningful caption")
        try app.performAccessibilityAudit(for: .contrast) { NativeExactValuePixels.admitsMeasuredText($0) }
    }

    func testLightBudgetRegularLimitAndMeaningfulCaptionContrast() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let observation = try NativeObservationRequestSupport()
        let app = await createBackingAccount(arguments: observation.launchArguments)
        shellTabButton(.planning, in: app).tap()
        let create = revealRootMoreItem("native.budget.new", in: app)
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
        let acceptedDates = try acceptedBudgetDates(in: app)
        let save = app.buttons["native.budget.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
        XCTAssertTrue(revealLazyRow(row, in: app), "The budget row is below the agenda and the lead block.")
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
        try auditOriginalBudgetDetail(in: app, amount: amount, caption: caption)
        try confirmBudgetTraversalOpening(in: app, acceptedDates: acceptedDates)
        try await assertAllBudgetText(in: app, acceptedDates: acceptedDates, observation: observation)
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
        let periodHeaders = revealBudgetPeriodHeaders(in: app)
        let edgeHeader = try XCTUnwrap(
            periodHeaders.min { abs($0.frame.midY - center.midY) < abs($1.frame.midY - center.midY) })
        let facts = [amount, caption].allSatisfy { $0.exists && window.contains($0.frame) } ? [amount, caption] : []
        guard
            try NativeBudgetConditionalFraming.frame(
                app, heading: edgeHeader, required: facts, center: center, test: self)
        else {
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
            return visibleEdit.admit(issue) || NativeExactValuePixels.admitsMeasuredText(issue)
        }
        try await adjudication.revalidate()
        // Complete every original financial finding before corner probes or any Edit mutation.
        try await visibleEdit.revalidate()
    }

    private func createBudgetDetail() async -> XCUIApplication {
        let app = await createBackingAccount()
        shellTabButton(.planning, in: app).tap()
        let create = revealRootMoreItem("native.budget.new", in: app)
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
        XCTAssertTrue(revealLazyRow(row, in: app), "The budget row is below the agenda and the lead block.")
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

/// The system contrast auditor includes covered List nodes. This boundary requires the actual accepted text
/// in each unobscured native crop, and proves complete traversal rather than accepting a visible subset.
@MainActor
extension NativePlanningContrastTests {
    private func acceptedBudgetDates(in app: XCUIApplication) throws -> (anchor: Date, horizon: Date) {
        let form = app.collectionViews["native.budget.form"]
        let window = app.windows.firstMatch.frame
        let navigation = try XCTUnwrap(
            app.visibleNavigationBarBottom(),
            "A visible navigation bar must bound the budget form: \(app.navigationBarFacts)")
        let top = max(window.minY, navigation) + 8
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
        in app: XCUIApplication, acceptedDates: (anchor: Date, horizon: Date),
        observation: NativeObservationRequestSupport
    ) async throws {
        let list = app.collectionViews["native.budget.detail"]
        XCTAssertTrue(list.exists)
        let expected = try budgetTextInventory(in: list, acceptedDates: acceptedDates)
        try app.performAccessibilityAudit(for: Self.budgetElementAudits) { self.admitPaceDataPoint($0, in: app) }
        var measured = Set<Int>()
        var previousBottom: [String]?
        var reachedBottom = false
        for step in 0..<64 {
            let viewport = try budgetViewport(in: app)
            let cells = list.cells.allElementsBoundByIndex.sorted { $0.frame.minY < $1.frame.minY }
            let signature = try measureBudgetCells(
                cells, expected: expected, viewport: viewport, measured: &measured)
            try await measureBudgetChrome(in: app, step: step, observation: observation)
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
        let remove = list.buttons["native.budget.remove"]
        XCTAssertEqual(remove.label, "Remove budget")
        XCTAssertTrue(try budgetViewport(in: app).contains(remove.frame), "Measure the whole row clear of chrome.")
        try measure(remove, expected: "Remove budget", name: "Budget Remove budget button")
        let report = XCTAttachment(
            string: "Measured row indices: \(measured.sorted()); expected rows: \(expected.count); "
                + "stable native bottom: \(reachedBottom)\n"
                + expected.enumerated().map { "\($0.offset): \($0.element)" }.joined(separator: "\n"))
        report.name = "Complete Budget native text contrast coverage"; report.lifetime = .keepAlways; add(report)
        try app.performAccessibilityAudit(for: Self.budgetElementAudits) { self.admitPaceDataPoint($0, in: app) }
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
        // The pace chart rows speak amounts in words, so they are outside this exact label-equals-glyph inventory;
        // the contrast audits and NativeChartTests cover them.
        let all = try cells.map { cell in
            let leaves = try budgetLeaves(in: cell)
            return BudgetCellContext(leaves: leaves, labels: leaves.map(\.label), frame: cell.frame)
        }
        let descendants =
            cells.isEmpty
            ? []
            : try XCUIApplication().collectionViews["native.budget.detail"].snapshot().allDescendants
        let paceFrames = descendants.filter { $0.identifier.hasPrefix("native.chart.budgetPace") }.map(\.frame)
        // The Remove budget row is a button with no text leaf; the traversal measures it at the List end.
        let removeFrames = descendants.filter { $0.identifier == "native.budget.remove" }.map(\.frame)
        let captured = all.filter { context in
            context.labels != ["Cumulative spending"]
                && !paceFrames.contains { !$0.isEmpty && context.frame.intersects($0) }
                && !removeFrames.contains { !$0.isEmpty && context.frame.intersects($0) }
        }
        let rows = try XCTUnwrap(
            ShellBudgetRowContext.resolve(captured.map(\.labels), expected: expected),
            "Every current Budget row needs exact ordered term/period context: \(captured.map(\.labels)); "
                + "all cells: \(all.map(\.labels)); pace frames: \(paceFrames)")
        var visibleRows = Set<Int>()
        var signature: [String] = []
        for (cell, row) in zip(captured, rows) {
            guard viewport.contains(cell.frame) else { continue }
            signature.append("\(cell.labels) \(cell.frame)")
            XCTAssertTrue(visibleRows.insert(row).inserted, "A visible Budget row must not be duplicated.")
            XCTAssertEqual(cell.labels, expected[row], "Each complete cell must retain both accepted label and value.")
            guard !measured.contains(row) else { continue }
            for (leaf, text) in zip(cell.leaves, expected[row]) {
                try measureBudgetLeaf(leaf, expected: text, viewport: viewport, name: "Budget row \(row) \(text)")
            }
            measured.insert(row)
        }
        return signature
    }

    private func budgetLeaves(in cell: XCUIElement) throws -> [XCUIElement] {
        try cell.staticTexts.allElementsBoundByIndex.filter { try $0.snapshot().children.isEmpty }.sorted {
            if abs($0.frame.minY - $1.frame.minY) > 1 { return $0.frame.minY < $1.frame.minY }
            return $0.frame.minX < $1.frame.minX
        }
    }

    private func budgetViewport(in app: XCUIApplication) throws -> CGRect {
        try NativeBudgetRootChromeTestSupport.observe(in: app).viewport()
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

    private func measureBudgetChrome(
        in app: XCUIApplication, step: Int, observation: NativeObservationRequestSupport
    ) async throws {
        let chrome = try NativeBudgetRootChromeTestSupport.observe(in: app)
        let navigation = chrome.navigation
        let title = navigation.staticTexts["Contrast limit"].firstMatch
        try measureBudgetTitle(title, in: app, viewport: navigation.frame, step: step)
        let edit = navigation.buttons["native.budget.edit"].firstMatch
        XCTAssertEqual(edit.label, "Edit")
        XCTAssertTrue(edit.exists && edit.isHittable && navigation.frame.contains(edit.frame))
        try measure(edit, expected: "Edit", name: "Budget native Edit step \(step)")
        let back = navigation.buttons["BackButton"].firstMatch
        XCTAssertEqual(back.label, "Planning")
        XCTAssertTrue(back.exists && back.isHittable && navigation.frame.contains(back.frame))
        // Fresh complete native coverage identifies membership; all colors come from this pose's whole Back.
        let reading = try await observation.nativeGlyph(in: app, test: self, step: step)
        XCTAssertGreaterThanOrEqual(reading.ratio, 4.5, "Actual native Back chevron glyphs must meet DESIGN.md.")
        let buttons = chrome.controls
        XCTAssertEqual(buttons.map(\.label), ["Overview", "Transactions", "Planning", "Capital", "Analytics"])
        for button in buttons {
            XCTAssertTrue(button.isHittable && chrome.owner.frame.contains(button.frame))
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

@MainActor
private extension NativePlanningContrastTests {
    func auditOriginalBudgetDetail(in app: XCUIApplication, amount: XCUIElement, caption: XCUIElement) throws {
        let window = app.windows.firstMatch.frame
        let center = window.insetBy(dx: 8, dy: 200)
        let periodHeaders = revealBudgetPeriodHeaders(in: app)
        let edgeHeader = try XCTUnwrap(
            periodHeaders.min { abs($0.frame.midY - center.midY) < abs($1.frame.midY - center.midY) })
        let originalHeading = edgeHeader.label
        let openingHeading = edgeHeader.frame
        let factsOpen = [amount, caption].allSatisfy { $0.exists && window.contains($0.frame) }
        var movements = 0
        guard
            try frameBudgetAudit(
                app, heading: edgeHeader, facts: [amount, caption], center: center,
                originalHeading: originalHeading, openingHeading: nil, movements: &movements)
        else { return }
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
            return NativeExactValuePixels.admitsMeasuredText(issue)
        }
        // When the pace chart keeps the facts apart from the first period, the opening pose holds no facts to
        // restore; return to the facts at the top instead.
        guard
            try !factsOpen
                || frameBudgetAudit(
                    app, heading: edgeHeader, facts: [amount, caption], center: center,
                    originalHeading: originalHeading, openingHeading: openingHeading, movements: &movements)
        else { return }
        if !factsOpen {
            try measure(
                edgeHeader, expected: originalHeading.components(separatedBy: " – ").first,
                name: "Budget original period start date after audit")
            try revealBudgetFacts([amount, caption], in: app)
        }
        capture(amount, name: "Budget original limit after returning from the full audit")
        capture(caption, name: "Budget original caption after returning from the full audit")
        try measure(amount, expected: "€150.00", name: "Budget exact original limit after audit")
        XCTAssertEqual(caption.label, "Expense limit", "Retain the complete original native caption.")
        XCTAssertTrue(app.windows.firstMatch.frame.contains(caption.frame), "The complete caption must be visible.")
        try measure(caption, completeTextLeaf: true, name: "Budget original expense-limit caption after audit")
        guard factsOpen else { return }
        try measure(
            edgeHeader, expected: originalHeading.components(separatedBy: " – ").first,
            name: "Budget original period start date after audit")
    }

    func confirmBudgetTraversalOpening(
        in app: XCUIApplication, acceptedDates: (anchor: Date, horizon: Date)
    ) throws {
        let list = app.collectionViews["native.budget.detail"]
        let expected = try budgetTextInventory(in: list, acceptedDates: acceptedDates)
        let firstInterval = try XCTUnwrap(expected.dropFirst(7).first?.first)
        let viewport = try budgetViewport(in: app)
        let paced = list.cells.containing(.staticText, identifier: "Cumulative spending").firstMatch.exists
        for label in ["Expense limit", "Limit"] + (paced ? [] : [firstInterval]) {
            let matches = list.cells.containing(.staticText, identifier: label)
            XCTAssertEqual(matches.count, 1, "Keep each original opening row unique after the full audit.")
            let row = matches.firstMatch
            _ = try XCTUnwrap(
                matches.count == 1 && row.exists && viewport.contains(row.frame) ? true : nil,
                "The complete original caption, Limit and first interval must precede monotonic traversal.")
        }
        captureScreen(app, name: "Budget original opening rows before complete text traversal")
    }
}

@MainActor
private extension NativePlanningContrastTests {
    func frameBudgetAudit(
        _ app: XCUIApplication, heading: XCUIElement, facts: [XCUIElement], center: CGRect,
        originalHeading: String, openingHeading: CGRect?, movements: inout Int
    ) throws -> Bool {
        var previous: (geometry: BudgetAuditGeometry, travel: CGFloat)?
        while movements <= 10 {
            let sameHeading = heading.label == originalHeading
            XCTAssertTrue(sameHeading, "Position the selected original period, without replacing it.")
            guard sameHeading else { return false }
            let geometry = try budgetAuditGeometry(
                in: app, heading: heading, facts: facts, center: center,
                restoringOpening: openingHeading != nil)
            let phase = openingHeading == nil ? "full audit" : "original opening"
            let observation = XCTAttachment(string: "movement: \(movements)/10; phase: \(phase); \(geometry)")
            observation.name = "Complete Budget audit frame \(movements) · \(phase)"
            observation.lifetime = .keepAlways; add(observation)
            let complete = openingHeading == nil ? geometry.isComplete(after: 0) : geometry.isOpeningComplete
            if complete {
                let settled = try budgetAuditGeometry(
                    in: app, heading: heading, facts: facts, center: center,
                    restoringOpening: openingHeading != nil)
                _ = try XCTUnwrap(
                    settled == geometry && heading.label == originalHeading ? true : nil,
                    "The first complete native pose must remain stable in an independent geometry observation.")
                return true
            }
            let content = geometry.content
            guard movements < 10, content.height > 88 else { break }
            let displacement: CGFloat?
            if let openingHeading {
                displacement = openingHeading.midY - geometry.heading.midY
            } else if !center.contains(geometry.heading) {
                displacement = geometry.heading.midY < center.midY ? 100 : -100
            } else {
                displacement = geometry.displacement
            }
            guard let displacement else { break }
            let travel = geometry.touchTravel(displacement, after: previous)
            let distance = min(abs(travel), content.height * 0.8, content.height - 88)
            guard distance.isFinite && distance > 0 else { break }
            previous = (geometry, displacement > 0 ? distance : -distance)
            let startY = displacement > 0 ? content.minY + 44 : content.maxY - 44
            let startPoint = CGPoint(x: content.midX, y: startY)
            let endPoint = CGPoint(x: startPoint.x, y: startPoint.y + (displacement > 0 ? distance : -distance))
            let startTarget = CGRect(x: startPoint.x - 22, y: startPoint.y - 22, width: 44, height: 44)
            let endTarget = CGRect(x: endPoint.x - 22, y: endPoint.y - 22, width: 44, height: 44)
            _ = try XCTUnwrap(
                [startTarget, endTarget].allSatisfy { content.contains($0) && geometry.window.contains($0) }
                    ? true : nil,
                "Both complete 44pt pan endpoints must lie inside the actual content and window.")
            let window = app.windows.firstMatch
            let windowFrame = window.frame
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: startPoint.x - windowFrame.minX, dy: startPoint.y - windowFrame.minY))
            let gesture = XCTAttachment(
                string: "phase: \(phase); requested displacement: \(displacement); distance: \(distance); "
                    + "start target: \(startTarget); end target: \(endTarget)")
            gesture.name = "Budget audit native movement \(movements + 1)"; gesture.lifetime = .keepAlways
            add(gesture)
            movements += 1
            start.press(
                forDuration: 0.05,
                thenDragTo: start.withOffset(CGVector(dx: 0, dy: displacement > 0 ? distance : -distance)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        captureScreen(app, name: "Incomplete Budget contrast frame")
        XCTFail("Reach the full audit and restore the original measured facts within ten shared native pans.")
        return false
    }

    func budgetAuditGeometry(
        in app: XCUIApplication, heading: XCUIElement, facts: [XCUIElement],
        center: CGRect, restoringOpening: Bool
    ) throws -> BudgetAuditGeometry {
        let window = app.windows.firstMatch.frame
        let detail = app.collectionViews["native.budget.detail"]
        let bars = app.navigationBars.matching(identifier: "Contrast limit")
        _ = try XCTUnwrap(bars.count == 1 ? true : nil, "Keep the unique original Budget navigation bar.")
        let frame = detail.frame.intersection(window)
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
        let text = try detail.snapshot().allDescendants.filter {
            $0.elementType == .staticText
                && !$0.allDescendants.contains { $0.elementType == .staticText }
        }.map(\.frame).filter { !$0.isEmpty }
        let required: [CGRect] = restoringOpening ? facts.map { $0.exists ? $0.frame : .null } : []
        return BudgetAuditGeometry(
            window: frame, content: content, center: center, heading: heading.frame, required: required, text: text)
    }
}

private struct BudgetCellContext {
    let leaves: [XCUIElement]
    let labels: [String]
    let frame: CGRect
}

private struct BudgetAuditGeometry: Equatable {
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
            center.contains(heading.offsetBy(dx: 0, dy: displacement))
        else { return false }
        return text.allSatisfy { original in
            guard !original.isNull, !original.isInfinite else { return false }
            let frame = original.offsetBy(dx: 0, dy: displacement)
            guard frame.intersects(window) else { return true }
            return window.contains(frame)
                && (content.contains(frame) || frame.maxY <= content.minY || frame.minY >= content.maxY)
        }
    }

    var isOpeningComplete: Bool {
        !window.isEmpty && !content.isEmpty && center.contains(heading)
            && required.count == 2 && required.allSatisfy { content.contains($0) }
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
