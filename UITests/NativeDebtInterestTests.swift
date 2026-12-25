import XCTest

@MainActor
final class NativeDebtInterestTests: XCTestCase {
    private let dockedReach: CGFloat = 24

    func testInterestDebtTimelineCorrectionsAndRetainedPlanSurviveRelaunch() async {
        let book = NativeTestBook(currency: "EUR").account("Debt source", opening: "500")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let args = app.launchArguments
        guard await createDebt(in: app) else { return }

        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.debt.next", includes: "€250.00", in: app)
        XCTAssertTrue(app.shellElement("native.debt.next.note").waitForExistence(timeout: shellTimeout))
        assertValue("native.debt.remaining", includes: "1,000.00 euros", in: app)
        attach("Interest debt timeline leads the detail", app)

        guard await applyCorrections(in: app) else { return }

        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.capital, in: app).tap()
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        assertValue("native.debt.remaining", includes: "900.00 euros", in: app)
        assertValue("native.debt.fees", includes: "5.00 euros", in: app)
        assertValue("native.debt.annualRate", includes: "10", in: app)
        openPlan(in: app)
        XCTAssertFalse(app.shellElement("native.debt.story.stale").exists)
        attach("Payoff story after relaunch", app)
        returnToDebt(in: app)

        await repayThenReverse(in: app)
    }

    func testDebtRowStatesTheNextPaymentAndPaymentsLeft() async {
        let book = NativeTestBook(currency: "EUR").account("Debt source", opening: "500")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let args = app.launchArguments
        guard await createDebt(in: app) else { return }
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        lifeWaitLabel(row, contains: "Next €250.00 on", "The row names the next minimum payment.")
        XCTAssertTrue(row.label.contains("payments left"), row.label)
        attach("Debt row with the next payment", app)
        let toggle = app.buttons["shell.toolbar.amounts"]
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout)); toggle.tap()
        lifeWaitLabel(row, contains: "payments left", "Hidden mode keeps the date and the count.")
        XCTAssertFalse(row.label.contains("250"), "Hidden mode drops the amount: \(row.label)")
        attach("Hidden debt row with the next payment", app)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.capital, in: app).tap()
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout)); toggle.tap()
        lifeReveal(row, in: app)
        lifeWaitLabel(row, contains: "Next €250.00 on", "The row keeps its line after a relaunch.")
    }

    func testSaveStaysBelowTheFieldDuringTyping() {
        let book = NativeTestBook(currency: "EUR").account("Debt source", opening: "500")
        let app = launchPreparedShell(book, ShellLaunch.english)
        guard openInterestTerms(in: app) else { return }
        let rate = app.textFields["native.debt.rate"], save = app.buttons["native.debt.save"]
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout))
        moveToLowestVisiblePlace(rate, above: save, in: app)
        rate.tap(); rate.typeText("1")
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        XCTAssertLessThanOrEqual(rate.frame.maxY, save.frame.minY)
        XCTAssertEqual(rate.value as? String, "1")
        attach("Save stays below the rate", app)
    }

    private func moveToLowestVisiblePlace(
        _ field: XCUIElement, above action: XCUIElement, in app: XCUIApplication
    ) {
        let window = app.windows.firstMatch, keyboard = app.keyboards.firstMatch
        for _ in 0..<6 {
            let floor = keyboard.exists ? keyboard.frame.minY : window.frame.maxY - 40
            let edge = action.exists ? action.frame.minY : floor
            let before = field.frame.maxY
            guard !(dockedReach...56).contains(edge - before) else { return }
            let middle = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            middle.press(
                forDuration: 0.05, thenDragTo: middle.withOffset(CGVector(dx: 0, dy: edge - before - 40)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
            if field.frame.maxY == before { return }
        }
    }

    private func createDebt(in app: XCUIApplication) async -> Bool {
        guard openInterestTerms(in: app) else { return false }
        enter("12", in: app.textFields["native.debt.rate"], app: app)
        enter("250", in: app.textFields["native.debt.minimum"], app: app)
        app.swipeDown(velocity: .slow)
        guard await tapWhenReady(app.buttons["native.debt.save"], in: app) else { return false }
        XCTAssertTrue(app.shellElement("native.debt.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.done"].tap()
        return true
    }

    private func openInterestTerms(in app: XCUIApplication) -> Bool {
        shellTabButton(.capital, in: app).tap()
        let create = revealRootMoreItem("native.debt.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return false }
        create.tap()
        let name = app.textFields["native.debt.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Bank loan")
        enter("1000", in: app.textFields["native.debt.principal"], app: app)
        tapInForm(app.shellElement("native.debt.moreDetails"), in: app)
        tapInForm(app.shellElement("native.debt.accrual"), in: app)
        app.buttons["With interest"].firstMatch.tap()
        return true
    }

    private func applyCorrections(in app: XCUIApplication) async -> Bool {
        openMenu("Change rate", in: app)
        enter("10", in: app.textFields["native.debt.rateChange.rate"], app: app)
        guard await tapWhenReady(app.buttons["native.debt.rateChange.review"], in: app) else { return false }
        guard await tapWhenReady(app.buttons["native.debt.rateChange.save"], in: app) else { return false }
        XCTAssertTrue(app.shellElement("native.debt.rateChange.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.rateChange.done"].tap()
        assertValue("native.debt.annualRate", includes: "10", in: app)

        openMenu("Add fee", in: app)
        enter("5", in: app.textFields["native.debt.fee.amount"], app: app)
        guard await tapWhenReady(app.buttons["native.debt.fee.review"], in: app) else { return false }
        guard await tapWhenReady(app.buttons["native.debt.fee.save"], in: app) else { return false }
        XCTAssertTrue(app.shellElement("native.debt.fee.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.fee.done"].tap()
        assertValue("native.debt.fees", includes: "5.00 euros", in: app)

        openMenu("Waive amount", in: app)
        enter("100", in: app.textFields["native.debt.waiver.principal"], app: app)
        enter("Agreed", in: app.textFields["native.debt.waiver.reason"], app: app)
        guard await tapWhenReady(app.buttons["native.debt.waiver.review"], in: app) else { return false }
        assertValue("native.debt.waiver.review.remaining", includes: "900.00 euros", in: app)
        guard await tapWhenReady(app.buttons["native.debt.waiver.save"], in: app) else { return false }
        XCTAssertTrue(app.shellElement("native.debt.waiver.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.waiver.done"].tap()
        assertValue("native.debt.remaining", includes: "900.00 euros", in: app)

        openMenu("Change rate", in: app)
        enter("9", in: app.textFields["native.debt.rateChange.rate"], app: app)
        guard await tapWhenReady(app.buttons["native.debt.rateChange.review"], in: app) else { return false }
        let refusal = app.shellElement("native.debt.rateChange.notice")
        XCTAssertTrue(refusal.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(refusal.label.contains("after the last repayment or waived amount"))
        XCTAssertFalse(app.buttons["native.debt.rateChange.save"].exists)
        attach("A rate on a settled date is refused", app)
        app.navigationBars.buttons["Cancel"].tap()
        let discard = app.buttons["Discard changes"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout)); discard.tap()
        assertValue("native.debt.annualRate", includes: "10", in: app)

        openMenu("Run a repayment scenario", in: app)
        enter("500", in: app.textFields["native.debt.payoff.budget"], app: app)
        guard await tapWhenReady(app.buttons["native.debt.payoff.review"], in: app) else { return false }
        XCTAssertTrue(app.shellElement("native.debt.payoff.review.interest").waitForExistence(timeout: shellTimeout))
        attach("Repayment scenario review keeps balances unchanged", app)
        guard await tapWhenReady(app.buttons["native.debt.payoff.save"], in: app) else { return false }
        XCTAssertTrue(app.shellElement("native.debt.payoff.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.payoff.done"].tap()
        return true
    }

    private func repayThenReverse(in app: XCUIApplication) async {
        let repay = app.buttons["native.debt.repay"]
        moveBetweenBars(repay, in: app); repay.tap()
        let account = app.shellElement("native.debt.payment.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); tapInForm(account, in: app)
        let source = app.buttons["Debt source · EUR"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout)); source.tap()
        enter("70", in: app.textFields["native.debt.payment.principal"], app: app)
        guard await tapWhenReady(app.buttons["native.debt.payment.review"], in: app) else { return }
        guard await tapWhenReady(app.buttons["native.debt.payment.save"], in: app) else { return }
        XCTAssertTrue(app.shellElement("native.debt.payment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.payment.done"].tap()
        assertValue("native.debt.remaining", includes: "830.00 euros", in: app)
        openPlan(in: app)
        XCTAssertTrue(app.shellElement("native.debt.story.stale").waitForExistence(timeout: shellTimeout))
        returnToDebt(in: app)

        let reversals = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.reverse."))
        let reverse = reversals.element(boundBy: 1)
        moveBetweenBars(reverse, in: app); reverse.tap()
        enter("Wrong account", in: app.textFields["native.debt.reversal.reason"], app: app)
        guard await tapWhenReady(app.buttons["native.debt.reversal.review"], in: app) else { return }
        assertValue("native.debt.reversal.review.remaining", includes: "900.00 euros", in: app)
        assertValue("native.debt.reversal.review.cash", includes: "500.00 euros", in: app)
        guard await tapWhenReady(app.buttons["native.debt.reversal.save"], in: app) else { return }
        XCTAssertTrue(app.shellElement("native.debt.reversal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.reversal.done"].tap()
        assertValue("native.debt.remaining", includes: "900.00 euros", in: app)
        attach("Reversed settlement keeps its reason in history", app)
    }

    private func openPlan(in app: XCUIApplication) {
        let plan = app.buttons["native.debt.plan"]
        moveBetweenBars(plan, in: app); plan.tap()
        let title = app.shellElement("native.debt.story.title")
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(title.label.hasPrefix("Debt-free in"), title.label)
    }

    private func returnToDebt(in app: XCUIApplication) {
        app.navigationBars["Repayment plan"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Repayment plan"].waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["Bank loan"].waitForExistence(timeout: shellTimeout))
    }

    private func moveBetweenBars(_ element: XCUIElement, in app: XCUIApplication) {
        lifeReveal(element, in: app)
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
        let window = app.windows.firstMatch
        let top = app.navigationBars["Bank loan"].frame.maxY
        let bottom = app.tabBars.firstMatch.frame.minY
        for _ in 0..<8 {
            let frame = element.frame
            guard frame.minY < top || frame.maxY > bottom else { return }
            let distance = frame.minY < top ? top - frame.minY + 24 : bottom - frame.maxY - 24
            let step = min(max(distance, -window.frame.height / 3), window.frame.height / 3)
            let middle = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            middle.press(
                forDuration: 0.05, thenDragTo: middle.withOffset(CGVector(dx: 0, dy: step)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTFail("\(element) stays behind a bar: \(element.frame), bars \(top) and \(bottom)")
    }

    private func openMenu(_ title: String, in app: XCUIApplication) {
        let more = app.buttons["native.debt.more"]
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout)); more.tap()
        let item = app.buttons[title].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout)); item.tap()
    }

    private func enter(_ text: String, in field: XCUIElement, app: XCUIApplication) {
        tapInForm(field, in: app)
        field.typeText(text)
    }

    private func tapInForm(_ element: XCUIElement, in app: XCUIApplication) {
        _ = element.waitForExistence(timeout: 2)
        lifeReveal(element, in: app, inSheet: true)
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
        let docked = NSPredicate(
            format: "identifier BEGINSWITH %@ AND (identifier ENDSWITH %@ OR identifier ENDSWITH %@)",
            "native.debt.", ".save", ".review")
        let action = app.buttons.matching(docked).firstMatch
        let window = app.windows.firstMatch
        for _ in 0..<8 {
            let covered = action.exists ? element.frame.maxY + dockedReach - action.frame.minY : 0
            guard covered > 0 else { return element.tap() }
            let middle = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let travel = min(covered + 24, window.frame.height / 4)
            middle.press(
                forDuration: 0.05, thenDragTo: middle.withOffset(CGVector(dx: 0, dy: -travel)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTFail("\(element) stays too near the docked action: \(element.frame), action \(action.frame)")
    }

    private func tapWhenReady(_ button: XCUIElement, in app: XCUIApplication) async -> Bool {
        let ready = await waitForNativeAction(button, in: app)
        XCTAssertTrue(ready); guard ready else { return false }
        button.tap()
        return true
    }

    private func assertValue(_ identifier: String, includes amount: String, in app: XCUIApplication) {
        let value = app.shellElement(identifier)
        lifeReveal(value, in: app)
        XCTAssertTrue((value.label + " " + (value.value as? String ?? "")).contains(amount))
    }

    private func attach(_ name: String, _ app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name; shot.lifetime = .keepAlways; add(shot)
    }
}

extension NativeDebtInterestTests {
    func testTouchAboveTheDockedSaveReachesTheFieldAndSavesNothing() {
        let book = NativeTestBook(currency: "EUR").account("Debt source", opening: "500")
        let app = launchPreparedShell(book, ShellLaunch.english)
        guard openInterestTerms(in: app) else { return }
        let field = app.textFields["native.debt.minimum"], save = app.buttons["native.debt.save"]
        let done = app.buttons["native.debt.inputDone"], window = app.windows.firstMatch
        enter("12", in: app.textFields["native.debt.rate"], app: app)
        enter("250", in: field, app: app)
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(save.isEnabled)

        let gap = park(field, above: save, in: app)
        XCTAssertTrue((0...8).contains(gap), "The field stays \(gap) points above Save.")
        attach("Field directly above Save", app)
        let origin = window.coordinate(withNormalizedOffset: .zero)
        origin.withOffset(CGVector(dx: field.frame.midX, dy: field.frame.maxY - 2)).tap()
        let focused = pollUntil(timeout: 3) { (field.value(forKey: "hasKeyboardFocus") as? Bool) == true }
        attach("After the touch above Save", app)
        XCTAssertEqual(focused, .completed, "The touch above Save gives the focus to the field.")
        XCTAssertFalse(app.shellElement("native.debt.saved").exists, "The touch above Save saves nothing.")
        guard focused == .completed else { return }

        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
        origin.withOffset(CGVector(dx: save.frame.minX - 6, dy: save.frame.midY)).tap()
        XCTAssertFalse(
            app.shellElement("native.debt.saved").waitForExistence(timeout: 2),
            "The touch beside Save saves nothing.")
    }

    private func park(_ field: XCUIElement, above action: XCUIElement, in app: XCUIApplication) -> CGFloat {
        let middle = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        var slop: CGFloat = 10
        for _ in 0..<8 {
            let gap = action.frame.minY - field.frame.maxY
            if (0...8).contains(gap) { return gap }
            let wanted = gap - 4
            let before = field.frame.maxY
            let travel = wanted + (wanted > 0 ? slop : -slop)
            middle.press(
                forDuration: 0.05, thenDragTo: middle.withOffset(CGVector(dx: 0, dy: travel)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
            slop = min(max(slop + (abs(wanted) - abs(field.frame.maxY - before)), 0), 40)
        }
        return action.frame.minY - field.frame.maxY
    }

    func testDebtRowStatesTheNextPaymentInLifeTime() async {
        let book = NativeTestBook(currency: "EUR").account("Debt source", opening: "500")
        let app = launchPreparedShell(book, ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        guard await createDebt(in: app) else { return }
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        lifeWaitLabel(row, contains: "payments left", "The row names the next payment.")
        attach("Debt row with the next payment in life time", app)
        XCTAssertFalse(row.label.contains("€250.00"), row.label)
        XCTAssertNotNil(row.label.range(of: "Next 12.5 (h|hours) on ", options: .regularExpression), row.label)
    }
}
