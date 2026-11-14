import XCTest

@MainActor
final class NativeSelectionTests: XCTestCase {
    func testSelectedRecordsAreReviewedAndTrashedAsOneGroup() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Selection source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let setup = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(setup, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); setup.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        for amount in ["12.50", "20.00"] {
            app.shellElement("shell.toolbar.add").tap()
            app.shellElement("native.entry.manual").tap()
            app.shellElement("native.entry.account").tap(); app.buttons["Selection source · EUR"].tap()
            let field = app.textFields["native.entry.amount"]
            XCTAssertTrue(field.waitForExistence(timeout: shellTimeout)); field.tap(); field.typeText(amount)
            let inputDone = app.buttons["native.entry.inputDone"]
            XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
            inputDone.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
            let save = app.buttons["native.entry.save"]
            let ready = await waitForNativeAction(save, in: app)
            XCTAssertTrue(ready); save.tap()
            XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
            app.buttons["native.entry.done"].tap()
            XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        }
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
        // The shown month has no records left.
        let empty = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "No records in")).firstMatch
        XCTAssertTrue(empty.waitForExistence(timeout: shellTimeout))
        chooseRootMoreItem("shell.more.trash", in: app)
        let groups = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.trash.group."))
        XCTAssertEqual(groups.count, 1)
    }
}
