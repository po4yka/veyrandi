import UIKit
import XCTest

@MainActor
final class NativeLifeTimeUnitTests: XCTestCase {
    private func launch(payRate: Bool, rate: String = "20") -> XCUIApplication {
        var arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        if payRate { arguments += ["-native-test-pay-rate", rate, "EUR"] }
        let app = launchShell(arguments)
        XCTAssertTrue(app.buttons["shell.unitSwitch.time"].waitForExistence(timeout: shellTimeout))
        return app
    }

    func testTheDailyChartPlotsTimeInTheLifeTimeUnit() async {
        let app = launch(payRate: true)
        let mode = app.segmentedControls["native.overview.mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        mode.buttons["Over time"].tap()
        let chart = app.shellElement("native.overview.dailyChart")
        XCTAssertTrue(chart.waitForExistence(timeout: shellTimeout))
        let money = NSPredicate(format: "value CONTAINS %@", "EUR")
        await fulfillment(of: [expectation(for: money, evaluatedWith: chart)], timeout: shellTimeout)
        let unit = app.buttons["shell.unitSwitch.time"]
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        let time = NSPredicate(format: "NOT (value CONTAINS %@)", "EUR")
        await fulfillment(of: [expectation(for: time, evaluatedWith: chart)], timeout: shellTimeout)
        attach("Daily chart, life time", app)
    }

    private var isPhone: Bool { UIDevice.current.userInterfaceIdiom == .phone }

    private func leavePushedDetail(_ app: XCUIApplication) {
        guard isPhone else { return }
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    private func attach(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waitForCard(_ card: XCUIElement, toSpeak phrase: String) {
        let spoken = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", phrase), object: card)
        XCTAssertEqual(XCTWaiter.wait(for: [spoken], timeout: shellTimeout), .completed)
    }

    private func rows(_ app: XCUIApplication) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND identifier != %@ AND label CONTAINS %@", "native.transaction.",
                "native.transaction.amount", "€"))
    }

    private func timeRows(_ app: XCUIApplication) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND identifier != %@ AND (label MATCHES %@)", "native.transaction.",
                "native.transaction.lifeTime", ".*[0-9] (minutes?|hours?|(work )?days?).*"))
    }

    func testTheSwitchChangesEachRowAndReturnsInOneActionFromAnotherRoot() {
        let app = launch(payRate: true)
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(app.buttons["shell.unitSwitch.money"].isSelected)
        attach("Overview, money", app)
        app.buttons["shell.unitSwitch.money"].tap()
        XCTAssertTrue(app.buttons["shell.unitSwitch.money"].isSelected)
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        let card = app.buttons["summary.difference"]
        waitForCard(card, toSpeak: "of your life")
        let label = XCTAttachment(string: card.label)
        label.name = "Difference card label, life time"
        label.lifetime = .keepAlways
        add(label)
        attach("Overview, life time", app)
        app.shellRootControl(.transactions).tap()
        let onTransactions = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(onTransactions.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(timeRows(app).firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows(app).count, 0)
        timeRows(app).firstMatch.tap()
        let amount = app.descendants(matching: .any)["native.transaction.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(amount.label.contains("€"), amount.label)
        let lifeTime = app.descendants(matching: .any)["native.transaction.lifeTime"]
        XCTAssertFalse(lifeTime.exists)
        attach("Transactions, life time", app)
        leavePushedDetail(app)
        XCTAssertTrue(onTransactions.waitForExistence(timeout: shellTimeout))
        app.buttons["shell.unitSwitch.money"].tap()
        XCTAssertTrue(rows(app).firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(timeRows(app).firstMatch.waitForNonExistence(timeout: shellTimeout))
        if isPhone { rows(app).firstMatch.tap() }
        XCTAssertTrue(lifeTime.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lifeTime.label.contains("of your life"), lifeTime.label)
        XCTAssertFalse(amount.exists)
        XCTAssertFalse(app.buttons["shell.unitSwitch.time"].exists)
        attach("Transactions, money", app)
    }

    func testTheSwitchWithoutAnEarningBasisOpensItsSelectionAndKeepsMoney() {
        let app = launch(payRate: false)
        let unit = app.buttons["shell.unitSwitch.time"]
        unit.tap()
        let rate = app.textFields["native.earningBasis.rate"]
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout))
        attach("Earning basis selection", app)
        XCTAssertTrue(app.buttons["shell.unitSwitch.money"].isSelected)
        let save = app.buttons["native.earningBasis.save"]
        lifeType("0", into: rate, in: app)
        XCTAssertFalse(save.isEnabled)
        rate.typeText(".5")
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(rate.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        attach("Life time after the basis is saved", app)
    }

    func testDigitsStayVisibleWhileThePersonTypesInArabic() throws {
        let app = launchShell(ShellLaunch.arabic + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        let rate = app.textFields["native.earningBasis.rate"]
        lifeType("125", into: rate, in: app)
        XCTAssertTrue(app.buttons["native.earningBasis.save"].isEnabled)
        attach("Hourly rate, digits typed in Arabic", app)
        let image = try XCTUnwrap(rate.screenshot().image.cgImage)
        let half = CGRect(x: image.width / 2, y: 0, width: image.width / 2, height: image.height)
        let contrast = try NativeExactValuePixels.contrast(XCTUnwrap(image.cropping(to: half)))
        XCTAssertGreaterThanOrEqual(contrast, 4.5, "The typed digits must show at the leading edge of the field.")
    }

    func testTheUnitStaysSelectedAfterARelaunchAndTheCardSpeaksRussian() {
        let arguments =
            ShellLaunch.russian + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
            ]
        let app = launchShell(arguments)
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertEqual(unit.label, "Время")
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        app.terminate(); app.launchArguments = arguments; app.launch()
        let again = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(again.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(again.label, "Время")
        XCTAssertTrue(again.isSelected)
        let card = app.buttons["summary.difference"]
        waitForCard(card, toSpeak: "вашей жизни")
        XCTAssertFalse(card.label.contains(".."), card.label)
        let label = XCTAttachment(string: card.label)
        label.name = "Difference card label, life time, Russian"
        label.lifetime = .keepAlways
        add(label)
        attach("Overview, life time, Russian", app)
    }

    private func text(_ value: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", value)).firstMatch
    }

    func testThePurchaseCheckShowsTheLifeTimeWithNoQuestion() {
        let app = launch(payRate: true)
        checkPurchase("1440", in: app)
        let result = app.staticTexts["9 work days of your life"]
        revealInSheet(result, in: app)
        XCTAssertTrue(result.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(result.label, "9 work days of your life")
        XCTAssertFalse(text("Was it worth the time?", in: app).exists)
        attach("Purchase check, life time", app)
    }

    private func row(_ pattern: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND identifier != %@ AND label MATCHES %@", "native.transaction.",
                "native.transaction.lifeTime", pattern)
        ).firstMatch
    }

    func testTheRecordDetailAsksTheQuestionOnlyAboveOneWorkDay() {
        let app = launch(payRate: true, rate: "2")
        let unit = app.buttons["shell.unitSwitch.time"]
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        app.shellRootControl(.transactions).tap()
        let small = row(".*[^0-9.]([0-7](\\.[0-9])? hours?|8 hours).*", in: app)
        lifeReveal(small, in: app)
        XCTAssertTrue(small.waitForExistence(timeout: shellTimeout))
        small.tap()
        let amount = app.descendants(matching: .any)["native.transaction.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        let question = app.descendants(matching: .any)["native.transaction.reflection"]
        XCTAssertFalse(question.exists)
        leavePushedDetail(app)
        let large = row("^[^+]*[0-9] work days.*", in: app)
        lifeReveal(large, in: app)
        XCTAssertTrue(large.waitForExistence(timeout: shellTimeout))
        large.tap()
        XCTAssertTrue(question.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(question.label, "Was it worth the time?")
        attach("Record detail with the question", app)
    }

    func testTheLifeTimeUnitInDarkAppearance() throws {
        let appearance = try ShellSystemAppearance()
        defer { appearance.restore() }
        try appearance.set(.dark)
        let app = launch(payRate: true)
        let unit = app.buttons["shell.unitSwitch.time"]
        attach("Overview, money, dark", app)
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        let card = app.buttons["summary.difference"]
        waitForCard(card, toSpeak: "of your life")
        attach("Overview, life time, dark", app)
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(timeRows(app).firstMatch.waitForExistence(timeout: shellTimeout))
        attach("Transactions, life time, dark", app)
    }

    func testHideAmountsHidesEachLifeTimeValue() {
        let app = launch(payRate: true)
        let unit = app.buttons["shell.unitSwitch.time"]
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        let amounts = app.buttons["shell.toolbar.amounts"]
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        amounts.tap()
        let card = app.buttons["summary.difference"]
        let masked = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", "Amounts are hidden"), object: card)
        XCTAssertEqual(XCTWaiter.wait(for: [masked], timeout: shellTimeout), .completed)
        for fragment in ["days", "hours", "minutes", "worth"] {
            XCTAssertFalse(card.label.contains(fragment), card.label)
        }
        let time = NSPredicate(format: "label MATCHES %@", "^[^A-Za-z]*[0-9] (wd|h|min|work days|hours)$")
        XCTAssertEqual(app.staticTexts.matching(time).allElementsBoundByIndex.map(\.label), [])
        attach("Overview, hidden", app)
        app.shellRootControl(.transactions).tap()
        let anyRow = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertTrue(anyRow.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(timeRows(app).count, 0)
        XCTAssertEqual(rows(app).count, 0)
        attach("Transactions, hidden", app)
    }
}
