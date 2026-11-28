import XCTest

@MainActor
final class NativeSetupKeyboardTests: XCTestCase {
    func testTheBalanceFieldStaysAboveTheDockedActionWhileTheNameIsFocused() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        let opening = app.textFields["native.setup.opening"]
        guard await focusName(in: app, keepsAbove: opening, name: "Default text") else { return }
        opening.tap()
        opening.typeText("500")
        XCTAssertTrue(waitForValue("500", of: opening))
    }

    func testTheFocusedNameStaysAboveTheDockedActionAtTheLargestTextSize() async {
        let app = launchShell(
            ShellLaunch.english + ShellLaunch.largestText + ["-native-test-store", UUID().uuidString])
        let account = app.textFields["native.setup.account"]
        _ = await focusName(in: app, keepsAbove: account, name: "Largest text")
    }

    private func focusName(in app: XCUIApplication, keepsAbove field: XCUIElement, name: String) async -> Bool {
        guard await chooseSetupCurrency("EUR", in: app) else { return false }
        let account = app.textFields["native.setup.account"]
        account.tap()
        guard waitForNativeKeyboard(in: app) else { return false }
        account.typeText("Keyboard name")
        XCTAssertTrue(waitForValue("Keyboard name", of: account))
        let save = app.buttons["native.setup.save"]
        let reason = app.descendants(matching: .any)["native.setup.save.reason"]
        let settled = SettledFrame()
        let clear = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                let top = reason.exists ? reason.frame.minY : save.frame.minY
                guard field.exists, save.exists, !field.frame.isEmpty, field.frame.maxY <= top else { return false }
                return settled.repeats(field.frame)
            }
        }
        let result = await XCTWaiter.fulfillment(
            of: [XCTNSPredicateExpectation(predicate: clear, object: nil)], timeout: shellTimeout)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "\(name) setup form with the keyboard"
        screen.lifetime = .keepAlways
        add(screen)
        XCTAssertEqual(
            result, .completed,
            "\(field.identifier) must stay above the docked action: field \(field.frame), action \(save.frame).")
        return result == .completed
    }
}

@MainActor
private final class SettledFrame {
    private var last: CGRect?

    func repeats(_ frame: CGRect) -> Bool {
        defer { last = frame }
        return last == frame
    }
}
