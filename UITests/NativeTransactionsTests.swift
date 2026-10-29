import CoreGraphics
import Foundation
import UIKit
import Vision
import XCTest

@MainActor
final class NativeTransactionsTests: XCTestCase {
    func testSavedExpenseIsSearchableAndCorrectableWithoutLosingQuery() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Transactions source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let setupSave = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(setupSave, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        setupSave.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        app.buttons["Transactions source · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let note = app.textFields["native.entry.note"]
        note.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        note.typeText("Synthetic cafe")
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        app.shellElement("native.entry.save").tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        guard app.shellElement("native.transactions.results").exists else { return }
        app.shellElement("shell.toolbar.search").tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap(); search.typeText("Synthetic cafe")
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse((row.value as? String ?? "").contains("Not selected"))
        row.tap()
        XCTAssertTrue(app.buttons["native.transaction.edit"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.transaction.edit"].tap()
        let corrected = app.textFields["native.entry.amount"]
        XCTAssertTrue(corrected.waitForExistence(timeout: shellTimeout))
        corrected.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        corrected.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout))
        guard selectAll.exists else { return }
        selectAll.tap()
        corrected.typeText("20.00")
        XCTAssertEqual(corrected.value as? String, "20.00")
        app.shellElement("native.entry.save").tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.staticTexts["€20.00"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "Synthetic cafe")
        XCTAssertTrue(row.label.contains("€20.00"))
        app.shellRootControl(.overview).tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
        app.shellRootControl(.transactions).tap()
        if !search.exists { app.shellElement("shell.toolbar.search").tap() }
        XCTAssertTrue(app.shellElement("native.transactions.hiddenSearch").waitForExistence(timeout: shellTimeout))
    }

    func testLargestExactIncomeScrollsWithoutChangingRetainedBalanceOrPrivacy() async throws {
        restoreShellPortrait(); addTeardownBlock { restoreShellPortrait() }
        let app = await launchAcceptedShell(ShellLaunch.english)
        let acceptedArguments = app.launchArguments
        await createExtremeIncome(in: app)
        app.terminate(); app.launchArguments = acceptedArguments + ShellLaunch.largestText; app.launch()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        try verifyExtremeIncomeBalance(in: app)
        app.shellRootControl(.transactions).tap()
        let rows = app.buttons.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND label CONTAINS %@ AND label CONTAINS %@",
                "native.transaction.", "Income", Self.extremeIncomeText))
        XCTAssertEqual(rows.count, 1)
        let row = try XCTUnwrap(rows.count == 1 ? rows.firstMatch : nil)
        let identity = row.identifier
        let rowReady = await waitForNativeAction(row, in: app)
        XCTAssertTrue(rowReady); row.tap()
        XCTAssertTrue(app.shellElement("native.transaction.summary").waitForExistence(timeout: shellTimeout))
        let cell = try extremeIncomeSummaryCell(in: app)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Original retained extreme income summary full AX"
        hierarchy.lifetime = .keepAlways; add(hierarchy)
        let originalCellFrame = cell.frame
        let leading = try extremeIncomePixels(cell, checkpoint: "Leading currency and digits")
        XCTAssertEqual(cell.frame, originalCellFrame)
        let prefix = try XCTUnwrap(extremeIncomeFragment("€499,999", in: leading.lines))
        XCTAssertNil(extremeIncomeFragment("999.99", in: leading.lines), "The exact value must need scrolling.")
        _ = try NativeExactValuePixels.exactValue("€499,999", in: leading.image)
        let original = (cell: originalCellFrame, band: prefix)
        try scrollExtremeIncome("999.99", left: true, original: original, in: app)
        try scrollExtremeIncome("€499,999", left: false, original: original, in: app)
        app.navigationBars["Record"].buttons.firstMatch.tap()
        let select = app.buttons["native.transactions.select"]
        let selectReady = await waitForNativeAction(select, in: app)
        XCTAssertTrue(selectReady); select.tap()
        let retained = app.buttons[identity]
        XCTAssertEqual(retained.value as? String, "Not selected")
        retained.tap()
        XCTAssertEqual(retained.value as? String, "Selected")
        await setExtremeIncomePrivacy(true, in: app)
        XCTAssertEqual(retained.value as? String, "Selected")
        XCTAssertTrue(retained.label.contains("Amounts are hidden"))
        for privateText in [Self.extremeIncomeText, "Income", "499", ".99"] {
            XCTAssertFalse(
                retained.label.contains(privateText), "Hidden record semantics must not leak \(privateText).")
        }
        let hiddenAX = XCTAttachment(string: app.debugDescription)
        hiddenAX.name = "Original hidden extreme income full AX"
        hiddenAX.lifetime = .keepAlways; add(hiddenAX)
        let hidden = XCTAttachment(screenshot: app.screenshot())
        hidden.name = "Original hidden extreme income and retained record selection"
        hidden.lifetime = .keepAlways; add(hidden)
        await setExtremeIncomePrivacy(false, in: app)
        XCTAssertEqual(retained.value as? String, "Selected")
        XCTAssertTrue(retained.label.contains(Self.extremeIncomeText))
        select.tap()
        XCTAssertNotEqual(retained.value as? String, "Selected")
        app.shellRootControl(.overview).tap()
        try verifyExtremeIncomeBalance(in: app)
    }

    private static let extremeIncomeRaw = "499999999999999999999999999999999999.99"
    private static let extremeIncomeText = "€499,999,999,999,999,999,999,999,999,999,999,999.99"

    func testExtremeIncomeLineBandRejectsSeparateLines() {
        let original = CGRect(x: 0.1, y: 0.6, width: 0.5, height: 0.08)
        XCTAssertTrue(extremeIncomeSharesLine(CGRect(x: 0.4, y: 0.61, width: 0.3, height: 0.06), original: original))
        XCTAssertTrue(extremeIncomeSharesLine(CGRect(x: 0.4, y: 0.595, width: 0.3, height: 0.09), original: original))
        for separate in [
            CGRect(x: 0.4, y: 0.49, width: 0.3, height: 0.08),
            CGRect(x: 0.4, y: 0.52, width: 0.3, height: 0.08),
            CGRect(x: 0.4, y: 0.56, width: 0.3, height: 0.16),
            CGRect.null, .infinite, .zero,
        ] {
            XCTAssertFalse(extremeIncomeSharesLine(separate, original: original), "Rejected line: \(separate)")
        }
    }

    private func createExtremeIncome(in app: XCUIApplication) async {
        app.shellElement("shell.toolbar.add").tap()
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout)); manual.tap()
        let kind = app.shellElement("native.entry.kind")
        XCTAssertTrue(kind.waitForExistence(timeout: shellTimeout)); kind.tap()
        app.buttons["Income"].tap()
        let account = app.shellElement("native.entry.account")
        account.tap(); app.buttons["Shell fixture account · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap()
        XCTAssertTrue(waitForNativeKeyboard(in: app)); amount.typeText(Self.extremeIncomeRaw)
        XCTAssertEqual(amount.value as? String, Self.extremeIncomeRaw)
        let done = app.buttons["native.entry.inputDone"]
        let doneReady = await waitForNativeAction(done, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(doneReady); done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let save = app.buttons["native.entry.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
    }

    private func verifyExtremeIncomeBalance(in app: XCUIApplication) throws {
        let accounts = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        revealNativeOverview(accounts.firstMatch, in: app)
        XCTAssertEqual(accounts.count, 1)
        let account = try XCTUnwrap(accounts.count == 1 ? accounts.firstMatch : nil)
        let label = account.label
        if !label.contains(Self.extremeIncomeText) {
            let facts =
                "identifier: \(account.identifier); frame: \(account.frame); label: \(label.debugDescription); "
                + "value: \(String(reflecting: account.value)); expected: \(Self.extremeIncomeText.debugDescription)"
            print("Original extreme income balance failure · " + facts)
            let hierarchy = XCTAttachment(string: facts + "\n" + app.debugDescription)
            hierarchy.name = "Original extreme income balance failure full AX"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            let pixels = XCTAttachment(screenshot: app.screenshot())
            pixels.name = "Original extreme income balance failure full screen"
            pixels.lifetime = .keepAlways; add(pixels)
        }
        XCTAssertTrue(label.contains(Self.extremeIncomeText), "Zero opening plus one income must remain exact.")
    }

    private func extremeIncomeSummaryCell(in app: XCUIApplication) throws -> XCUIElement {
        let windows = app.windows.containing(.collectionView, identifier: "native.transaction.detail")
            .containing(.navigationBar, identifier: "Record")
        XCTAssertEqual(windows.count, 1)
        let window = try XCTUnwrap(windows.count == 1 ? windows.firstMatch : nil)
        let details = window.collectionViews.matching(identifier: "native.transaction.detail")
        XCTAssertEqual(details.count, 1)
        let detail = try XCTUnwrap(details.count == 1 ? details.firstMatch : nil)
        let summaries = detail.descendants(matching: .any).matching(identifier: "native.transaction.summary")
        XCTAssertEqual(summaries.count, 1)
        let summary = try XCTUnwrap(summaries.count == 1 ? summaries.firstMatch : nil)
        let accessible = summary.label + " " + (summary.value as? String ?? "")
        XCTAssertTrue(accessible.contains(Self.extremeIncomeText), "The complete exact amount must remain accessible.")
        let cells = detail.cells.containing(.any, identifier: summary.identifier)
        XCTAssertEqual(cells.count, 1)
        let cell = try XCTUnwrap(cells.count == 1 ? cells.firstMatch : nil)
        XCTAssertTrue(window.frame.contains(cell.frame) && detail.frame.contains(cell.frame))
        XCTAssertGreaterThanOrEqual(cell.frame.minY, window.navigationBars["Record"].frame.maxY)
        return cell
    }

    private func extremeIncomePixels(
        _ cell: XCUIElement, checkpoint: String
    ) throws -> (image: CGImage, lines: [ShellTextReading.Line]) {
        let original = cell.screenshot()
        XCTAssertEqual(original.image.imageOrientation, .up)
        let pixels = XCTAttachment(screenshot: original)
        pixels.name = "Original extreme income · " + checkpoint
        pixels.lifetime = .keepAlways; add(pixels)
        let image = try XCTUnwrap(original.image.cgImage)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate; request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        let lines = try (request.results ?? []).map { observation in
            let candidate = try XCTUnwrap(observation.topCandidates(1).first)
            return ShellTextReading.Line(text: candidate.string, bounds: observation.boundingBox)
        }
        let facts = XCTAttachment(
            string: lines.map { "text: \($0.text); original line bounds: \($0.bounds)" }.joined(separator: "\n"))
        facts.name = "Original extreme income one-line glyph observations · " + checkpoint
        facts.lifetime = .keepAlways; add(facts)
        return (image, lines)
    }

    private func extremeIncomeFragment(_ fragment: String, in lines: [ShellTextReading.Line]) -> CGRect? {
        let matches = lines.filter { !$0.text.contains(where: \.isNewline) && $0.text.contains(fragment) }
        guard matches.count == 1, let box = matches.first?.bounds,
            !box.isEmpty, CGRect(x: 0, y: 0, width: 1, height: 1).contains(box)
        else { return nil }
        return box
    }

    private func scrollExtremeIncome(
        _ fragment: String, left: Bool, original: (cell: CGRect, band: CGRect), in app: XCUIApplication
    ) throws {
        for step in 0...8 {
            let cell = try extremeIncomeSummaryCell(in: app)
            XCTAssertEqual(cell.frame, original.cell, "A horizontal pan must not change the original record geometry.")
            guard cell.frame == original.cell else { return }
            let reading = try extremeIncomePixels(cell, checkpoint: "\(left ? "Left" : "Right") gesture \(step)")
            XCTAssertEqual(cell.frame, original.cell, "The original cell must also own the captured pixels.")
            guard cell.frame == original.cell else { return }
            if let observed = extremeIncomeFragment(fragment, in: reading.lines) {
                let facts = XCTAttachment(string: "original line: \(original.band); observed line: \(observed)")
                facts.name = "Original extreme income line-band binding · " + fragment
                facts.lifetime = .keepAlways; add(facts)
                XCTAssertTrue(
                    extremeIncomeSharesLine(observed, original: original.band),
                    "The exact endpoint glyphs must stay on the original amount line.")
                guard extremeIncomeSharesLine(observed, original: original.band) else { return }
                _ = try NativeExactValuePixels.exactValue(fragment, in: reading.image)
                return
            }
            guard step < 8 else { break }
            let startX: CGFloat = left ? 0.85 : 0.15
            let endX: CGFloat = left ? 0.15 : 0.85
            let start = cell.coordinate(withNormalizedOffset: CGVector(dx: startX, dy: 1 - original.band.midY))
            let end = cell.coordinate(withNormalizedOffset: CGVector(dx: endX, dy: 1 - original.band.midY))
            start.press(forDuration: 0.1, thenDragTo: end)
        }
        XCTFail("The unchanged exact amount must expose \(fragment) within eight native horizontal gestures.")
    }

    private func extremeIncomeSharesLine(_ observed: CGRect, original: CGRect) -> Bool {
        let unit = CGRect(x: 0, y: 0, width: 1, height: 1)
        guard [observed, original].allSatisfy({ !$0.isEmpty && unit.contains($0) }) else { return false }
        // Glyph boxes can differ on one line; a displaced or two-line box must fail.
        return original.minY < observed.midY && observed.midY < original.maxY
            && observed.minY < original.midY && original.midY < observed.maxY
            && observed.height < original.height * 2 && original.height < observed.height * 2
    }

    private func setExtremeIncomePrivacy(_ hidden: Bool, in app: XCUIApplication) async {
        let avatar = app.buttons["shell.toolbar.avatar"]
        let ready = await waitForNativeAction(avatar, in: app)
        XCTAssertTrue(ready)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: hidden ? "1" : "0")
        app.buttons["shell.sheet.close"].tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
    }

}
