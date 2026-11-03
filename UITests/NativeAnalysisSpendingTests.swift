import Foundation
import XCTest

/// Ask AI explains spending of this month from exact values. The controlled model only selects drivers.
extension NativeEntryTests {
    func testSpendingThisMonthExplainsTheChangeFromExactValues() async {
        let arguments =
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-analysis", "ready"]
        let app = launchShell(arguments)
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        app.buttons["native.capture.example"].tap()
        app.buttons["native.capture.analyze"].tap()
        let save = app.buttons["native.capture.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        save.tap()
        XCTAssertTrue(app.shellElement("native.capture.saved").waitForExistence(timeout: shellTimeout))
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.context").waitForExistence(timeout: shellTimeout))
        let unit = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.unit."))
            .firstMatch
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        setShellSwitch(unit, to: "1")
        let question = app.buttons["native.analysis.question"]
        for _ in 0..<4 { if question.isHittable { break }; app.swipeUp() }
        question.tap()
        let spending = app.buttons["Spending this month"]
        XCTAssertTrue(spending.waitForExistence(timeout: shellTimeout))
        spending.tap()
        setShellSwitch(app.switches["native.analysis.consent"], to: "1")
        let review = app.buttons["native.analysis.review"]
        for _ in 0..<4 { if review.isHittable { break }; app.swipeUp() }
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready)
        review.tap()
        XCTAssertTrue(app.shellElement("native.analysis.prepared").waitForExistence(timeout: shellTimeout))
        let generate = app.buttons["native.analysis.generate"]
        for _ in 0..<4 { if generate.isHittable { break }; app.swipeUp() }
        generate.tap()
        XCTAssertTrue(app.shellElement("native.analysis.completed").waitForExistence(timeout: shellTimeout))
        let summary = app.shellElement("native.analysis.spending.summary")
        for _ in 0..<4 { if summary.exists { break }; app.swipeUp() }
        XCTAssertEqual(summary.label, "Spending is €16.50, up €16.50 from €0.00.")
        XCTAssertTrue(app.staticTexts["Up the most"].exists)
        capture(app, name: "Native Ask AI spending explanation EN")
        openFirstSpendingRecord(app)
    }

    /// A category opens its records, and a record opens its record page.
    private func openFirstSpendingRecord(_ app: XCUIApplication) {
        let categories = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.spending.category."))
        let first = categories.firstMatch
        for _ in 0..<4 { if first.isHittable { break }; app.swipeUp() }
        first.tap()
        let record = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.spending.record.")
        ).firstMatch
        XCTAssertTrue(record.waitForExistence(timeout: shellTimeout))
        for _ in 0..<4 { if record.isHittable { break }; app.swipeUp() }
        record.tap()
        XCTAssertTrue(app.shellElement("native.transaction.detail").waitForExistence(timeout: shellTimeout))
    }
}
