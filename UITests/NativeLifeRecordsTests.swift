import XCTest

/// Jobs, habits, and owned items on the example store: a correction recalculates the estimate, overlap is refused, and
/// each record is the same after a relaunch.
@MainActor
final class NativeLifeRecordsTests: XCTestCase {
    private func open(_ app: XCUIApplication) {
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
    }

    private func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        open(app)
    }

    /// Scrolls first: the list is lazy, so a row below the visible part does not exist until then.
    private func tapListed(_ element: XCUIElement, in app: XCUIApplication) {
        lifeReveal(element, in: app)
        lifeTap(element, in: app)
    }

    private func waitListed(
        _ element: XCUIElement, contains text: String, _ message: String, in app: XCUIApplication
    ) {
        lifeReveal(element, in: app)
        lifeWaitLabel(element, contains: text, message)
    }

    func testJobShiftCorrectionRefusesOverlapAndSurvivesRelaunch() {
        let app = launchLifeExample()
        open(app)
        tapListed(app.buttons["native.life.new.job"], in: app)
        lifeType("Synthetic cafe", into: app.textFields["native.life.job.name"], in: app)
        lifeTap(app.buttons["native.life.job.save"], in: app)
        let row = lifeRow("native.life.job.row.", containing: "Synthetic cafe", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "The new job must show in Life tools.")
        tapListed(row, in: app)

        tapListed(app.buttons["native.life.job.terms.add"], in: app)
        lifeType("10", into: app.textFields["native.life.terms.amount"], in: app, inSheet: true)
        lifeType("10", into: app.textFields["native.life.terms.deduction"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.terms.save"], in: app, inSheet: true)

        tapListed(app.buttons["native.life.job.shift.add"], in: app)
        lifeTap(app.buttons["native.life.shift.save"], in: app, inSheet: true)
        let net = app.shellElement("native.life.job.net")
        waitListed(net, contains: "72.00", "Eight hours at 10 less 10 percent must estimate 72.", in: app)
        waitListed(app.shellElement("native.life.job.received"), contains: "0.00", "Shifts receive nothing.", in: app)

        tapListed(app.buttons["native.life.job.shift.add"], in: app)
        lifeTap(app.buttons["native.life.shift.save"], in: app, inSheet: true)
        lifeWaitLabel(
            app.shellElement("native.life.form.error"), contains: "overlaps",
            "A shift over another shift must be refused.")
        lifeRetain("Overlap refused", in: app)
        app.navigationBars.buttons["Cancel"].tap()

        tapListed(app.buttons["native.life.job.shift.row"].firstMatch, in: app)
        lifeType("60", into: app.textFields["native.life.shift.break"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.shift.save"], in: app, inSheet: true)
        waitListed(net, contains: "63.00", "A one hour break must lower the estimate to 63.", in: app)
        lifeRetain("Corrected shift", in: app)

        relaunch(app)
        tapListed(lifeRow("native.life.job.row.", containing: "Synthetic cafe", in: app), in: app)
        waitListed(
            app.shellElement("native.life.job.net"), contains: "63.00", "The correction must survive a relaunch.",
            in: app)
        tapListed(app.buttons["native.life.job.shift.row"].firstMatch, in: app)
        XCTAssertTrue(
            app.staticTexts["native.life.shift.earlier"].waitForExistence(timeout: shellTimeout),
            "The replaced values must stay readable.")
    }

    func testHabitCorrectionRecalculatesAndSurvivesRelaunch() {
        let app = launchLifeExample()
        open(app)
        tapListed(app.buttons["native.life.new.habit"], in: app)
        lifeType("Synthetic coffee", into: app.textFields["native.life.habit.name"], in: app, inSheet: true)
        lifeType("5", into: app.textFields["native.life.habit.baseline"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.habit.save"], in: app, inSheet: true)
        tapListed(lifeRow("native.life.habit.row.", containing: "Synthetic coffee", in: app), in: app)

        func state(_ title: String) {
            tapListed(
                app.buttons.matching(
                    NSPredicate(format: "identifier BEGINSWITH %@", "native.life.habit.slot.")
                ).firstMatch,
                in: app)
            lifeTap(app.buttons[title], in: app, inSheet: true)
            lifeTap(app.buttons["native.life.outcome.save"], in: app, inSheet: true)
        }

        state("Avoided")
        let cost = app.shellElement("native.life.habit.cost")
        waitListed(cost, contains: "5.00", "One avoided slot at baseline 5 must estimate 5.", in: app)
        waitListed(
            app.shellElement("native.life.habit.streak"), contains: "1", "The streak must count the slot.", in: app)

        state("Consumed")
        waitListed(cost, contains: "0.00", "A correction to consumed must remove the estimate.", in: app)
        waitListed(
            app.shellElement("native.life.habit.consumed"), contains: "1", "The slot must count as consumed.", in: app)
        lifeRetain("Corrected habit slot", in: app)

        relaunch(app)
        tapListed(lifeRow("native.life.habit.row.", containing: "Synthetic coffee", in: app), in: app)
        waitListed(
            app.shellElement("native.life.habit.consumed"), contains: "1", "The correction must survive a relaunch.",
            in: app)
    }

    func testOwnedItemKeepsWarrantyDatesAfterRelaunch() {
        let app = launchLifeExample()
        open(app)
        tapListed(app.buttons["native.life.new.item"], in: app)
        lifeType("Synthetic kettle", into: app.textFields["native.life.item.name"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.item.save"], in: app, inSheet: true)
        tapListed(lifeRow("native.life.item.row.", containing: "Synthetic kettle", in: app), in: app)
        let status = app.shellElement("native.life.item.warranty.status")
        waitListed(status, contains: "not stated", "Missing terms must stay unresolved.", in: app)

        tapListed(app.buttons["native.life.item.warranty.edit"], in: app)
        lifeType("Store terms", into: app.textFields["native.life.warranty.conditions"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.warranty.save"], in: app, inSheet: true)
        waitListed(status, contains: "days left", "A stated end must show the days left.", in: app)
        lifeRetain("Warranty dates", in: app)

        relaunch(app)
        tapListed(lifeRow("native.life.item.row.", containing: "Synthetic kettle", in: app), in: app)
        waitListed(
            app.shellElement("native.life.item.warranty.status"), contains: "days left",
            "The terms must survive a relaunch.", in: app)
    }
}
