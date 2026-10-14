import XCTest

@MainActor
final class NativeCapitalTests: XCTestCase {
    func testCapitalAccountCorrectionSurvivesRelaunch() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(arguments)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Capital source")
        app.textFields["native.setup.opening"].tap(); app.textFields["native.setup.opening"].typeText("500")
        let save = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(setupReady); save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellRootControl(.capital).tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        guard app.shellElement("native.accounts").exists else { return }
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        XCTAssertTrue(app.buttons["native.account.edit"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.account.edit"].tap()
        let opening = app.textFields["native.accountCorrection.opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: shellTimeout))
        opening.tap(); opening.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); selectAll.tap()
        opening.typeText("450.25")
        let inputDone = app.buttons["native.accountCorrection.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(opening.value as? String, "450.25")
        let correct = app.buttons["native.accountCorrection.save"]
        let ready = await waitForNativeAction(correct, in: app)
        XCTAssertTrue(ready); correct.tap()
        XCTAssertTrue(app.shellElement("native.accountCorrection.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.accountCorrection.done"].tap()
        app.terminate(); app.launchArguments = arguments; app.launch()
        app.shellRootControl(.capital).tap()
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("450.25"))
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Native Capital accepted opening correction EN"; capture.lifetime = .keepAlways; add(capture)
    }
}
