import XCTest

@MainActor
final class NativeAnalyticsInsightMarkTests: XCTestCase {
    func testUnopenedInsightsCarryANewMarkUntilTheirPageOpens() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        selectShellRoot(.analytics, in: app)
        let work = app.shellElement("native.overview.insight.open")
        let yearly = app.shellElement("native.analytics.subscriptions")

        assertMark(on: work, true, "the unopened work insight", in: app)
        assertMark(on: yearly, true, "the unopened subscription insight", in: app)
        attach("Analytics with two new insights", app: app)
        let hide = openShellMoreMenu(root: .analytics, in: app)
        XCTAssertEqual(hide.label, "Hide amounts")
        hide.tap()
        assertMark(on: work, true, "the work insight in hidden mode", in: app)
        XCTAssertTrue(work.label.contains("Work equivalent"), "Hidden mode hides the name: \(work.label)")
        attach("Hidden Analytics with new insights", app: app)
        openShellMoreMenu(root: .analytics, in: app).tap()

        open(yearly, in: app)
        XCTAssertTrue(app.navigationBars["Subscription costs"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        assertMark(on: yearly, false, "the opened subscription insight", in: app)
        assertMark(on: work, true, "the work insight after another page opens", in: app)
        open(work, in: app)
        XCTAssertTrue(app.navigationBars.buttons.element(boundBy: 0).waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        assertMark(on: work, false, "the opened work insight", in: app)

        app.terminate()
        app.launch()
        selectShellRoot(.analytics, in: app)
        assertMark(on: work, false, "the work insight after a restart", in: app)
        assertMark(on: yearly, false, "the subscription insight after a restart", in: app)
        attach("Analytics after a restart", app: app)
    }

    private func assertMark(on element: XCUIElement, _ marked: Bool, _ phase: String, in app: XCUIApplication) {
        reveal(element, in: app)
        let predicate = NSPredicate(format: marked ? "label CONTAINS %@" : "NOT (label CONTAINS %@)", "New")
        let result = XCTWaiter.wait(
            for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, "\(phase) must \(marked ? "" : "not ")carry New: \(element.label)")
    }

    private func open(_ element: XCUIElement, in app: XCUIApplication) {
        reveal(element, in: app)
        element.tap()
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 {
            guard !(element.exists && element.isHittable) else { break }
            app.scrollStep(up: true)
            _ = element.waitForExistence(timeout: 1)
        }
        for _ in 0..<12 {
            guard !(element.exists && element.isHittable) else { break }
            app.scrollStep(up: false)
            _ = element.waitForExistence(timeout: 1)
        }
        XCTAssertTrue(element.exists && element.isHittable, element.identifier)
    }

    private func attach(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
