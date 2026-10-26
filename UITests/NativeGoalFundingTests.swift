import Foundation
import XCTest

@MainActor
final class NativeGoalFundingTests: XCTestCase {
    func testExplicitGoalAssignmentIsRetainedAndDoesNotMoveCash() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Goal backing")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let setupReady = await waitForNativeAction(
            app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        app.buttons["native.goal.new"].tap()
        let name = app.textFields["native.goal.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Trip")
        app.shellElement("native.goal.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let target = app.textFields["native.goal.amount"]
        target.tap(); target.typeText("300")
        let goalReady = await waitForNativeAction(app.buttons["native.goal.save"], in: app)
        XCTAssertTrue(goalReady); guard goalReady else { return }
        app.buttons["native.goal.save"].tap()
        XCTAssertTrue(app.shellElement("native.goal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row.")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let assign = app.buttons["native.goal.assign"]
        XCTAssertTrue(assign.waitForExistence(timeout: shellTimeout))
        guard assign.exists else { return }
        assign.tap()
        let source = app.shellElement("native.goal.assignment.source")
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout)); source.tap()
        app.buttons["native.goal.assignment.source.pool"].tap()
        let amount = app.textFields["native.goal.assignment.amount"]
        amount.tap(); amount.typeText("100")
        let assignmentReady = await waitForNativeAction(app.buttons["native.goal.assignment.save"], in: app)
        XCTAssertTrue(assignmentReady); guard assignmentReady else { return }
        app.buttons["native.goal.assignment.save"].tap()
        XCTAssertTrue(app.shellElement("native.goal.assignment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.assignment.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.goal.funded", spoken: "100.00 euros", in: app)
        assertValue("native.goal.needed", spoken: "200.00 euros", in: app)
        assertValue("native.goal.unassigned", spoken: "400.00 euros", in: app)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Retained Core goal funding100 and need200 EN"
        screen.lifetime = .keepAlways; add(screen)
        shellTabButton(.overview, in: app).tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("500.00"))
    }

    private func assertValue(_ identifier: String, spoken amount: String, in app: XCUIApplication) {
        let matches = app.descendants(matching: .any).matching(identifier: identifier)
        XCTAssertTrue(matches.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(matches.count, 1, "The goal value must have one native accessibility owner.")
        guard matches.count == 1 else { return }
        let value = matches.firstMatch
        let actual = value.label + " " + (value.value as? String ?? "")
        // AX speaks the complete currency name. Match the full amount, never a suffix of a larger or signed value.
        let pattern =
            #"(?<![\p{L}\p{N}\p{Sc}.,+−-])"# + NSRegularExpression.escapedPattern(for: amount)
            + #"(?![\p{L}\p{N}\p{Sc}.,+−-])"#
        XCTAssertNotNil(
            actual.range(of: pattern, options: .regularExpression),
            "Expected exact spoken amount \(amount) on \(identifier); actual AX: \(actual)")
    }
}
