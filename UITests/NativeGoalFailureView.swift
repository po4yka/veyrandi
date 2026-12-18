import XCTest

@MainActor
extension XCTestCase {
    func assertGoalFailureInView(in app: XCUIApplication) {
        let failure = app.shellElement("native.goal.failure")
        XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout), "A failed goal save must show its reason.")
        let actions = app.descendants(matching: .any).matching(identifier: "native.goal.inputActions").firstMatch
        let bottom = actions.exists ? actions.frame.minY : app.windows.firstMatch.frame.maxY
        let deadline = Date().addingTimeInterval(shellTimeout)
        while Date() < deadline, !(failure.isHittable && failure.frame.minY < bottom) {
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        XCTAssertTrue(failure.isHittable, "The goal failure reason must be on screen with no scroll.")
        XCTAssertLessThan(
            failure.frame.minY, bottom, "The goal failure reason must start above the actions: \(failure.frame).")
        let render = XCTAttachment(screenshot: app.screenshot())
        render.name = "Goal failure reason in view"
        render.lifetime = .keepAlways
        add(render)
    }
}
