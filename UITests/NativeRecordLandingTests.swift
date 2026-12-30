import XCTest

@MainActor
final class NativeRecordLandingTests: XCTestCase {
    func testARecordSavedToAnEarlierDayScrollsIntoView() async {
        let today = Date()
        let calendar = Calendar(identifier: .gregorian)
        let dayOfMonth = calendar.component(.day, from: today)
        var book = NativeTestBook.entrySource
        for index in 0..<12 { book = book.expense("\(10 + index).00", note: "Today \(index)") }
        if dayOfMonth > 1 { book = book.expense("5.00", note: "First day", daysAgo: dayOfMonth - 1) }
        let app = launchPreparedShell(book, ShellLaunch.english)
        shellTabButton(.transactions, in: app).tap()
        let records = app.recordRows
        XCTAssertTrue(records.firstMatch.waitForExistence(timeout: shellTimeout))

        app.shellElement("shell.toolbar.add").tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.typeText("77.70")
        app.buttons["native.entry.inputDone"].tap()
        let month = today.formatted(.dateTime.locale(Locale(identifier: "en_US")).month(.wide))
        lifeChooseDay("\(month) 1", picker: 0, title: "New record", in: app)
        let save = app.buttons["native.entry.save"]
        guard await waitForNativeAction(save, in: app) else { return XCTFail("Save must be ready.") }
        save.tap()

        XCTAssertTrue(app.shellElement("native.record.notice").waitForExistence(timeout: shellTimeout))
        let landed = records.matching(NSPredicate(format: "label CONTAINS %@", "77.70")).firstMatch
        XCTAssertTrue(landed.waitForExistence(timeout: shellTimeout))
        let window = app.windows.firstMatch.frame
        let visible = NSPredicate { _, _ in landed.isHittable && window.contains(landed.frame) }
        let scrolled = XCTNSPredicateExpectation(predicate: visible, object: nil)
        await fulfillment(of: [scrolled], timeout: shellTimeout)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Record saved to an earlier day in view"
        screen.lifetime = .keepAlways
        add(screen)
    }

    func testARecordSavedTodaySettlesWithoutMovingTheList() async {
        let book = NativeTestBook.entrySource.expense("12.00", note: "Lunch").expense("4.50", note: "Coffee")
        let app = launchPreparedShell(book, ShellLaunch.english)
        shellTabButton(.transactions, in: app).tap()
        let records = app.recordRows
        XCTAssertTrue(records.firstMatch.waitForExistence(timeout: shellTimeout))
        let title = app.navigationBars.firstMatch.frame

        app.shellElement("shell.toolbar.add").tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.typeText("77.70")
        let save = app.buttons["native.entry.save"]
        guard await waitForNativeAction(save, in: app) else { return XCTFail("Save must be ready.") }
        save.tap()

        let notice = app.shellElement("native.record.notice")
        let savedPage = app.shellElement("native.entry.saved")
        let deadline = Date().addingTimeInterval(shellTimeout)
        var sawSavedPage = false
        while !notice.exists && Date() < deadline { sawSavedPage = sawSavedPage || savedPage.exists }
        XCTAssertTrue(notice.exists)
        XCTAssertFalse(sawSavedPage, "An ordinary save must close the form with no Saved page.")
        let landed = records.matching(NSPredicate(format: "label CONTAINS %@", "77.70")).firstMatch
        XCTAssertTrue(landed.waitForExistence(timeout: shellTimeout))
        let settled = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in landed.isHittable }, object: nil)
        await fulfillment(of: [settled], timeout: shellTimeout)
        XCTAssertTrue(records.matching(NSPredicate(format: "label CONTAINS %@", "Coffee")).firstMatch.isHittable)
        XCTAssertEqual(app.navigationBars.firstMatch.frame, title, "A visible row must not move the list.")
    }
}
