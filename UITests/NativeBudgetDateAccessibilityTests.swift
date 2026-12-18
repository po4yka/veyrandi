import CoreGraphics
import Foundation
import XCTest

@MainActor
final class NativeBudgetDateAccessibilityTests: XCTestCase {
    func testEnglishBudgetDatesExposeLocalizedPurposeAndCompleteSelectedDate() async throws {
        try await assertDates(
            launching: ShellLaunch.english, locale: Locale(identifier: "en_US_POSIX"),
            purposes: ["Start date", "Repeat until"])
    }

    func testRussianBudgetDatesExposeLocalizedPurposeAndCompleteSelectedDate() async throws {
        try await assertDates(
            launching: ShellLaunch.russian, locale: Locale(identifier: "ru_RU"),
            purposes: ["Начало периода", "Повторять до"])
    }

    func testBudgetFromOverviewStartsWithTheMonth() async throws {
        let store = ["-native-test-store", UUID().uuidString]
        let app = launchShell(ShellLaunch.english + store + NativeTestBook.entrySource.launchArguments)
        let more = app.buttons["shell.toolbar.more"]
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout)); more.tap()
        app.buttons["native.overview.customize"].tap()
        let add = app.buttons["native.overview.add.budget"]
        lifeReveal(add, in: app, inSheet: true)
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout)); add.tap()
        app.buttons["native.overview.customize.done"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
        let create = app.buttons["native.overview.new.budget"]
        XCTAssertTrue(revealLazyRow(create, in: app))
        let ready = await waitForNativeAction(create, in: app)
        _ = try XCTUnwrap(ready ? create : nil, "The Overview New budget action must be ready.")
        create.tap()
        try await assertDates(
            in: app, locale: Locale(identifier: "en_US_POSIX"), purposes: ["Start date", "Repeat until"])
    }

    private func assertDates(launching arguments: [String], locale: Locale, purposes: [String]) async throws {
        let app = launchShell(arguments + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let create = revealRootMoreItem("native.budget.new", in: app)
        let ready = await waitForNativeAction(create, in: app)
        _ = try XCTUnwrap(ready ? create : nil, "The actual native New budget action must be ready.")
        create.tap()
        try await assertDates(in: app, locale: locale, purposes: purposes)
    }

    private func assertDates(in app: XCUIApplication, locale: Locale, purposes: [String]) async throws {
        XCTAssertTrue(app.collectionViews["native.budget.form"].waitForExistence(timeout: shellTimeout))
        var dates: [Date] = []
        var originalValues: [String] = []
        let identifiers = ["native.budget.anchor", "native.budget.horizon"]
        for (identifier, purpose) in zip(identifiers, purposes) {
            let picker = app.shellElement(identifier)
            try reveal(picker, in: app)
            retain(picker, in: app, name: locale.identifier + " " + identifier)
            XCTAssertEqual(picker.label, purpose, "Expose the exact localized date purpose from the catalog.")
            XCTAssertTrue(picker.isHittable, "The native date control must be reachable.")
            let value = try XCTUnwrap(picker.value as? String, "The actual date control must expose its selected date.")
            originalValues.append(value)
            dates.append(try completeDate(value, locale: locale))
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let anchor = try XCTUnwrap(dates.first), horizon = try XCTUnwrap(dates.last)
        XCTAssertEqual(calendar.component(.day, from: anchor), 1, "A new budget starts on the first day of the month.")
        let end = try XCTUnwrap(
            calendar.date(byAdding: DateComponents(month: 12, day: -1), to: anchor),
            "The last day of the twelfth month must exist.")
        XCTAssertEqual(horizon, end, "A new budget runs twelve whole months.")
        for (identifier, original) in zip(identifiers, originalValues) {
            let picker = app.shellElement(identifier)
            try reveal(picker, in: app)
            XCTAssertEqual(picker.value as? String, original, "Native content scrolling must retain the original date.")
        }
        XCTAssertTrue(app.collectionViews["native.budget.form"].exists)
        XCTAssertFalse(
            app.shellElement("native.budget.saved").exists, "This fixture does not save a financial command.")
    }

    private func reveal(_ picker: XCUIElement, in app: XCUIApplication) throws {
        for _ in 0..<8 {
            let viewport = try viewport(in: app)
            if picker.exists && viewport.contains(picker.frame) { return }
            let moveDown = picker.exists && picker.frame.minY < viewport.minY
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: viewport.minX + 6, dy: viewport.midY))
            start.press(
                forDuration: 0.1,
                thenDragTo: start.withOffset(CGVector(dx: 0, dy: viewport.height / 3 * (moveDown ? 1 : -1))),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        let finalViewport = try viewport(in: app)
        _ = try XCTUnwrap(
            picker.exists && finalViewport.contains(picker.frame) ? picker : nil,
            "The complete actual DatePicker must fit clear of navigation and pinned Save after bounded scrolling. "
                + "picker: \(picker.exists ? String(describing: picker.frame) : "absent"); viewport: \(finalViewport)")
    }

    private func viewport(in app: XCUIApplication) throws -> CGRect {
        let window = app.windows.firstMatch.frame
        let save = app.buttons["native.budget.save"]
        XCTAssertTrue(app.navigationBars.firstMatch.exists && save.exists)
        let navigation = try XCTUnwrap(
            app.visibleNavigationBarBottom(),
            "A visible navigation bar must bound the budget form: \(app.navigationBarFacts)")
        let top = max(window.minY, navigation) + 8
        let bottom = min(window.maxY, save.frame.minY) - 8
        let frame = CGRect(x: window.minX, y: top, width: window.width, height: bottom - top)
        return try XCTUnwrap(frame.height > 0 ? frame : nil, "The actual native form viewport must be nonempty.")
    }

    private func completeDate(_ value: String, locale: Locale) throws -> Date {
        XCTAssertFalse(value.isEmpty, "An empty selected date cannot supply accessibility evidence.")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let format = DateFormatter()
        format.locale = locale; format.calendar = calendar; format.timeZone = calendar.timeZone
        format.dateStyle = .medium; format.timeStyle = .none; format.isLenient = false
        let date = try XCTUnwrap(format.date(from: value), "The complete localized AX date must parse canonically.")
        XCTAssertEqual(format.string(from: date), value, "Preserve the complete localized day, month and year.")
        let year = try XCTUnwrap(calendar.dateComponents([.year], from: date).year)
        XCTAssertTrue(value.contains(String(year)), "The selected date must include the complete year.")
        return date
    }

    private func retain(_ picker: XCUIElement, in app: XCUIApplication, name: String) {
        let details = XCTAttachment(
            string: "identifier: \(picker.identifier); type: \(picker.elementType.rawValue); frame: \(picker.frame); "
                + "label: \(picker.label); selected value: \(String(describing: picker.value))\n"
                + app.debugDescription)
        details.name = name + " actual selected-date AX"; details.lifetime = .keepAlways; add(details)
        let control = XCTAttachment(screenshot: picker.screenshot())
        control.name = name + " actual native DatePicker pixels"; control.lifetime = .keepAlways; add(control)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name + " actual native form"; screen.lifetime = .keepAlways; add(screen)
    }
}
