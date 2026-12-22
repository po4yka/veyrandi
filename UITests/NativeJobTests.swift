import XCTest

@MainActor
final class NativeJobTests: XCTestCase {
    private func open(_ app: XCUIApplication) {
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
    }

    private func addJob(_ name: String, in app: XCUIApplication) {
        let add = app.buttons["native.life.new.job"]
        lifeReveal(add, in: app)
        lifeTap(add, in: app)
        lifeType(name, into: app.textFields["native.life.job.name"], in: app)
        lifeTap(app.buttons["native.life.job.save"], in: app)
        let row = lifeRow("native.life.job.row.", containing: name, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "\(name) must show in Life tools.")
    }

    private func isAbove(_ first: String, _ second: String, in app: XCUIApplication) -> Bool {
        let upper = lifeRow("native.life.job.row.", containing: first, in: app)
        let lower = lifeRow("native.life.job.row.", containing: second, in: app)
        guard upper.waitForExistence(timeout: shellTimeout), lower.waitForExistence(timeout: shellTimeout) else {
            return false
        }
        return upper.frame.minY < lower.frame.minY
    }

    func testJobOrderChosenInLifeToolsSurvivesRelaunch() {
        let app = launchLifeExample()
        open(app)
        addJob("Order first job", in: app)
        addJob("Order second job", in: app)
        XCTAssertTrue(isAbove("Order first job", "Order second job", in: app), "A new job goes to the end.")

        let second = lifeRow("native.life.job.row.", containing: "Order second job", in: app)
        lifeReveal(second, in: app)
        second.swipeRight()
        let moveUp = app.buttons["native.life.job.moveUp"]
        XCTAssertTrue(moveUp.waitForExistence(timeout: shellTimeout), "A job below another offers Move up.")
        moveUp.tap()
        XCTAssertTrue(isAbove("Order second job", "Order first job", in: app), "Move up must change the order.")

        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        open(app)
        XCTAssertTrue(isAbove("Order second job", "Order first job", in: app), "The order must survive a relaunch.")
    }

    func testMonthRowComparesEstimateWithReceivedPay() {
        let app = launchLifeExample()
        open(app)
        addJob("Month cafe", in: app)
        let row = lifeRow("native.life.job.row.", containing: "Month cafe", in: app)
        lifeReveal(row, in: app)
        lifeTap(row, in: app)

        let addTerms = app.buttons["native.life.job.terms.add"]
        lifeReveal(addTerms, in: app)
        lifeTap(addTerms, in: app)
        lifeType("10", into: app.textFields["native.life.terms.amount"], in: app, inSheet: true)
        lifeType("10", into: app.textFields["native.life.terms.deduction"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.terms.save"], in: app, inSheet: true)

        let addShift = app.buttons["native.life.job.shift.add"]
        lifeReveal(addShift, in: app)
        lifeTap(addShift, in: app)
        lifeTap(app.buttons["native.life.shift.save"], in: app, inSheet: true)

        let estimate = app.shellElement("native.life.job.month.estimate")
        lifeReveal(estimate, in: app)
        lifeWaitLabel(estimate, contains: "72.00", "Eight hours at 10 less 10 percent must estimate 72.")
        lifeWaitLabel(
            app.shellElement("native.life.job.month.received"), contains: "0.00", "A shift alone receives nothing.")
        lifeWaitLabel(
            app.shellElement("native.life.job.month.difference"), contains: "72.00",
            "Received minus the estimate must show the gap.")
    }
}
