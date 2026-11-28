#if !targetEnvironment(simulator)
    import XCTest

    @MainActor
    final class NativeLifeTimeUnitDeviceTests: XCTestCase {
        private func settle(_ unit: XCUIElement, on value: String, card: XCUIElement) {
            let reached = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: unit)
            let phrase = value == "Time" ? "label CONTAINS %@" : "NOT (label CONTAINS %@)"
            let shown = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: phrase, "of your life"), object: card)
            XCTAssertEqual(XCTWaiter.wait(for: [reached, shown], timeout: shellTimeout), .completed)
        }

        func testTheUnitChangeKeepsItsFrames() {
            let app = launchShell(
                ShellLaunch.english + [
                    "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
                ])
            let unit = app.descendants(matching: .any)["shell.unitSwitch"]
            XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
            let card = app.buttons["summary.difference"]
            XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
            let options = XCTMeasureOptions()
            options.iterationCount = 5
            measure(metrics: [XCTHitchMetric(application: app)], options: options) {
                unit.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.5)).tap()
                settle(unit, on: "Time", card: card)
                unit.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()
                settle(unit, on: "Money", card: card)
            }
        }
    }
#endif
