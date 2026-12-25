import XCTest

@MainActor
final class NativeSetupKeyboardTests: XCTestCase {
    func testTheBalanceFieldStaysAboveTheDockedActionWhileTheNameIsFocused() async {
        let app = launchPreparedShell(.shellFixture, ShellLaunch.english)
        let add = app.buttons["native.accounts.add"]
        revealNativeOverview(add, in: app)
        add.tap()
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        let opening = app.textFields["native.setup.opening"]
        guard await focusName(in: app, keepsAbove: opening, name: "Another account") else { return }
        opening.tap()
        opening.typeText("500")
        XCTAssertTrue(waitForValue("500", of: opening))
    }

    func testTheFocusedNameStaysAboveTheDockedActionAtTheLargestTextSize() async {
        let app = launchPreparedShell(.shellFixture, ShellLaunch.english + ShellLaunch.largestText)
        let add = app.buttons["native.accounts.add"]
        revealNativeOverview(add, in: app)
        add.tap()
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        let account = app.textFields["native.setup.account"]
        _ = await focusName(in: app, keepsAbove: account, name: "Another account at the largest text")
    }

    func testTheFieldsOfTheFirstSetupStayAboveTheKeyboard() async {
        await firstSetup(ShellLaunch.english, name: "First setup")
    }

    func testTheFieldsOfTheFirstSetupStayAboveTheKeyboardAtTheLargestTextSize() async {
        await firstSetup(ShellLaunch.english + ShellLaunch.largestText, name: "First setup at the largest text")
    }

    private func firstSetup(_ arguments: [String], name: String) async {
        let app = launchShell(arguments + ["-native-test-store", UUID().uuidString])
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        let account = app.textFields["native.setup.account"]
        revealSetup(account, in: app)
        nameSetupAccount("Keyboard name", in: app)
        guard await staysClear(account, in: app, action: "native.setup.continue", name: "\(name) account") else {
            return
        }
        guard await openSetupBalance(in: app) else { return }
        let opening = app.textFields["native.setup.opening"]
        guard focusTextField(opening, in: app) else { return }
        opening.typeText("500")
        XCTAssertTrue(waitForValue("500", of: opening))
        _ = await staysClear(opening, in: app, action: "native.setup.save", name: "\(name) balance")
    }

    private func focusName(in app: XCUIApplication, keepsAbove field: XCUIElement, name: String) async -> Bool {
        let account = app.textFields["native.setup.account"]
        account.tap()
        guard waitForNativeKeyboard(in: app) else { return false }
        account.typeText("Keyboard name")
        XCTAssertTrue(waitForValue("Keyboard name", of: account))
        return await staysClear(field, in: app, action: "native.setup.save", name: name)
    }

    private func staysClear(
        _ field: XCUIElement, in app: XCUIApplication, action: String, name: String
    ) async -> Bool {
        guard waitForNativeKeyboard(in: app) else { return false }
        let save = app.buttons[action]
        let reason = app.descendants(matching: .any)["\(action).reason"]
        let keyboard = app.keyboards.firstMatch
        let settled = SettledFrame()
        let clear = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                let top = min(reason.exists ? reason.frame.minY : save.frame.minY, keyboard.frame.minY)
                guard field.exists, save.exists, !field.frame.isEmpty, field.frame.maxY <= top else { return false }
                return settled.repeats(field.frame)
            }
        }
        let result = await XCTWaiter.fulfillment(
            of: [XCTNSPredicateExpectation(predicate: clear, object: nil)], timeout: shellTimeout)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "\(name) with the keyboard"
        screen.lifetime = .keepAlways
        add(screen)
        XCTAssertEqual(
            result, .completed,
            "\(field.identifier) must stay above the action and the keyboard: \(field.frame), \(save.frame).")
        return result == .completed
    }
}
