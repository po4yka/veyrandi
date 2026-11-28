import UIKit
import XCTest

@MainActor
final class NativeLifeTimeUnitTests: XCTestCase {
    private func launch(payRate: Bool, rate: String = "20") -> XCUIApplication {
        var arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        if payRate { arguments += ["-native-test-pay-rate", rate, "EUR"] }
        let app = launchShell(arguments)
        XCTAssertTrue(app.descendants(matching: .any)["shell.unitSwitch"].waitForExistence(timeout: shellTimeout))
        return app
    }

    private func select(_ unit: XCUIElement, life: Bool) {
        unit.coordinate(withNormalizedOffset: CGVector(dx: life ? 0.75 : 0.25, dy: 0.5)).tap()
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
                "native.transaction.lifeTime", ".*[0-9] (minutes?|hours?|days?).*"))
    }

    func testTheSwitchChangesEachRowAndReturnsInOneActionFromAnotherRoot() {
        let app = launch(payRate: true)
        let unit = app.descendants(matching: .any)["shell.unitSwitch"]
        XCTAssertEqual(unit.value as? String, "Money")
        attach("Overview, money", app)
        select(unit, life: false)
        XCTAssertEqual(unit.value as? String, "Money")
        select(unit, life: true)
        XCTAssertTrue(waitForShell(unit, property: "value", equals: "Time"))
        let card = app.buttons["summary.difference"]
        XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            card.label.contains("of your life") || card.label.contains("Unavailable"),
            "The card must speak life time or an unavailable value: \(card.label)")
        let label = XCTAttachment(string: card.label)
        label.name = "Difference card label, life time"
        label.lifetime = .keepAlways
        add(label)
        attach("Overview, life time", app)
        app.shellRootControl(.transactions).tap()
        let onTransactions = app.descendants(matching: .any)["shell.unitSwitch"]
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
        select(onTransactions, life: false)
        XCTAssertTrue(rows(app).firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(timeRows(app).firstMatch.waitForNonExistence(timeout: shellTimeout))
        if isPhone { rows(app).firstMatch.tap() }
        XCTAssertTrue(lifeTime.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lifeTime.label.contains("of your life"), lifeTime.label)
        XCTAssertFalse(amount.exists)
        XCTAssertFalse(app.descendants(matching: .any)["shell.unitSwitch"].exists)
        attach("Transactions, money", app)
    }

    func testTheSwitchWithoutAnEarningBasisOpensItsSelectionAndKeepsMoney() {
        let app = launch(payRate: false)
        let unit = app.descendants(matching: .any)["shell.unitSwitch"]
        select(unit, life: true)
        let rate = app.textFields["native.earningBasis.rate"]
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout))
        attach("Earning basis selection", app)
        XCTAssertEqual(unit.value as? String, "Money")
        let save = app.buttons["native.earningBasis.save"]
        lifeType("0", into: rate, in: app)
        XCTAssertFalse(save.isEnabled)
        rate.typeText(XCUIKeyboardKey.delete.rawValue + "20")
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(rate.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(unit, property: "value", equals: "Time"))
        attach("Life time after the basis is saved", app)
    }

    func testTheUnitStaysSelectedAfterARelaunchAndTheCardSpeaksRussian() {
        let arguments =
            ShellLaunch.russian + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
            ]
        let app = launchShell(arguments)
        let unit = app.descendants(matching: .any)["shell.unitSwitch"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        select(unit, life: true)
        XCTAssertTrue(waitForShell(unit, property: "value", equals: "Время"))
        app.terminate(); app.launchArguments = arguments; app.launch()
        let again = app.descendants(matching: .any)["shell.unitSwitch"]
        XCTAssertTrue(again.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(again.value as? String, "Время")
        let card = app.buttons["summary.difference"]
        XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(card.label.contains("вашей жизни"), card.label)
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
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let check = app.buttons["native.purchases.check"]
        lifeReveal(check, in: app)
        check.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        lifeType("Headphones", into: app.textFields["native.purchases.check.name"], in: app)
        lifeType("1440", into: app.textFields["native.purchases.check.price"], in: app)
        let line = text("3 days of your life", in: app)
        lifeReveal(line, in: app, inSheet: true)
        XCTAssertTrue(line.waitForExistence(timeout: shellTimeout))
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

    func testTheRecordDetailAsksTheQuestionOnlyAboveOneDay() {
        let app = launch(payRate: true, rate: "1")
        let unit = app.descendants(matching: .any)["shell.unitSwitch"]
        select(unit, life: true)
        XCTAssertTrue(waitForShell(unit, property: "value", equals: "Time"))
        app.shellRootControl(.transactions).tap()
        let small = row(".*[^0-9.](1?[0-9]|2[0-3])(\\.[0-9])? hours.*", in: app)
        lifeReveal(small, in: app)
        XCTAssertTrue(small.waitForExistence(timeout: shellTimeout))
        small.tap()
        let amount = app.descendants(matching: .any)["native.transaction.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        let question = app.descendants(matching: .any)["native.transaction.reflection"]
        XCTAssertFalse(question.exists)
        leavePushedDetail(app)
        let large = row(".*[0-9] days.*", in: app)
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
        let unit = app.descendants(matching: .any)["shell.unitSwitch"]
        attach("Overview, money, dark", app)
        select(unit, life: true)
        XCTAssertTrue(waitForShell(unit, property: "value", equals: "Time"))
        let card = app.buttons["summary.difference"]
        XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(card.label.contains("of your life"), card.label)
        attach("Overview, life time, dark", app)
        app.shellRootControl(.transactions).tap()
        XCTAssertTrue(timeRows(app).firstMatch.waitForExistence(timeout: shellTimeout))
        attach("Transactions, life time, dark", app)
    }

    func testHideAmountsHidesEachLifeTimeValue() {
        let app = launch(payRate: true)
        let unit = app.descendants(matching: .any)["shell.unitSwitch"]
        select(unit, life: true)
        XCTAssertTrue(waitForShell(unit, property: "value", equals: "Time"))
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
        let time = NSPredicate(format: "label MATCHES %@", "^[^A-Za-z]*[0-9] (d|h|min|days|hours)$")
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
