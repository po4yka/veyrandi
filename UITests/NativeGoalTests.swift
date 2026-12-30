import Vision
import XCTest

@MainActor
final class NativeGoalTests: XCTestCase {
    func testSetAsideAmountStaysOnOneLineAtTheLargestTextSize() throws {
        let app = launchShell(
            ShellLaunch.english + ShellLaunch.largestText
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        shellTabButton(.planning, in: app).tap()
        let rows = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label BEGINSWITH %@", "native.goal.row.", "Emergency fund")
        let goal = app.buttons.matching(rows).firstMatch
        lifeReveal(goal, in: app)
        XCTAssertTrue(goal.waitForExistence(timeout: shellTimeout)); goal.tap()
        let entry = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.contribution."))
            .firstMatch
        lifeReveal(entry, in: app)
        XCTAssertTrue(entry.waitForExistence(timeout: shellTimeout))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Set aside entry at the largest text size"
        shot.lifetime = .keepAlways; add(shot)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        let image = try XCTUnwrap(entry.screenshot().image.cgImage)
        try VNImageRequestHandler(cgImage: image).perform([request])
        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        XCTAssertTrue(
            lines.contains { $0.replacingOccurrences(of: " ", with: "").contains("3,000.00") },
            "The amount must be whole on one line: \(lines)")
    }

    func testGoalShowsItsTargetInLifeTime() async throws {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Goal backing", opening: "500"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let args = app.launchArguments
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let newGoal = revealRootMoreItem("native.goal.new", in: app)
        XCTAssertTrue(newGoal.waitForExistence(timeout: shellTimeout))
        guard newGoal.exists else { return }
        newGoal.tap()
        let name = app.textFields["native.goal.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        guard NativeGoalInputArrangement.prepareName(aligningName: false, in: app, test: self) else { return }
        name.tap(); name.typeText("Trip")
        guard await NativeGoalInputReflow.selectEuros(name: "Trip", in: app, test: self) else { return }
        let amount = app.textFields["native.goal.amount"]
        amount.tap(); amount.typeText("300")
        let save = app.buttons["native.goal.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        XCTAssertTrue(app.shellElement("native.goal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.done"].tap()
        restartShell(app, args)
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let target = app.shellElement("native.goal.target")
        lifeReveal(target, in: app)
        let inTime = NSPredicate(format: "label CONTAINS %@", "15 hours")
        await fulfillment(of: [expectation(for: inTime, evaluatedWith: target)], timeout: shellTimeout)
        XCTAssertFalse(target.label.contains("€"), target.label)
    }

    func testGoalTargetCanBeCreatedCorrectedAndReopenedWithoutChangingCash() async throws {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Goal backing", opening: "500"), ShellLaunch.english)
        let args = app.launchArguments
        shellTabButton(.planning, in: app).tap()
        let newGoal = revealRootMoreItem("native.goal.new", in: app)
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
        restartShell(app, args)
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        try assertNativeGoalReadout(
            "native.goal.target", spoken: "Target amount, 300.00 euros", spokenValue: "300.00 euros",
            visible: "€300.00", in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.target").count, 1)
        try assertNativeGoalReadout(
            "native.goal.funded", spoken: "Money set aside, 0.00 euros", spokenValue: "0.00 euros", visible: "€0.00",
            in: app)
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
        restartShell(app, args)
        shellTabButton(.planning, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        try assertNativeGoalReadout(
            "native.goal.target", spoken: "Target amount, 400.00 euros", spokenValue: "400.00 euros",
            visible: "€400.00", in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.target").count, 1)
        try assertNativeGoalReadout(
            "native.goal.funded", spoken: "Money set aside, 0.00 euros", spokenValue: "0.00 euros", visible: "€0.00",
            in: app)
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
