import XCTest

@MainActor
final class NativeAccountLabelPrivacyTests: XCTestCase {
    private static let longName = "Joint savings account for the summer house and family holidays"

    func testAddOpensWhenItsOnlyAccountHasALongName() {
        let book = NativeTestBook(currency: "EUR").account(Self.longName, opening: "500")
        let app = launchPreparedShell(book, ShellLaunch.english)
        app.shellElement("shell.toolbar.add").tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout), "Add must open with a long account name.")
        XCTAssertTrue(account.label.contains(Self.longName + " · EUR"), account.label)
        app.typeText("12")
        XCTAssertTrue(waitForShell(app.textFields["native.entry.amount"], property: "value", equals: "12"))
    }

    func testTheAccountMenuKeepsTheCurrencyOfALongName() {
        let book = NativeTestBook(currency: "EUR").account(Self.longName, opening: "500")
            .account("Cash", opening: "10")
        let app = launchPreparedShell(book, ShellLaunch.english)
        app.shellElement("shell.toolbar.add").tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        let choice = app.buttons["Joint savings account for th…and family holidays · EUR"]
        XCTAssertTrue(choice.waitForExistence(timeout: shellTimeout), "The menu must show the currency.")
        let choices = XCTAttachment(screenshot: app.screenshot())
        choices.name = "Account choices with a long name"
        choices.lifetime = .keepAlways
        add(choices)
        choice.tap()
        XCTAssertTrue(choice.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains(Self.longName + " · EUR"), account.label)
    }

    func testHiddenSameCurrencyEntryChoicesKeepDistinctAccountsAndOriginalSelection() async {
        let book = NativeTestBook(currency: "EUR").account("Salary EUR900 more", opening: "500")
            .account("Refund EUR100 less", opening: "100")
        let app = launchPreparedShell(book, ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hide = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(hide.waitForExistence(timeout: shellTimeout))
        setShellSwitch(hide, to: "1")
        XCTAssertTrue(waitForShell(hide, property: "value", equals: "1"))
        app.buttons["shell.sheet.close"].tap()
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        XCTAssertTrue(app.buttons["Salary EUR••• more · EUR"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["Refund EUR••• less · EUR"].exists)
        XCTAssertFalse(app.buttons["Salary EUR900 more · EUR"].exists)
        XCTAssertFalse(app.buttons["Refund EUR100 less · EUR"].exists)
        let choices = XCTAttachment(screenshot: app.screenshot())
        choices.name = "Hidden two accepted EUR account choices retain distinct full-book ordinals"
        choices.lifetime = .keepAlways
        add(choices)
        app.buttons["Refund EUR••• less · EUR"].tap()
        let selected = account.label + " " + (account.value as? String ?? "")
        XCTAssertTrue(selected.contains("Refund EUR••• less · EUR"))
        XCTAssertFalse(selected.contains("100"))
        let kind = app.shellElement("native.entry.kind")
        let form = app.collectionViews["native.entry.form"]
        let save = app.buttons["native.entry.save"]
        for _ in 0..<8 {
            let viewport = CGRect(
                x: form.frame.minX, y: form.frame.minY, width: form.frame.width,
                height: max(0, save.frame.minY - form.frame.minY))
            if kind.exists && kind.isHittable && viewport.contains(kind.frame) { break }
            if kind.exists && kind.frame.minY < viewport.minY { form.swipeDown() } else { form.swipeUp() }
        }
        XCTAssertTrue(kind.exists && kind.isHittable)
        XCTAssertGreaterThanOrEqual(kind.frame.minY, form.frame.minY)
        XCTAssertLessThan(kind.frame.maxY, save.frame.minY)
        kind.tap()
        let transfer = app.descendants(matching: .any).matching(
            NSPredicate(format: "label == %@", "Transfer")
        ).firstMatch
        XCTAssertTrue(transfer.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(transfer.isHittable)
        transfer.tap()
        let destination = app.shellElement("native.entry.destination")
        reveal(destination, in: app)
        destination.tap()
        XCTAssertTrue(app.buttons["Salary EUR••• more · EUR"].waitForExistence(timeout: shellTimeout))
        app.buttons["Salary EUR••• more · EUR"].tap()
        let chosen = destination.label + " " + (destination.value as? String ?? "")
        XCTAssertTrue(chosen.contains("Salary EUR••• more · EUR"))
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Hidden transfer retains explicit source2 destination1 without names or values"
        capture.lifetime = .keepAlways
        add(capture)
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
        app.buttons["native.entry.cancel"].tap()
        let discard = app.buttons["Discard draft"]
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        discard.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "0")
        app.buttons["shell.sheet.close"].tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        revealNativeOverview(rows.firstMatch, in: app)
        let labels = rows.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(labels.contains { $0.contains("Salary EUR900 more") && $0.contains("€500.00") })
        XCTAssertTrue(labels.contains { $0.contains("Refund EUR100 less") && $0.contains("€100.00") })
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 {
            if element.exists && element.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(element.isHittable)
    }
}
