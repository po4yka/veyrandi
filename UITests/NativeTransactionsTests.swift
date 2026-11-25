import CoreGraphics
import Foundation
import UIKit
import Vision
import XCTest

@MainActor
final class NativeTransactionsTests: XCTestCase {
    /// One launch of the example book covers the period row: an earlier period, the menu, and the way back.
    func testPeriodRowSelectsEarlierPeriodAndItsMenuChoosesMonths() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        selectShellRoot(.transactions, in: app)
        let identifier = "native.transactions.month"
        let period = app.buttons[identifier]
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout), "The selected period must exist.")
        XCTAssertEqual(period.value as? String, "September 2026", "The example opens on the current month.")

        // The menu of the current month: its "Current month" command is disabled.
        period.tap()
        let current = menuEntry("Current month", in: app)
        XCTAssertNotNil(current, "The period menu must show \"Current month\".")
        guard let current else { return }
        XCTAssertFalse(current.isEnabled, "\"Current month\" must be disabled on the current month.")
        dismissShellMenu(current, root: .transactions, in: app)

        // An earlier period is selected at once, and its month has no records.
        guard movePeriod(identifier, .earlier(fromIndex: 0), expecting: "August 2026", in: app) else { return }
        // The number of a period counts from the newest one: September is 0, August is 1, and July is 2.
        let next = app.buttons["\(identifier).2"]
        XCTAssertTrue(next.waitForExistence(timeout: shellTimeout), "The first earlier period must exist.")
        XCTAssertTrue(next.label.hasPrefix("July"), "The first earlier period must be July: \(next.label)")
        let empty = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "No records in"))
        XCTAssertTrue(empty.firstMatch.waitForExistence(timeout: shellTimeout), "An empty month must say so.")

        // After a step back, "Current month" is enabled, and the year submenu lists the months.
        period.tap()
        let enabled = menuEntry("Current month", in: app)
        XCTAssertEqual(enabled?.isEnabled, true, "\"Current month\" must be enabled after a step back.")
        guard let year = menuEntry("2026", in: app) else {
            XCTFail("The period menu must show the year submenu \"2026\".")
            return
        }
        year.tap()
        // The earliest record of the example book is in May.
        for name in ["May", "September"] {
            XCTAssertNotNil(menuEntry(name, in: app), "The submenu \"2026\" must list \(name).")
        }
        // A month of the open submenu is selected. A month entry has no identifier for the measured dismissal.
        guard let july = menuEntry("July", in: app) else {
            XCTFail("The submenu \"2026\" must list July.")
            return
        }
        july.tap()
        XCTAssertTrue(waitForShell(period, property: "value", equals: "July 2026"), "July must be selected.")

        // A month chosen from the closed menu is selected, and "Current month" returns to the current month.
        movePeriod(identifier, .month(year: "2026", name: "May"), expecting: "May 2026", in: app)
        movePeriod(identifier, .current(label: "Current month"), expecting: "September 2026", in: app)
    }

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
        showCoreControl(note, in: app, completeFrame: true)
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
        // The record id keeps the query off the buttons of the record pane on an iPad.
        let row = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", #"native\.transaction\.[0-9A-Fa-f-]{36}"#)
        ).firstMatch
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
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let correctionSave = app.buttons["native.entry.save"]
        let correctionReady = await waitForNativeAction(correctionSave, in: app)
        XCTAssertTrue(correctionReady); guard correctionReady else { return }
        correctionSave.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.staticTexts["\u{2212}€20.00"].firstMatch.waitForExistence(timeout: shellTimeout))
        // An iPad shows the record beside the list, so only a phone goes back to the results.
        if UIDevice.current.userInterfaceIdiom != .pad { app.navigationBars.buttons.firstMatch.tap() }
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

    func testLargestRussianCompactCommandsAndExactHiddenRecord() async {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let app = launchShell(
            ShellLaunch.russian + ShellLaunch.largestText
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true))
        selectShellRoot(.transactions, in: app)
        verifyCompactCommands(in: app)

        app.shellElement("shell.toolbar.search").tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        field.typeText("30,80")
        field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let identifier = "native.transaction.76657972-616E-4469-8076-000000000084"
        let rows = app.buttons.matching(identifier: identifier)
        let row = rows.firstMatch
        guard positionNativeRootControl(row, root: .transactions, in: app, towardEndWhenAbsent: true) else { return }
        retainCompactRecord(row, name: "Original complete compact example record")
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(row.label, "Groceries, \u{2212}30,80\u{00A0}€, Everyday")
        for text in ["Groceries", "\u{2212}30,80\u{00A0}€", "Everyday"] {
            let leaves = row.staticTexts.matching(NSPredicate(format: "label == %@", text))
            XCTAssertEqual(leaves.count, 1, "Retain every complete original record component.")
            XCTAssertTrue(row.frame.contains(leaves.firstMatch.frame))
        }
        XCTAssertEqual(field.value as? String, "30,80")
        XCTAssertFalse(app.shellElement("native.transactions.month").exists, "Search hides the period row.")
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)

        let close = app.navigationBars.buttons.matching(NSPredicate(format: "label == %@", "Закрыть"))
        XCTAssertEqual(close.count, 1)
        XCTAssertTrue(close.firstMatch.isHittable)
        close.firstMatch.tap()
        XCTAssertTrue(close.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let hide = openShellMoreMenu(root: .transactions, in: app)
        XCTAssertEqual(hide.label, "Скрыть суммы")
        chooseShellMenuItem(hide, root: .transactions)
        guard positionNativeRootControl(row, root: .transactions, in: app, towardEndWhenAbsent: true) else { return }
        retainCompactRecord(row, name: "Same compact example record after Hide amounts")
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(row.staticTexts.matching(NSPredicate(format: "label == %@", "Суммы скрыты")).count, 1)
        XCTAssertEqual(row.staticTexts.matching(NSPredicate(format: "label == %@", "Операция")).count, 1)
        for privateText in ["30,80", "Groceries", "Everyday"] { XCTAssertFalse(row.label.contains(privateText)) }
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)
    }

    private func verifyCompactCommands(in app: XCUIApplication) {
        for (identifier, title) in [("native.transactions.filters", "Фильтры"), ("shell.more.trash", "Корзина")] {
            let item = revealRootMoreItem(identifier, in: app)
            XCTAssertTrue(item.exists, "The More menu must have \(identifier).")
            XCTAssertEqual(item.label, title)
            XCTAssertTrue(item.isEnabled)
            closeRootMoreMenu(root: .transactions, in: app)
        }
        chooseRootMoreItem("native.transactions.filters", in: app)
        let apply = app.buttons["native.transactions.applyFilters"]
        XCTAssertTrue(app.navigationBars["Фильтры"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(apply.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.navigationBars["Корзина"].exists, "Filters must not also activate Trash.")
        XCTAssertTrue(apply.isHittable)
        apply.tap()
        XCTAssertTrue(apply.waitForNonExistence(timeout: shellTimeout))
        chooseRootMoreItem("shell.more.trash", in: app)
        XCTAssertTrue(app.navigationBars["Корзина"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Корзина пуста"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(apply.exists, "Trash must not also open the Filters sheet.")
        let back = app.navigationBars.buttons.matching(identifier: "BackButton")
        XCTAssertEqual(back.count, 1)
        XCTAssertTrue(back.firstMatch.isHittable)
        back.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Корзина"].waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.transactions.results").exists)
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)
    }

    private func retainCompactRecord(_ row: XCUIElement, name: String) {
        let actual = XCTAttachment(string: "frame: \(row.frame)\n" + row.debugDescription)
        actual.name = name + " actual AX"; actual.lifetime = .keepAlways; add(actual)
        let pixels = XCTAttachment(screenshot: row.screenshot())
        pixels.name = name + " actual pixels"; pixels.lifetime = .keepAlways; add(pixels)
    }

    func testSavedNoteRetainsEveryExactCompactRecordLeafAndPrivacy() async {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        let synthetic = ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(ShellLaunch.english + synthetic)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        submitFallbackQuery("30.80", in: app)
        let identifier = "native.transaction.76657972-616E-4469-8076-000000000084"
        let rows = app.buttons.matching(identifier: identifier)
        let row = rows.firstMatch
        guard positionNativeRootControl(row, root: .transactions, in: app, towardEndWhenAbsent: true) else { return }
        XCTAssertEqual(rows.count, 1)
        row.tap()
        let edit = app.buttons["native.transaction.metadata"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        let editReady = await waitForNativeAction(edit, in: app)
        XCTAssertTrue(editReady); guard editReady else { return }
        edit.tap()
        let note = "Saved synthetic note"
        let input = app.textFields["native.recordMetadata.note"]
        XCTAssertTrue(input.waitForExistence(timeout: shellTimeout))
        input.tap(); input.typeText(note)
        XCTAssertEqual(input.value as? String, note)
        app.buttons["native.recordMetadata.inputDone"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let review = app.buttons["native.recordMetadata.review"]
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady); guard reviewReady else { return }
        review.tap()
        XCTAssertTrue(app.shellElement("native.recordMetadata.reviewed").waitForExistence(timeout: shellTimeout))
        let save = app.buttons["native.recordMetadata.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.recordMetadata.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.recordMetadata.done"].tap()
        XCTAssertTrue(app.shellElement("native.recordMetadata.saved").waitForNonExistence(timeout: shellTimeout))
        app.terminate()
        app.launchArguments = ShellLaunch.russian + ShellLaunch.largestText + synthetic
        app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true))
        submitFallbackQuery("30,80", in: app)
        guard
            retainEveryFallbackLeaf(
                [note, "\u{2212}30,80\u{00A0}€", "Groceries · Everyday"], row: row, in: app)
        else { return }
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(row.label, note + ", \u{2212}30,80\u{00A0}€, Groceries · Everyday")
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "30,80")
        XCTAssertFalse(app.shellElement("native.transactions.month").exists, "Search hides the period row.")
        let close = app.navigationBars.buttons.matching(NSPredicate(format: "label == %@", "Закрыть"))
        XCTAssertEqual(close.count, 1)
        XCTAssertTrue(close.firstMatch.isHittable)
        close.firstMatch.tap()
        XCTAssertTrue(close.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let hide = openShellMoreMenu(root: .transactions, in: app)
        XCTAssertEqual(hide.label, "Скрыть суммы")
        chooseShellMenuItem(hide, root: .transactions)
        guard
            retainEveryFallbackLeaf(
                ["Операция", "Суммы скрыты"], row: row, in: app)
        else { return }
        XCTAssertEqual(rows.count, 1)
        for privateText in [note, "30,80", "Groceries", "Everyday"] {
            XCTAssertFalse(row.label.contains(privateText))
            XCTAssertEqual(row.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", privateText)).count, 0)
        }
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)
    }

    private func submitFallbackQuery(_ query: String, in app: XCUIApplication) {
        selectShellRoot(.transactions, in: app)
        app.shellElement("shell.toolbar.search").tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        field.typeText(query); field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(field.value as? String, query)
    }

    private func retainEveryFallbackLeaf(
        _ texts: [String], row: XCUIElement, in app: XCUIApplication
    ) -> Bool {
        for text in texts {
            let matches = row.staticTexts.matching(NSPredicate(format: "label == %@", text))
            let leaf = matches.firstMatch
            guard positionNativeRootControl(leaf, root: .transactions, in: app, towardEndWhenAbsent: true) else {
                return false
            }
            XCTAssertEqual(matches.count, 1)
            XCTAssertEqual(leaf.label, text)
            retainCompactRecord(leaf, name: "Complete saved record leaf: " + text)
            let full = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            full.name = "Actual compact viewport for saved record leaf"; full.lifetime = .keepAlways; add(full)
        }
        return true
    }

}

@MainActor
extension NativeTransactionsTests {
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
        // At the largest text size the row is below the actions. The list creates a row only near the window.
        guard positionNativeRootControl(rows.firstMatch, root: .transactions, in: app, towardEndWhenAbsent: true)
        else { return }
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
        _ = try NativeExactValuePixels.exactValue(prefix.text, in: leading.image)
        let original = (cell: originalCellFrame, band: prefix.bounds)
        try scrollExtremeIncome("999.99", left: true, original: original, in: app)
        try scrollExtremeIncome("€499,999", left: false, original: original, in: app)
        app.navigationBars["Record"].buttons.firstMatch.tap()
        let select = revealRootMoreItem("native.transactions.select", in: app)
        let selectReady = await waitForNativeAction(select, in: app)
        XCTAssertTrue(selectReady); select.tap()
        let retained = app.buttons[identity]
        guard positionNativeRootControl(retained, root: .transactions, in: app, towardEndWhenAbsent: true)
        else { return }
        XCTAssertEqual(retained.value as? String, "Not selected")
        retained.tap()
        XCTAssertEqual(retained.value as? String, "Selected")
        await setExtremeIncomePrivacy(true, in: app)
        // A privacy change replaces the results, and the list returns to its start.
        guard positionNativeRootControl(retained, root: .transactions, in: app, towardEndWhenAbsent: true)
        else { return }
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
        guard positionNativeRootControl(retained, root: .transactions, in: app, towardEndWhenAbsent: true)
        else { return }
        XCTAssertEqual(retained.value as? String, "Selected")
        XCTAssertTrue(retained.label.contains(Self.extremeIncomeText))
        guard positionNativeRootControl(select, root: .transactions, in: app) else { return }
        select.tap()
        guard positionNativeRootControl(retained, root: .transactions, in: app, towardEndWhenAbsent: true)
        else { return }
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

    /// The window clips the amount, so the check reads the complete visible line that holds the fragment.
    private func extremeIncomeFragment(
        _ fragment: String, in lines: [ShellTextReading.Line]
    ) -> ShellTextReading.Line? {
        let matches = lines.filter { !$0.text.contains(where: \.isNewline) && $0.text.contains(fragment) }
        guard matches.count == 1, let line = matches.first, !line.bounds.isEmpty,
            CGRect(x: 0, y: 0, width: 1, height: 1).contains(line.bounds)
        else { return nil }
        return line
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
                let facts = XCTAttachment(
                    string: "original line: \(original.band); observed line: \(observed.bounds)")
                facts.name = "Original extreme income line-band binding · " + fragment
                facts.lifetime = .keepAlways; add(facts)
                XCTAssertTrue(
                    extremeIncomeSharesLine(observed.bounds, original: original.band),
                    "The exact endpoint glyphs must stay on the original amount line.")
                guard extremeIncomeSharesLine(observed.bounds, original: original.band) else { return }
                _ = try NativeExactValuePixels.exactValue(observed.text, in: reading.image)
                return
            }
            guard step < 8 else { break }
            // The amount line starts after the icon column. A drag that starts before it is a content swipe back.
            let lineStart = original.band.minX + 0.05
            let startX: CGFloat = left ? 0.85 : lineStart
            let endX: CGFloat = left ? 0.15 : 0.95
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
        // The avatar is out of the toolbar while the list is scrolled to the record; each caller positions again.
        let avatar = revealRootTop(in: app)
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
