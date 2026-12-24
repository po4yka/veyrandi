import XCTest

@MainActor
final class NativeLifeTimeReportsTests: XCTestCase {
    private let lifeTime = NSPredicate(format: "label MATCHES %@", ".*[0-9] (minutes?|hours?|work days?).*")

    private func launch(payRate: Bool = true, time: Bool = false) -> XCUIApplication {
        var arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        if payRate { arguments += ["-native-test-pay-rate", "20", "EUR"] }
        let app = launchShell(arguments)
        if time { select("time", in: app) }
        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(app.segmentedControls["native.analytics.range"].waitForExistence(timeout: shellTimeout))
        return app
    }

    private func open(_ identifier: String, in app: XCUIApplication) {
        let element = app.shellElement(identifier)
        for _ in 0..<15 where !(element.exists && element.isHittable) {
            app.swipeUp()
            _ = element.waitForExistence(timeout: 1)
        }
        XCTAssertTrue(element.isHittable, identifier)
        element.tap()
    }

    private func back(_ app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    private func select(_ unit: String, in app: XCUIApplication) {
        let control = app.buttons["shell.unitSwitch.\(unit)"]
        for _ in 0..<15 where !(control.exists && control.isHittable) { app.swipeDown() }
        control.tap()
        XCTAssertTrue(control.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout * 3), unit)
    }

    private func categoryRows(_ app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "%,"))
    }

    private func attach(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testTheCategoryReportFollowsTheDisplayUnit() {
        let app = launch(time: true)
        open("native.analytics.report.categories", in: app)
        let total = app.shellElement("native.analytics.categories.total")
        XCTAssertTrue(total.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lifeTime.evaluate(with: total), total.label)
        let rows = categoryRows(app)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        for row in rows.allElementsBoundByIndex {
            XCTAssertTrue(lifeTime.evaluate(with: row), row.label)
            XCTAssertFalse(row.label.contains("euro"), row.label)
        }
        attach("Categories, life time", app)
        back(app)
        selectShellRoot(.overview, in: app)
        select("money", in: app)
        selectShellRoot(.analytics, in: app)
        open("native.analytics.report.categories", in: app)
        XCTAssertTrue(categoryRows(app).firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(total.label.contains("euros"), total.label)
        XCTAssertFalse(lifeTime.evaluate(with: total), total.label)
        for row in categoryRows(app).allElementsBoundByIndex {
            XCTAssertTrue(row.label.contains("euros"), row.label)
            XCTAssertFalse(lifeTime.evaluate(with: row), row.label)
        }
        attach("Categories, money", app)
    }

    func testTheWeekComparisonAndTheAccountsFollowTheDisplayUnit() {
        var app = launch(time: true)
        app.segmentedControls["native.analytics.range"].buttons["Year"].tap()
        let card = app.shellElement("native.analytics.weekOverWeek")
        XCTAssertTrue(card.waitForExistence(timeout: shellTimeout), "The Year view has a week comparison.")
        XCTAssertTrue(lifeTime.evaluate(with: card), card.label)
        XCTAssertFalse(card.label.contains("euro"), card.label)
        let groups = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "lumen.spectrum.group."))
        XCTAssertTrue(groups.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(groups.count, 5, "The sample has four named categories and Other.")
        for group in groups.allElementsBoundByIndex {
            let value = group.value as? String ?? ""
            XCTAssertFalse(group.label.isEmpty)
            XCTAssertTrue(value.contains("%"), value)
            XCTAssertNotNil(value.range(of: "[0-9] (minutes?|hours?|work days?)", options: .regularExpression), value)
            XCTAssertFalse(value.contains("euro"), value)
        }
        open("native.analytics.weekOverWeek", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.comparison").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(labels(lifeTime, app).firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertGreaterThanOrEqual(labels(lifeTime, app).count, 3, "Both weeks and a contribution show time.")
        XCTAssertFalse(labels(euro, app).firstMatch.exists, labels(euro, app).firstMatch.label)
        attach("Week over week, life time", app)
        back(app)
        open("native.analytics.report.categories", in: app)
        let account = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analytics.account.")
        ).firstMatch
        for _ in 0..<15 where !(account.exists && account.isHittable) {
            app.swipeUp()
            _ = account.waitForExistence(timeout: 1)
        }
        XCTAssertTrue(account.exists, "The report must list its accounts.")
        XCTAssertTrue(lifeTime.evaluate(with: account), account.label)
        XCTAssertFalse(account.label.contains("euro"), account.label)
        attach("Accounts, life time", app)

        app = launch()
        app.segmentedControls["native.analytics.range"].buttons["Year"].tap()
        open("native.analytics.weekOverWeek", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.comparison").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(labels(euro, app).firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(labels(lifeTime, app).firstMatch.exists, labels(lifeTime, app).firstMatch.label)
        attach("Week over week, money", app)
    }

    private let euro = NSPredicate(format: "label CONTAINS %@", "euro")

    private func labels(_ predicate: NSPredicate, _ app: XCUIApplication) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(predicate)
    }

    func testPlacesFollowTheDisplayUnitAndHideTheirAmounts() {
        var app = launch(time: true)
        open("native.analytics.report.places", in: app)
        let total = app.shellElement("native.places.total")
        XCTAssertTrue(total.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lifeTime.evaluate(with: total), total.label)
        XCTAssertFalse(total.label.contains("euro"), total.label)
        app.shellElement("native.places.toggle").tap()
        let market = app.staticTexts["Central Market"]
        XCTAssertTrue(market.waitForExistence(timeout: shellTimeout))
        market.tap()
        let card = app.shellElement("native.places.card.total")
        XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lifeTime.evaluate(with: card), card.label)
        attach("Places, life time", app)

        app = launch()
        selectShellRoot(.overview, in: app)
        select("money", in: app)
        selectShellRoot(.analytics, in: app)
        open("native.analytics.report.places", in: app)
        let money = app.shellElement("native.places.total")
        XCTAssertTrue(money.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(money.label.contains("euro"), money.label)
        XCTAssertFalse(lifeTime.evaluate(with: money), money.label)

        app = launch(time: true)
        let amounts = revealRootMoreItem("shell.more.amounts", in: app)
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        amounts.tap()
        open("native.analytics.report.places", in: app)
        let hidden = app.shellElement("native.places.total")
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(hidden.label, "Amounts are hidden")
        XCTAssertEqual(app.staticTexts.matching(lifeTime).count, 0)
        attach("Places, hidden", app)
    }

    func testTheMonthStoryStatesTheLifeTimeThenAsksAndHidesBoth() {
        let app = launch()
        open("native.analytics.story.current", in: app)
        XCTAssertTrue(app.shellElement("native.story.page").waitForExistence(timeout: shellTimeout))
        let cost = app.shellElement("native.story.lifeTime")
        XCTAssertTrue(cost.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(cost.label.hasPrefix("You spent "), cost.label)
        XCTAssertTrue(cost.label.hasSuffix("of your life. Was it worth the time?"), cost.label)
        attach("Month story, life time", app)
        back(app)
        let amounts = revealRootMoreItem("shell.more.amounts", in: app)
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        amounts.tap()
        open("native.analytics.story.current", in: app)
        XCTAssertTrue(
            app.staticTexts["This story shows amounts. Amounts are hidden."].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(cost.exists)
        let question = NSPredicate(format: "label CONTAINS %@", "worth the time")
        XCTAssertFalse(app.staticTexts.matching(question).firstMatch.exists)
        XCTAssertEqual(app.staticTexts.matching(lifeTime).count, 0)
        attach("Month story, hidden", app)
    }

    func testTheMonthStoryHasNoLifeTimeWithoutAnEarningBasis() {
        let app = launch(payRate: false)
        open("native.analytics.story.current", in: app)
        XCTAssertTrue(app.shellElement("native.story.daysCovered").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.story.lifeTime").exists)
    }

    func testTheLeadAndTheCashFlowReportShowTimeAndNoMoney() {
        let app = launch(time: true)
        let expense = app.shellElement("native.analytics.expense")
        XCTAssertTrue(expense.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lifeTime.evaluate(with: expense), expense.label)
        XCTAssertFalse(expense.label.contains("euro"), expense.label)
        open("native.analytics.report.cashFlow", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.cashFlow").waitForExistence(timeout: shellTimeout))
        let times = app.staticTexts.matching(lifeTime)
        XCTAssertTrue(times.firstMatch.waitForExistence(timeout: shellTimeout))
        let money = NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", "€", "euro")
        let left = app.staticTexts.matching(money).allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(left.isEmpty, left.joined(separator: " | "))
    }
}

extension NativeLifeTimeReportsTests {
    func testTheMonthStoryChartsSpeakTheirValuesInTime() {
        let app = launch(time: true)
        open("native.analytics.story.current", in: app)
        XCTAssertTrue(app.shellElement("native.story.page").waitForExistence(timeout: shellTimeout))
        for chart in ["Income and spending", "Spending by week"] {
            let element = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", chart)).firstMatch
            lifeReveal(element, in: app)
            XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), chart)
            let value = element.value as? String ?? ""
            XCTAssertFalse(value.contains("€"), "\(chart): \(value)")
            XCTAssertNotNil(value.range(of: "[0-9] (minutes?|hours?|work days?)", options: .regularExpression), value)
        }
        attach("Month story charts, life time", app)
    }
}
