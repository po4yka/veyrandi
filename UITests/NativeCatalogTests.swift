import XCTest

@MainActor
final class NativeCatalogTests: XCTestCase {
    func testCategoriesAndTagsAreReachableFromSettings() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Catalog cash")
        app.textFields["native.setup.opening"].tap()
        app.textFields["native.setup.opening"].typeText("100")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let catalogs = app.buttons["native.settings.catalog"]
        XCTAssertTrue(catalogs.waitForExistence(timeout: shellTimeout))
        guard catalogs.exists else { return }
        catalogs.tap()
        XCTAssertTrue(app.buttons["native.catalog.category.new"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.catalog.tag.new"].exists)
    }
}
