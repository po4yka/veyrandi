import XCTest

@MainActor
final class NativeGoalTests: XCTestCase {
    func testGoalTargetCanBeCreatedCorrectedAndReopenedWithoutChangingCash() async throws {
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
        let setupSave = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(setupSave, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return }; setupSave.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let newGoal = app.buttons["native.goal.new"]
        lifeReveal(newGoal, in: app)
        XCTAssertTrue(newGoal.waitForExistence(timeout: shellTimeout))
        guard newGoal.exists else { return }
        newGoal.tap()
        let name = app.textFields["native.goal.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        guard NativeGoalInputArrangement.prepareName(aligningName: false, in: app, test: self) else { return }
        name.tap(); name.typeText("Trip")
        guard await NativeGoalInputReflow.selectEuros(name: "Trip", in: app, test: self) else { return }
        let target = app.textFields["native.goal.amount"]
        target.tap(); target.typeText("300")
        let save = app.buttons["native.goal.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        XCTAssertTrue(app.shellElement("native.goal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        try assertNativeGoalReadout(
            "native.goal.target", spoken: "Target amount, 300.00 euros", spokenValue: "300.00 euros",
            visible: "€300.00", in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.target").count, 1)
        try assertNativeGoalReadout(
            "native.goal.funded", spoken: "Funded, 0.00 euros", spokenValue: "0.00 euros", visible: "€0.00", in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.funded").count, 1)
        app.buttons["native.goal.edit"].tap()
        let corrected = app.textFields["native.goal.amount"]
        XCTAssertTrue(corrected.waitForExistence(timeout: shellTimeout))
        corrected.tap()
        guard
            await NativeGoalInputReflow.wait(
                field: "native.goal.amount", raw: "300.00", control: "native.goal.amount", title: "Edit goal",
                in: app, test: self)
        else { return }
        corrected.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout))
        guard selectAll.exists else { return }
        selectAll.tap(); corrected.typeText("400")
        let correctionReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(correctionReady); guard correctionReady else { return }; save.tap()
        XCTAssertTrue(app.shellElement("native.goal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        try assertNativeGoalReadout(
            "native.goal.target", spoken: "Target amount, 400.00 euros", spokenValue: "400.00 euros",
            visible: "€400.00", in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.target").count, 1)
        try assertNativeGoalReadout(
            "native.goal.funded", spoken: "Funded, 0.00 euros", spokenValue: "0.00 euros", visible: "€0.00", in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.funded").count, 1)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Native retained goal target and Core progress EN"
        screenshot.lifetime = .keepAlways; add(screenshot)
        shellTabButton(.overview, in: app).tap()
        let retainedAccount = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retainedAccount, in: app)
        XCTAssertTrue(retainedAccount.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retainedAccount.label.contains("500.00"))
    }
}
