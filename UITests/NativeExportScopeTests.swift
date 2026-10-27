import Foundation
import XCTest

@MainActor
final class NativeExportScopeTests: XCTestCase {
    func testDeselectingAllBooksKeepsScopeSelectionAvailableWithoutDelivery() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Export scope account")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        assertAcceptedOpening(in: app, phase: "After accepted setup")
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let data = app.buttons["native.settings.data"]
        for _ in 0..<8 where !data.isHittable { app.swipeUp() }
        XCTAssertTrue(data.isHittable)
        data.tap()
        let scope = app.switches.firstMatch
        XCTAssertTrue(scope.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(scope.value as? String, "1")
        setShellSwitch(scope, to: "0")
        XCTAssertTrue(waitForShell(scope, property: "value", equals: "0"))
        XCTAssertTrue(scope.isEnabled, "An empty export scope must allow another selection.")
        for identifier in ["native.data.backup.new", "native.data.json.new", "native.data.csv.new"] {
            XCTAssertFalse(app.buttons[identifier].isEnabled)
        }
        let empty = XCTAttachment(screenshot: app.screenshot())
        empty.name = "Empty original export scope remains selectable"
        empty.lifetime = .keepAlways; add(empty)
        guard scope.isEnabled else { return }
        setShellSwitch(scope, to: "1")
        XCTAssertTrue(waitForShell(scope, property: "value", equals: "1"))
        XCTAssertTrue(app.buttons["native.data.backup.new"].isEnabled)
        XCTAssertEqual(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.data.export.resume.")).count,
            0, "Selection changes must not create a pending original file.")
        app.terminate(); app.launchArguments = args; app.launch()
        assertAcceptedOpening(in: app, phase: "After original store relaunch")
    }

    private func assertAcceptedOpening(in app: XCUIApplication, phase: String) {
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        let row = rows.firstMatch
        revealNativeOverview(row, in: app)
        let identity = XCTAttachment(string: row.debugDescription)
        identity.name = "Export original account identity · " + phase
        identity.lifetime = .keepAlways; add(identity)
        let pixels = XCTAttachment(screenshot: app.screenshot())
        pixels.name = "Export original account and opening · " + phase
        pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue(row.label.contains("Export scope account"))
        XCTAssertTrue(row.label.contains("EUR"))
        let amount = #"(?<![\p{L}\p{N}\p{Sc}.,+−-])€500\.00(?![\p{L}\p{N}\p{Sc}.,+−-])"#
        XCTAssertNotNil(
            row.label.range(of: amount, options: .regularExpression),
            "The accepted positive EUR500 opening balance must survive export selection.")
        XCTAssertTrue(row.staticTexts["€500.00"].waitForExistence(timeout: shellTimeout))
    }
}
