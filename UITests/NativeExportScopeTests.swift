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
        opening.tap(); opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.staticTexts["€500.00"].waitForExistence(timeout: shellTimeout))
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
        XCTAssertTrue(app.staticTexts["€500.00"].waitForExistence(timeout: shellTimeout))
    }
}
