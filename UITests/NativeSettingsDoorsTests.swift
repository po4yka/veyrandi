import XCTest

@MainActor
final class NativeSettingsDoorsTests: XCTestCase {
    func testSettingsShowNoEmptyDoorAndEveryPageCloses() async {
        let app = launchPreparedShell(NativeTestBook(currency: "EUR").account("Doors account"), ShellLaunch.english)
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        XCTAssertTrue(app.shellElement("native.settings.form").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.settings.reviews"].exists, "Nothing waits, so no Unfinished changes.")
        XCTAssertFalse(app.buttons["native.settings.access"].exists, "Nothing is offered, so no Purchases row.")

        let delete = app.buttons["native.data.delete.open"]
        for _ in 0..<8 { guard !delete.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(delete.waitForExistence(timeout: shellTimeout))
        let about = app.buttons["native.settings.about"]
        XCTAssertLessThan(about.frame.maxY, delete.frame.minY, "Delete local space stands after the daily rows.")

        for page in ["about", "diagnostics", "whatsNew", "guides", "localBooks", "connections"] {
            openSettingsPage(page, in: app)
            XCTAssertTrue(
                app.shellElement("shell.sheet.close").waitForExistence(timeout: shellTimeout), "\(page) has Close.")
            XCTAssertEqual(
                app.buttons.matching(identifier: "shell.sheet.close").count, 1, "\(page) has one Close.")
            returnToSettingsRoot(in: app)
        }
        closeShellSheet(in: app)
    }
}
