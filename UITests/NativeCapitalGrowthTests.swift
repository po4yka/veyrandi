import XCTest

/// The capital growth scenario starts from net worth, takes the person's assumptions, and changes no records.
@MainActor
final class NativeCapitalGrowthTests: XCTestCase {
    func testGrowthScenarioCompoundsTheAssumptionsAndStatesWhenCapitalRunsOut() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.capital, in: app)
        let open = app.buttons["native.growth.open"]
        lifeReveal(open, in: app); open.tap()
        let start = app.textFields["native.growth.start"]
        XCTAssertTrue(start.waitForExistence(timeout: shellTimeout), "The scenario opens.")
        XCTAssertFalse((start.value as? String ?? "").isEmpty, "The start is today's net worth.")

        replace(start, with: "1000", in: app)
        replace(app.textFields["native.growth.contribution"], with: "100", in: app)
        replace(app.textFields["native.growth.return"], with: "12", in: app)
        replace(app.textFields["native.growth.fees"], with: "1.2", in: app)
        replace(app.textFields["native.growth.tax"], with: "25", in: app)
        let years = app.steppers["native.growth.years"]
        lifeReveal(years, in: app)
        for _ in 0..<9 { years.buttons.element(boundBy: 0).tap() }
        let nominal = app.shellElement("native.growth.nominal")
        lifeReveal(nominal, in: app)
        lifeWaitLabel(nominal, contains: "2,337.89", "One year of 100 a month at 12 %, 1.2 % fees and 25 % tax.")
        lifeWaitLabel(app.shellElement("native.growth.contributed"), contains: "2,200.00", "Paid in.")
        lifeRetain("Growth scenario", in: app)

        let withdrawal = app.buttons["Monthly withdrawal"]
        lifeReveal(withdrawal, in: app); withdrawal.tap()
        replace(app.textFields["native.growth.contribution"], with: "5000", in: app)
        let depleted = app.shellElement("native.growth.depleted")
        lifeReveal(depleted, in: app)
        XCTAssertTrue(depleted.waitForExistence(timeout: shellTimeout), "The scenario states when capital runs out.")
        lifeRetain("Growth scenario runs out", in: app)
        app.buttons["native.growth.done"].tap()
    }

    private func lifeWaitValue(_ field: XCUIElement, equals text: String) {
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text), object: field)
        XCTAssertEqual(
            XCTWaiter.wait(for: [match], timeout: shellTimeout), .completed,
            "The field reads \(text), not \(field.value as? String ?? "nil").")
    }

    private func replace(_ field: XCUIElement, with text: String, in app: XCUIApplication) {
        lifeReveal(field, in: app, inSheet: true)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        let old = field.value as? String ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 4) + text)
        lifeWaitValue(field, equals: text)
    }
}
