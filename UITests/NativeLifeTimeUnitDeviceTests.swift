#if !targetEnvironment(simulator)
    import XCTest

    @MainActor
    final class NativeLifeTimeUnitDeviceTests: XCTestCase {
        private func change(_ unit: XCUIElement, card: XCUIElement) {
            let before = card.label
            unit.tap()
            let reached = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: unit)
            let shown = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", before), object: card)
            XCTAssertEqual(XCTWaiter.wait(for: [reached, shown], timeout: shellTimeout), .completed)
        }

        func testTheUnitChangeKeepsItsFrames() {
            let app = launchShell(
                ShellLaunch.english + [
                    "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
                ])
            let time = app.buttons["shell.unitSwitch.time"]
            let money = app.buttons["shell.unitSwitch.money"]
            XCTAssertTrue(time.waitForExistence(timeout: shellTimeout))
            let card = app.buttons["summary.difference"]
            XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
            let options = XCTMeasureOptions()
            options.iterationCount = 5
            measure(metrics: [XCTHitchMetric(application: app)], options: options) {
                change(time, card: card)
                change(money, card: card)
            }
        }
    }
#endif
