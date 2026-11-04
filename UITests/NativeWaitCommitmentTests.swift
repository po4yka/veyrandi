import XCTest

/// A wait commitment with its own days (F-265): the form, the list row, the delay text, and the purchase check.
@MainActor
final class NativeWaitCommitmentTests: XCTestCase {
    func testWaitRuleSetsTheDaysOfTheCheck() {
        let app = launchLifeExample()
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)

        let add = app.buttons["native.purchases.commitment.add"]
        lifeReveal(add, in: app)
        tapCapsule(add)
        lifeChoose(
            app.shellElement("native.purchases.commitment.kind"),
            option: NSPredicate(format: "label == %@", "Wait before buying"), in: app)
        lifeType("200", into: app.textFields["native.purchases.commitment.amount"], in: app)
        let days = app.steppers["native.purchases.commitment.days"]
        XCTAssertTrue(days.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(text("Wait 14 days", in: app).exists)
        retain("New wait commitment", in: app)
        app.buttons["native.purchases.commitment.save"].tap()

        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Wait 14 days at")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        retain("Commitment row", in: app)

        row.tap()
        XCTAssertTrue(days.waitForExistence(timeout: shellTimeout))
        days.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(text("Wait 13 days", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(text("This change is less strict", in: app).exists)
        retain("Shorter wait", in: app)
        days.buttons.element(boundBy: 1).tap()
        days.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(text("Wait 15 days", in: app).waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(text("This change is stricter", in: app).exists)
        retain("Longer wait", in: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(days.waitForNonExistence(timeout: shellTimeout))

        let check = app.buttons["native.purchases.check"]
        lifeReveal(check, in: app)
        tapCapsule(check)
        lifeType("Headphones", into: app.textFields["native.purchases.check.name"], in: app)
        lifeType("240", into: app.textFields["native.purchases.check.price"], in: app)
        let rule = text("Your rule: wait 14 days at or above", in: app)
        lifeReveal(rule, in: app, inSheet: true)
        XCTAssertTrue(rule.waitForExistence(timeout: shellTimeout))
        let wait = app.buttons["Wait 14 days"]
        lifeReveal(wait, in: app, inSheet: true)
        XCTAssertTrue(wait.waitForExistence(timeout: shellTimeout))
        retain("Check with the rule", in: app)
    }

    /// An action capsule fills the left part of its row, and the element has the frame of the row.
    private func tapCapsule(_ element: XCUIElement) {
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
    }

    private func text(_ value: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", value)).firstMatch
    }

    private func retain(_ name: String, in app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
