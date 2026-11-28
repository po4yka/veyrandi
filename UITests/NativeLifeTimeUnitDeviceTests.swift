#if !targetEnvironment(simulator)
    import XCTest

    @MainActor
    final class NativeLifeTimeUnitDeviceTests: XCTestCase {
        private func settle(_ unit: XCUIElement, on value: String) {
            let reached = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: unit)
            XCTAssertEqual(XCTWaiter.wait(for: [reached], timeout: shellTimeout), .completed)
            Thread.sleep(forTimeInterval: 1.2)
        }

        func testTheUnitChangeKeepsItsFrames() {
            let app = launchShell(
                ShellLaunch.english + [
                    "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
                ])
            let unit = app.descendants(matching: .any)["shell.unitSwitch"]
            XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
            let options = XCTMeasureOptions()
            options.iterationCount = 5
            measure(metrics: [XCTHitchMetric(application: app)], options: options) {
                unit.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.5)).tap()
                settle(unit, on: "Time")
                unit.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()
                settle(unit, on: "Money")
            }
        }
    }
#endif
