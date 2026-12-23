import CoreGraphics
import Foundation
import UIKit
import Vision
import XCTest

@MainActor
final class NativeTransactionsTests: XCTestCase {
    func testPeriodRowSelectsEarlierPeriodAndItsMenuChoosesMonths() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        selectShellRoot(.transactions, in: app)
        let identifier = "native.transactions.month"
        let period = app.buttons[identifier]
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout), "The selected period must exist.")
        XCTAssertEqual(period.value as? String, "September 2026", "The example opens on the current month.")

        recordShellMenuOrigin(in: app)
        period.tap()
        let current = menuEntry("Current month", in: app)
        XCTAssertNotNil(current, "The period menu must show \"Current month\".")
        guard let current else { return }
        XCTAssertFalse(current.isEnabled, "\"Current month\" must be disabled on the current month.")
        dismissShellMenu(current, root: .transactions, in: app)

        let line = app.shellElement("native.transactions.dayLine")
        XCTAssertTrue(line.waitForExistence(timeout: shellTimeout))
        line.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5)).tap()
        let day = app.shellElement("native.transactions.token.day")
        XCTAssertTrue(day.waitForExistence(timeout: shellTimeout))
        guard movePeriod(identifier, .earlier(fromIndex: 0), expecting: "August 2026", in: app) else { return }
        XCTAssertTrue(day.waitForNonExistence(timeout: shellTimeout))
        let next = app.buttons["\(identifier).2"]
        XCTAssertTrue(next.waitForExistence(timeout: shellTimeout), "The first earlier period must exist.")
        XCTAssertTrue(next.label.hasPrefix("July"), "The first earlier period must be July: \(next.label)")
        let records = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertTrue(records.firstMatch.waitForExistence(timeout: shellTimeout), "August must show its records.")

        period.tap()
        let enabled = menuEntry("Current month", in: app)
        XCTAssertEqual(enabled?.isEnabled, true, "\"Current month\" must be enabled after a step back.")
        guard let year = menuEntry("2026", in: app) else {
            XCTFail("The period menu must show the year submenu \"2026\".")
            return
        }
        year.tap()
        for name in ["May", "September"] {
            XCTAssertNotNil(menuEntry(name, in: app), "The submenu \"2026\" must list \(name).")
        }
        guard let july = menuEntry("July", in: app) else {
            XCTFail("The submenu \"2026\" must list July.")
            return
        }
        july.tap()
        XCTAssertTrue(waitForShell(period, property: "value", equals: "July 2026"), "July must be selected.")

        movePeriod(identifier, .month(year: "2026", name: "May"), expecting: "May 2026", in: app)
        let empty = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "No records in"))
        XCTAssertTrue(empty.firstMatch.waitForExistence(timeout: shellTimeout), "An empty month must say so.")
        movePeriod(identifier, .current(label: "Current month"), expecting: "September 2026", in: app)
    }

    func testSavedExpenseIsSearchableAndCorrectableWithoutLosingQuery() async {
        let book = NativeTestBook(currency: "EUR").account("Transactions source", opening: "500")
            .expense("12.50", note: "Synthetic cafe")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let inputDone = app.buttons["native.entry.inputDone"]
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        guard app.shellElement("native.transactions.results").exists else { return }
        app.shellElement("shell.toolbar.search").tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["native.transactions.allTime"].waitForExistence(timeout: shellTimeout))
        search.tap(); search.typeText("Synthetic cafe")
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
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["\u{2212}€20.00"].firstMatch.waitForExistence(timeout: shellTimeout))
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
    func testLargestExactIncomeIsWholeWithoutChangingRetainedBalanceOrPrivacy() async throws {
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
        let lines = try extremeIncomeLines(cell)
        XCTAssertEqual(cell.frame, originalCellFrame)
        let digits = Self.extremeIncomeText.filter(\.isNumber)
        XCTAssertTrue(
            lines.contains { $0.contains("€") && $0.filter(\.isNumber) == digits },
            "One line must show each digit and the currency: \(lines)")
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

    private func createExtremeIncome(in app: XCUIApplication) async {
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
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
        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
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

    private func extremeIncomeLines(_ cell: XCUIElement) throws -> [String] {
        let original = cell.screenshot()
        XCTAssertEqual(original.image.imageOrientation, .up)
        let pixels = XCTAttachment(screenshot: original)
        pixels.name = "Original extreme income"
        pixels.lifetime = .keepAlways; add(pixels)
        let image = try XCTUnwrap(original.image.cgImage)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate; request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
    }

    private func setExtremeIncomePrivacy(_ hidden: Bool, in app: XCUIApplication) async {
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
