import XCTest

extension MacLedgerWindowTests {
    func testShoppingEstimateSurvivesRelaunchWithoutAnExpense() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        openPlanSection("Life tools", in: app)
        let add = app.buttons["lifeAdd"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        let name = app.textFields["lifeName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("701")
        app.buttons["lifeSave"].click()
        let item = app.buttons["shoppingAdd"]
        XCTAssertTrue(item.waitForExistence(timeout: 6))
        item.click()
        let title = app.textFields["shoppingName"]
        XCTAssertTrue(title.waitForExistence(timeout: 6))
        title.click()
        title.typeText("702")
        let price = app.textFields["shoppingPrice"]
        price.click()
        price.typeText("25")
        app.checkBoxes["In basket"].firstMatch.click()
        app.buttons["shoppingSave"].click()
        XCTAssertTrue(title.waitForNonExistence(timeout: 8))
        let estimate = app.staticTexts["basketEstimate"]
        XCTAssertTrue(estimate.waitForExistence(timeout: 6))
        XCTAssertTrue(estimate.valueDescription.contains("25.00"))
        app.terminate()
        app.launch()
        app.activate()
        let reopened = app.windows.firstMatch
        let balance = reopened.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
        reopened.staticTexts["Planning"].firstMatch.click()
        openPlanSection("Life tools", in: app)
        let row = app.staticTexts["701"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 6))
        row.click()
        XCTAssertTrue(estimate.waitForExistence(timeout: 6))
        XCTAssertTrue(estimate.valueDescription.contains("25.00"))
    }

    func testSpendingPlanKeepsEstimatedCostOutsideTheLedger() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        openPlanSection("Spending plans", in: app)
        let create = app.menuButtons["newSpendingPlan"]
        XCTAssertTrue(create.waitForExistence(timeout: 8))
        create.click()
        app.menuItems["Purchase"].firstMatch.click()
        let name = app.textFields["spendingName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("610")
        let price = app.textFields["spendingAmount"]
        price.click()
        price.typeText("30")
        app.sheets.buttons["Save"].firstMatch.click()
        XCTAssertTrue(name.waitForNonExistence(timeout: 8))
        let estimate = app.staticTexts["spendingEstimate"]
        XCTAssertTrue(estimate.waitForExistence(timeout: 8))
        XCTAssertTrue(estimate.valueDescription.contains("30.00"))
        XCTAssertFalse(app.sheets.firstMatch.exists)
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
        window.staticTexts["Planning"].firstMatch.click()
        XCTAssertTrue(estimate.waitForExistence(timeout: 8))
        app.menuButtons["addPlanTerm"].click()
        app.menuItems["Payment stage"].firstMatch.click()
        let term = app.textFields["termName"]
        XCTAssertTrue(term.waitForExistence(timeout: 6))
        term.click()
        term.typeText("611")
        let amount = app.textFields["termAmount"]
        amount.click()
        amount.typeText("12")
        app.sheets.buttons["Save"].firstMatch.click()
        let pay = app.buttons["payNextStage"]
        XCTAssertTrue(pay.waitForExistence(timeout: 8))
        pay.click()
        let save = app.buttons["saveEntry"]
        XCTAssertTrue(save.waitForExistence(timeout: 6))
        save.click()
        XCTAssertTrue(save.waitForNonExistence(timeout: 8))
        XCTAssertTrue(pay.waitForNonExistence(timeout: 8))
        cancelPaidPlan(in: app)
        window.staticTexts["Overview"].firstMatch.click()
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("88.00"))
    }

    private func cancelPaidPlan(in app: XCUIApplication) {
        let menu = app.menuButtons["spendingActions"]
        XCTAssertTrue(menu.waitForExistence(timeout: 6))
        menu.click()
        app.menuItems["Cancel plan"].firstMatch.click()
        let reason = app.descendants(matching: .any).matching(identifier: "planStatusReason").element
        XCTAssertTrue(reason.waitForExistence(timeout: 6))
        reason.click()
        reason.typeText("612")
        XCTAssertTrue(app.staticTexts["Payments and deposits stay on record. Cancelling reverses no charge."].exists)
        app.buttons["Cancel plan"].click()
        XCTAssertTrue(reason.waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["spendingEstimate"].waitForNonExistence(timeout: 8))
        app.menuButtons["Filters"].firstMatch.click()
        app.menuItems["Show cancelled"].firstMatch.click()
        XCTAssertTrue(app.staticTexts["Cancelled"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["spendingEstimate"].waitForExistence(timeout: 8))
    }

    func testEnvelopeLimitsReplaceTheFreeAmountInTheBudget() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        openPlanSection("Budgets", in: app)
        window.buttons["newPlan"].click()
        let name = window.textFields["planName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("812")
        let amount = window.textFields["planAmount"]
        amount.click()
        amount.typeText("999")
        addEnvelope("818", amount: "23", index: 0, in: window)
        addEnvelope("819", amount: "16", index: 1, in: window)
        XCTAssertFalse(amount.exists)
        window.buttons["budgetSave"].click()
        let row = window.staticTexts["812"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.click()
        let limit = window.staticTexts["budgetLimit"]
        XCTAssertTrue(limit.waitForExistence(timeout: 6))
        XCTAssertTrue(limit.valueDescription.contains("39.00"))
        let names = window.descendants(matching: .any).matching(identifier: "budgetEnvelopeName")
        XCTAssertTrue(names.element(boundBy: 1).waitForExistence(timeout: 6))
        XCTAssertEqual(names.count, 2)
        for name in ["818", "819"] {
            let match = NSPredicate(format: "label == %@ OR title == %@ OR value == %@", name, name, name)
            XCTAssertEqual(names.matching(match).count, 1)
        }
    }

    private func addEnvelope(_ label: String, amount: String, index: Int, in window: XCUIElement) {
        let category = window.textFields["envelopeCategory"]
        reveal(category, in: window)
        category.click()
        category.typeText(label)
        window.buttons["addEnvelope"].click()
        let limit = window.textFields.matching(identifier: "envelopeLimit").element(boundBy: index)
        XCTAssertTrue(limit.waitForExistence(timeout: 5))
        limit.click()
        limit.typeText(amount)
    }

    func testGoalContributionReservesCashWithoutATransfer() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        openPlanSection("Goals", in: app)
        window.buttons["newPlan"].click()
        let name = window.textFields["planName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("703")
        let target = window.textFields["planAmount"]
        target.click()
        target.typeText("80")
        window.buttons["savePlan"].click()
        let row = window.staticTexts["703"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.click()
        let add = window.buttons["Set aside money"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.click()
        let money = window.textFields["contributionAmount"]
        money.click()
        money.typeText("15")
        window.buttons["Review changes"].click()
        XCTAssertFalse(window.staticTexts["goalContribution"].exists)
        window.buttons["Save"].click()
        let entry = window.staticTexts["goalContribution"]
        XCTAssertTrue(entry.waitForExistence(timeout: 8))
        XCTAssertTrue(entry.valueDescription.contains("15.00"))
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func testPlannedIncomeRaisesTheBalanceOnlyWhenReceived() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        let add = window.buttons["newPlan"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        let direction = window.radioGroups["planDirection"].radioButtons["Income"]
        XCTAssertTrue(direction.waitForExistence(timeout: 6))
        direction.click()
        XCTAssertEqual(direction.value as? Int, 1)
        let name = window.textFields["planName"]
        name.click()
        name.typeText("706")
        let amount = window.textFields["planAmount"]
        amount.click()
        amount.typeText("17")
        window.buttons["savePlan"].click()
        let row = window.staticTexts["706"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
        window.staticTexts["Planning"].firstMatch.click()
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.click()
        let record = window.buttons["Record income"]
        XCTAssertTrue(record.waitForExistence(timeout: 6))
        XCTAssertFalse(window.buttons["Record payment"].exists)
        record.click()
        window.buttons["Review changes"].click()
        window.buttons["Save"].click()
        XCTAssertTrue(window.staticTexts["Received"].firstMatch.waitForExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("117.00"))
    }

    func testPartialPaymentAndUnlinkKeepTheRecordedExpense() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        let add = window.buttons["newPlan"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        let name = window.textFields["planName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("704")
        let amount = window.textFields["planAmount"]
        amount.click()
        amount.typeText("17")
        window.buttons["savePlan"].click()
        let row = window.staticTexts["704"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.click()
        let record = window.buttons["Record amount"]
        XCTAssertTrue(record.waitForExistence(timeout: 5))
        record.click()
        let part = window.textFields["paymentAmount"]
        part.click()
        selectFieldContents(in: app)
        app.typeText("5")
        XCTAssertEqual(part.value as? String, "5")
        window.buttons["Review changes"].click()
        window.buttons["Save"].click()
        XCTAssertTrue(window.staticTexts["Partly paid"].firstMatch.waitForExistence(timeout: 8))
        row.click()
        let due = window.staticTexts["paymentRemaining"]
        XCTAssertTrue(due.waitForExistence(timeout: 6))
        XCTAssertTrue(due.valueDescription.contains("12.00"))
        window.buttons["Unlink record"].click()
        window.buttons["Review changes"].click()
        window.buttons["Save"].click()
        XCTAssertTrue(window.staticTexts["Partly paid"].firstMatch.waitForNonExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("95.00"))
    }

}

extension MacLedgerWindowTests {
    func testPlanSurvivesNavigationAndRequiresExplicitDiscard() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        let planning = window.staticTexts["Planning"].firstMatch
        planning.click()
        let add = window.buttons["newPlan"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        let name = window.textFields["planName"]
        let amount = window.textFields["planAmount"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("714")
        amount.click()
        amount.typeText("450.90")
        window.staticTexts["Capital"].firstMatch.click()
        XCTAssertTrue(window.staticTexts["netWorth"].waitForExistence(timeout: 6))
        planning.click()
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        XCTAssertEqual(name.value as? String, "714")
        XCTAssertEqual(amount.value as? String, "450.90")
        window.buttons["Cancel"].firstMatch.click()
        let keep = app.buttons["Keep editing"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        keep.click()
        XCTAssertTrue(amount.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertEqual(amount.value as? String, "450.90")
        window.buttons["Cancel"].firstMatch.click()
        app.buttons["Discard"].firstMatch.click()
        XCTAssertTrue(name.waitForNonExistence(timeout: 5))
        add.click()
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        XCTAssertEqual(name.value as? String, "")
        XCTAssertEqual(amount.value as? String, "")
    }

    func testPlanningAndAnalyticsReadTheSameBook() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        let add = window.buttons["newPlan"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        add.click()
        let name = window.textFields["planName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("702")
        let amount = window.textFields["planAmount"]
        amount.click()
        amount.typeText("17")
        window.buttons["savePlan"].click()
        let planned = window.staticTexts["702"].firstMatch
        XCTAssertTrue(planned.waitForExistence(timeout: 8))
        planned.click()
        XCTAssertTrue(window.buttons["Record payment"].waitForExistence(timeout: 5))
        capture(window, named: "Mac Planning")
        window.staticTexts["Analytics"].firstMatch.click()
        XCTAssertTrue(window.staticTexts["Cash flow"].firstMatch.waitForExistence(timeout: 8))
        let period = window.radioGroups["analyticsRange"]
        XCTAssertTrue(period.waitForExistence(timeout: 5))
        capture(window, named: "Mac Analytics")
        period.radioButtons["Year"].click()
        XCTAssertTrue(window.staticTexts["No records in this period"].firstMatch.waitForExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    func testArchivedSubscriptionCanBeRestoredWithoutRecordingAPayment() {
        let app = launchBook()
        let window = app.windows.firstMatch
        createAccount(in: window)
        XCTAssertTrue(window.staticTexts["accountBalance"].waitForExistence(timeout: 8))
        window.staticTexts["Planning"].firstMatch.click()
        openPlanSection("Subscriptions", in: app)
        window.buttons["newPlan"].click()
        let name = window.textFields["subscriptionName"]
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.click()
        name.typeText("705")
        let price = window.textFields["subscriptionPrice"]
        price.click()
        price.typeText("19")
        let review = window.buttons["Review changes"]
        XCTAssertTrue(review.isEnabled)
        let website = window.textFields["subscriptionWebsite"]
        website.click()
        website.typeText("123")
        XCTAssertFalse(review.isEnabled)
        selectFieldContents(in: app)
        app.typeKey(.delete, modifierFlags: [])
        XCTAssertTrue(review.isEnabled)
        review.click()
        let save = window.buttons["Save subscription"]
        XCTAssertTrue(save.waitForExistence(timeout: 6))
        capture(window, named: "Mac subscription review")
        save.click()
        let row = window.staticTexts["705"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.click()
        changeSubscription("Archive local tracking", in: window)
        XCTAssertTrue(window.staticTexts["Archived"].firstMatch.waitForExistence(timeout: 8))
        row.click()
        changeSubscription("Restore local tracking", in: window)
        XCTAssertTrue(window.staticTexts["Active"].firstMatch.waitForExistence(timeout: 8))
        window.staticTexts["Overview"].firstMatch.click()
        let balance = window.staticTexts["accountBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 8))
        XCTAssertTrue(balance.valueDescription.contains("100.00"))
    }

    private func changeSubscription(_ label: String, in window: XCUIElement) {
        let button = window.buttons[label]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.click()
        window.buttons["Review changes"].click()
        let save = window.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.click()
        XCTAssertTrue(save.waitForNonExistence(timeout: 8))
    }

    func reveal(_ element: XCUIElement, in window: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 6))
        let column = window.scrollViews.allElementsBoundByIndex.filter {
            $0.frame.minX <= element.frame.midX && element.frame.midX <= $0.frame.maxX
        }.min { $0.frame.width < $1.frame.width }
        guard let form = column else { return }
        for _ in 0..<10 where !form.frame.insetBy(dx: 0, dy: 8).contains(element.frame) {
            form.scroll(byDeltaX: 0, deltaY: element.frame.midY > form.frame.midY ? -120 : 120)
        }
    }

    func openPlanSection(_ name: String, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let segment = window.radioGroups["planKind"].radioButtons[name]
        let menu = window.popUpButtons["planKind"]
        XCTAssertTrue(segment.waitForExistence(timeout: 6) || menu.exists, name)
        if segment.exists {
            segment.click()
        } else {
            menu.click()
            menu.menuItems[name].firstMatch.click()
        }
        XCTAssertFalse(app.sheets.firstMatch.exists)
    }
}
