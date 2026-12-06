import XCTest

@MainActor
final class NativeLifeTimeMoneyValuesTests: XCTestCase {
    private let lifeTime = NSPredicate(format: "label MATCHES %@", ".*[0-9] (minutes?|hours?|days?)\\b.*")

    func testOwedDebtIsInTimeAndItsRepaymentReviewKeepsMoney() async {
        let book = NativeTestBook(currency: "EUR").account("Debt source", opening: "500")
            .debt("Car loan", principal: "9600")
        let app = launchPreparedShell(book, ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        selectUnit("time", in: app)
        shellTabButton(.capital, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        let remaining = app.shellElement("native.debt.remaining")
        lifeReveal(remaining, in: app)
        XCTAssertTrue(remaining.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(remaining.label.contains("20 days"), "9,600 at 20 an hour is 20 days: \(remaining.label)")
        XCTAssertFalse(remaining.label.contains("€"), remaining.label)
        attach("Owed debt in the life-time unit", app)

        let repay = app.buttons["native.debt.repay"]
        lifeReveal(repay, in: app)
        repay.tap()
        app.shellElement("native.debt.payment.account").tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Debt source")).firstMatch.tap()
        let amount = app.textFields["native.debt.payment.principal"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        amount.typeText("300")
        let review = app.buttons["native.debt.payment.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        review.tap()
        for (id, money) in [
            ("native.debt.payment.review.remaining", "€9,300.00"), ("native.debt.payment.review.cash", "€200.00"),
        ] {
            let element = app.shellElement(id)
            lifeReveal(element, in: app, inSheet: true)
            XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), id)
            XCTAssertTrue(element.label.contains(money), element.label)
            XCTAssertFalse(lifeTime.evaluate(with: element), element.label)
        }
        attach("Repayment review in the life-time unit", app)
    }

    private func selectUnit(_ unit: String, in app: XCUIApplication) {
        let control = app.buttons["shell.unitSwitch.\(unit)"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        control.tap()
        XCTAssertTrue(control.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
    }

    private func attach(_ name: String, _ app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
