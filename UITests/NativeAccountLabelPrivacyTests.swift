import XCTest

@MainActor
final class NativeAccountLabelPrivacyTests: XCTestCase {
    func testHiddenSameCurrencyEntryChoicesKeepDistinctAccountsAndOriginalSelection() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(app, name: "Salary EUR900 more", opening: "500")
        let addAccount = app.buttons["native.accounts.add"]
        revealNativeOverview(addAccount, in: app)
        addAccount.tap()
        await createAccount(app, name: "Refund EUR100 less", opening: "100")
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hide = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(hide.waitForExistence(timeout: shellTimeout))
        setShellSwitch(hide, to: "1")
        XCTAssertTrue(waitForShell(hide, property: "value", equals: "1"))
        app.buttons["shell.sheet.close"].tap()
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        XCTAssertTrue(app.buttons["Account 1 · EUR"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["Account 2 · EUR"].exists)
        XCTAssertFalse(app.buttons["Salary EUR900 more · EUR"].exists)
        XCTAssertFalse(app.buttons["Refund EUR100 less · EUR"].exists)
        let choices = XCTAttachment(screenshot: app.screenshot())
        choices.name = "Hidden two accepted EUR account choices retain distinct full-book ordinals"
        choices.lifetime = .keepAlways
        add(choices)
        app.buttons["Account 2 · EUR"].tap()
        let selected = account.label + " " + (account.value as? String ?? "")
        XCTAssertTrue(selected.contains("Account 2 · EUR"))
        XCTAssertFalse(selected.contains("Refund"))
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
        XCTAssertTrue(app.buttons["Account 1 · EUR"].waitForExistence(timeout: shellTimeout))
        app.buttons["Account 1 · EUR"].tap()
        XCTAssertTrue((destination.label + " " + (destination.value as? String ?? "")).contains("Account 1 · EUR"))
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

    private func createAccount(_ app: XCUIApplication, name: String, opening: String) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let field = app.textFields["native.setup.account"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText(name)
        let amount = app.textFields["native.setup.opening"]
        amount.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        amount.typeText(opening)
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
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
