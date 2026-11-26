import XCTest

@MainActor
final class NativeSelectionTests: XCTestCase {
    func testSelectedRecordsAreReviewedAndTrashedAsOneGroup() async {
        let book = NativeTestBook(currency: "EUR").account("Selection source", opening: "500").expense("12.50")
            .expense("20.00")
        let app = launchPreparedShell(book, ShellLaunch.english)
        app.shellRootControl(.transactions).tap()
        let select = revealRootMoreItem("native.transactions.select", in: app)
        XCTAssertTrue(select.waitForExistence(timeout: shellTimeout))
        guard select.exists else { return }
        select.tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertEqual(rows.count, 2)
        for index in 0..<2 {
            let row = rows.element(boundBy: index)
            XCTAssertTrue(revealLazyRow(row, in: app)); row.tap()
        }
        app.buttons["native.transactions.trashSelection"].tap()
        let confirmation = app.buttons["native.records.confirm"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: shellTimeout))
        let reviewed = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.records.review."))
        XCTAssertEqual(reviewed.count, 2)
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Selected records retained review EN"; capture.lifetime = .keepAlways; add(capture)
        confirmation.tap()
        let empty = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "No records in")).firstMatch
        XCTAssertTrue(empty.waitForExistence(timeout: shellTimeout))
        chooseRootMoreItem("shell.more.trash", in: app)
        let groups = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.trash.group."))
        XCTAssertEqual(groups.count, 1)
    }
}
