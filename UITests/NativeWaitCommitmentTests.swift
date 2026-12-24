import XCTest

@MainActor
final class NativeWaitCommitmentTests: XCTestCase {
    func testHiddenPayAndPurchaseDraft() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Dollar account", currency: "USD", opening: "500"),
            ShellLaunch.english + ["-native-test-pay-rate", "37", "EUR"])
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hidden = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout))
        setShellSwitch(hidden, to: "1")
        app.shellElement("shell.sheet.close").tap()
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let check = app.buttons["native.purchases.check"]
        let name = app.textFields["native.purchases.check.name"]
        let cancel = app.buttons["native.purchases.check.cancel"]
        lifeTap(check, in: app)
        XCTAssertTrue(cancel.waitForExistence(timeout: shellTimeout))
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: shellTimeout))
        lifeTap(check, in: app)
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.purchases.check.category").exists)
        name.tap(); name.typeText("Headphones")
        cancel.tap()
        let discard = app.buttons["Discard changes"]
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        discard.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: shellTimeout))
        openPatterns(in: app)
        let rate = app.textFields["native.purchases.payBasis"]
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.staticTexts["native.purchases.payBasis.currency"].label, "EUR")
        XCTAssertEqual(app.staticTexts["native.purchases.threshold.currency"].label, "USD")
        XCTAssertFalse((rate.value as? String ?? "").contains("37"))
        rate.tap()
        XCTAssertFalse((rate.value as? String ?? "").contains("37"))
        rate.typeText("41")
        XCTAssertTrue(waitForValue("41", of: rate))
        app.textFields["native.purchases.threshold"].tap()
        XCTAssertFalse((rate.value as? String ?? "").contains("41"))
        rate.tap()
        rate.typeText("42.00")
        XCTAssertTrue(waitForValue("42.00", of: rate))
        let save = app.buttons["native.purchases.payBasis.save"]
        save.tap()
        XCTAssertEqual(pollUntil { !save.isEnabled && !(rate.value as? String ?? "").contains("42") }, .completed)
        rate.tap()
        XCTAssertFalse((rate.value as? String ?? "").contains("42"))

        let threshold = app.textFields["native.purchases.threshold"]
        let saveLimit = app.buttons["native.purchases.threshold.save"]
        threshold.tap()
        threshold.typeText("53.25")
        XCTAssertTrue(waitForValue("53.25", of: threshold))
        saveLimit.tap()
        XCTAssertEqual(
            pollUntil { !saveLimit.isEnabled && !(threshold.value as? String ?? "").contains("53") }, .completed)
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        XCTAssertTrue(threshold.waitForNonExistence(timeout: shellTimeout))
        openPatterns(in: app)
        XCTAssertTrue(threshold.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.staticTexts["native.purchases.threshold.currency"].label, "USD")
        XCTAssertEqual(app.staticTexts["native.purchases.payBasis.currency"].label, "EUR")
        XCTAssertFalse((threshold.value as? String ?? "").contains("53"))
        threshold.tap()
        XCTAssertFalse((threshold.value as? String ?? "").contains("53"))
        threshold.typeText("53.25")
        XCTAssertTrue(waitForValue("53.25", of: threshold))
        XCTAssertFalse(saveLimit.isEnabled, "The saved threshold must survive reopening the page.")
        rate.tap()
        XCTAssertFalse((threshold.value as? String ?? "").contains("53"))
    }

    func testWaitRuleSetsTheDaysOfTheCheck() {
        let app = launchLifeExample()
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)

        let add = app.buttons["native.purchases.commitment.add.wait"]
        lifeReveal(add, in: app)
        add.tap()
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
        let cancel = app.buttons["native.purchases.commitment.cancel"]
        cancel.tap()
        let keep = app.buttons["Keep editing"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: shellTimeout))
        keep.tap()
        XCTAssertTrue(text("Wait 15 days", in: app).waitForExistence(timeout: shellTimeout))
        cancel.tap()
        let discard = app.buttons["Discard changes"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        discard.tap()
        XCTAssertTrue(days.waitForNonExistence(timeout: shellTimeout))

        let check = app.buttons["native.purchases.check"]
        lifeReveal(check, in: app)
        tapCapsule(check)
        lifeType("Headphones", into: app.textFields["native.purchases.check.name"], in: app)
        lifeType("240", into: app.textFields["native.purchases.check.price"], in: app)
        let rule = text("Your rule: wait 14 days at or above", in: app)
        revealInSheet(rule, in: app)
        XCTAssertTrue(rule.waitForExistence(timeout: shellTimeout))
        let wait = app.buttons["Wait 14 days"]
        revealInSheet(wait, in: app)
        XCTAssertTrue(wait.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(wait.isHittable && wait.isEnabled)
        retain("Check with the rule", in: app)
        wait.tap()
        XCTAssertTrue(wait.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(check.waitForExistence(timeout: shellTimeout))
        lifeReveal(row, in: app)
        let left = text("14 days left", in: app)
        XCTAssertTrue(left.waitForExistence(timeout: shellTimeout), "The rule must show the wait that ends first.")
        retain("Commitment row, one purchase waits", in: app)
    }

    func testCommitmentShowsItsThresholdInLifeTime() async throws {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Commitment backing", opening: "500"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let add = app.buttons["native.purchases.commitment.add.wait"]
        lifeReveal(add, in: app)
        add.tap()
        lifeType("200", into: app.textFields["native.purchases.commitment.amount"], in: app)
        app.buttons["native.purchases.commitment.save"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Wait 14 days at")).firstMatch
        lifeReveal(row, in: app)
        let inTime = NSPredicate(format: "label CONTAINS %@", "10 hours")
        await fulfillment(of: [expectation(for: inTime, evaluatedWith: row)], timeout: shellTimeout)
        XCTAssertFalse(row.label.contains("€"), row.label)
    }

    func testChallengeStatesWhatIsLeftInTheDisplayUnit() async throws {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Cafe card", opening: "500").category("Cafes")
                .expense("40", category: "Cafes"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let add = app.buttons["native.purchases.challenge.add"]
        lifeTap(add, in: app)
        lifeType("Cafe month", into: app.textFields["Name"], in: app)
        lifeType("100", into: app.textFields["Allowance"], in: app)
        let cafes = app.switches["Cafes"]
        lifeReveal(cafes, in: app, inSheet: true)
        setShellSwitch(cafes, to: "1")
        app.buttons["native.purchases.challenge.save"].tap()

        let inTime = text("On track · 3 hours left", in: app)
        lifeReveal(inTime, in: app)
        XCTAssertTrue(inTime.waitForExistence(timeout: shellTimeout), "40 of 100 euros at 20 an hour leaves 3 hours.")
        XCTAssertFalse(text("On track · €", in: app).exists)
        retain("Challenge, life time", in: app)

        selectShellRoot(.overview, in: app)
        let money = app.buttons["shell.unitSwitch.money"]
        XCTAssertTrue(money.waitForExistence(timeout: shellTimeout))
        money.tap()
        XCTAssertTrue(money.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let inMoney = text("On track · €60.00 left", in: app)
        lifeReveal(inMoney, in: app)
        XCTAssertTrue(inMoney.waitForExistence(timeout: shellTimeout))
        retain("Challenge, money", in: app)
    }

    func testCapStatesWhatIsLeftInTheDisplayUnit() {
        var app = launchCap(unit: "time")
        let inTime = text("3 hours left", in: app)
        lifeReveal(inTime, in: app)
        XCTAssertTrue(inTime.waitForExistence(timeout: shellTimeout), "40 of 100 euros at 20 an hour leaves 3 hours.")
        XCTAssertFalse(text("€60.00 left", in: app).exists)
        retain("Cap, life time", in: app)

        app = launchCap(unit: "money")
        let inMoney = text("€60.00 left", in: app)
        lifeReveal(inMoney, in: app)
        XCTAssertTrue(inMoney.waitForExistence(timeout: shellTimeout))
        retain("Cap, money", in: app)
    }

    func testRaisedCapStaysOverUntilTheDelayEndsAndCanBeCancelled() {
        let app = launchCap(unit: "money", limit: "30")
        let over = app.buttons["native.purchases.commitment.records"]
        lifeReveal(over, in: app)
        XCTAssertTrue(over.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(over.label.contains("Over by €10.00"), over.label)
        retain("Cap, over", in: app)

        let rule = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Cafes: at most")).firstMatch
        rule.tap()
        let amount = app.textFields["native.purchases.commitment.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        let save = app.buttons["native.purchases.commitment.save"]
        XCTAssertFalse(save.isEnabled, "An unchanged rule has nothing to save.")
        amount.tap()
        let delete = app.keys.matching(NSPredicate(format: "label ==[c] %@", "delete")).firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: shellTimeout))
        for _ in ".00" { delete.tap() }
        XCTAssertTrue(waitForValue("30", of: amount))
        XCTAssertFalse(save.isEnabled, "The same limit in another form is not a change.")
        XCTAssertFalse(text("This change is", in: app).exists)
        for _ in "30" { delete.tap() }
        amount.typeText("60")
        XCTAssertTrue(text("This change is less strict", in: app).waitForExistence(timeout: shellTimeout))
        retain("Cap, raise in the form", in: app)
        save.tap()

        let cancel = app.buttons["native.purchases.commitment.pending.cancel"]
        lifeReveal(cancel, in: app)
        XCTAssertTrue(cancel.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(text("48 hours", in: app).exists)
        XCTAssertTrue(over.exists, "The old limit stays in force until the delay ends.")
        XCTAssertTrue(rule.label.contains("30"), rule.label)
        retain("Cap, pending raise", in: app)
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(over.exists)
    }

    private func launchCap(unit: String, limit: String = "100") -> XCUIApplication {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Cafe card", opening: "500").category("Cafes")
                .expense("40", category: "Cafes"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let control = app.buttons["shell.unitSwitch.\(unit)"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        control.tap()
        XCTAssertTrue(control.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let add = app.buttons["native.purchases.commitment.add.cap"]
        lifeReveal(add, in: app)
        add.tap()
        lifeType(limit, into: app.textFields["native.purchases.commitment.amount"], in: app)
        lifeChoose(
            app.shellElement("native.purchases.commitment.category"),
            option: NSPredicate(format: "label == %@", "Cafes"), in: app)
        app.buttons["native.purchases.commitment.save"].tap()
        let rule = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Cafes: at most")).firstMatch
        lifeReveal(rule, in: app)
        XCTAssertTrue(rule.waitForExistence(timeout: shellTimeout))
        return app
    }

    private func openPatterns(in app: XCUIApplication) {
        let patterns = app.buttons["native.purchases.patterns"]
        lifeReveal(patterns, in: app)
        lifeTap(patterns, in: app)
    }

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
