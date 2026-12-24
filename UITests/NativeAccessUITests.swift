import XCTest

@MainActor
final class NativeAccessUITests: XCTestCase {
    func testSettingsReachesEachPurchaseStateAndRestore() async {
        let app = await launchAcceptedShell(["-native-test-access-fixture", "1"])
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("access", in: app)
        XCTAssertTrue(app.shellElement("native.access.page").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.buttons.matching(identifier: "shell.sheet.close").count, 1)
        for (id, text) in [
            ("active", "Active until"), ("grace", "Payment problem"), ("family", "Shared by your family"),
            ("expired", "Expired"), ("refunded", "Refunded"), ("unverified", "Not verified"),
        ] {
            let row = app.shellElement("native.access.status.test.\(id)")
            XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), id)
            XCTAssertTrue(row.label.contains(text), "\(id): \(row.label)")
        }
        XCTAssertTrue(app.staticTexts["Your records, entries and exports stay available."].exists)
        let restore = app.buttons["native.access.restore"]
        showCoreControl(restore, in: app, searchUpward: false)
        restore.tap()
        XCTAssertTrue(app.staticTexts["Purchases restored."].waitForExistence(timeout: shellTimeout))
    }
}
