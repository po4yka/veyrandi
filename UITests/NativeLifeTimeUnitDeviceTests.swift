#if !targetEnvironment(simulator)
    import XCTest

    @MainActor
    final class NativeLifeTimeUnitDeviceTests: XCTestCase {
        private func change(_ unit: XCUIElement, to value: String, at offset: Double, card: XCUIElement) {
            let before = card.label
            unit.coordinate(withNormalizedOffset: CGVector(dx: offset, dy: 0.5)).tap()
            let reached = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: unit)
            let shown = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", before), object: card)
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
                change(unit, to: "Time", at: 0.75, card: card)
                change(unit, to: "Money", at: 0.25, card: card)
            }
        }
    }
#endif
