import XCTest

@MainActor
final class NativeSharedAccessTests: XCTestCase {
    /// The store relaunches as a Viewer of a shared book. iCloud is synthetic: this test observes the local states
    /// only.
    func testViewerSeesViewOnlyAccessAndCanLeave() async {
        let store = ["-native-test-store", UUID().uuidString]
        let first = launchShell(ShellLaunch.english + store)
        XCTAssertTrue(first.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        first.buttons["EUR"].firstMatch.tap()
        first.buttons["native.setup.continue"].tap()
        let name = first.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Shared source")
        let opening = first.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: first) else { return }
        opening.typeText("500")
        let save = first.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: first, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(first.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        first.terminate()

        let app = launchShell(ShellLaunch.english + store + ["-native-test-shared-viewer"])
        let banner = app.shellElement("native.access.banner")
        XCTAssertTrue(banner.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["View only. Ask the owner for edit access."].exists)
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").isHittable)
        // The banner covers neither the toolbar nor the tab bar.
        XCTAssertTrue(app.tabBars.buttons.element(boundBy: 1).isHittable)
        let root = XCTAttachment(screenshot: app.screenshot())
        root.name = "Viewer banner above the root"
        root.lifetime = .keepAlways
        add(root)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let members = app.buttons["native.settings.members"].firstMatch
        for _ in 0..<5 where !members.exists || !members.isHittable { app.swipeUp() }
        XCTAssertTrue(members.waitForExistence(timeout: shellTimeout))
        members.tap()
        XCTAssertTrue(app.staticTexts["Viewer"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.members.invite"].exists)
        let leave = app.buttons["native.members.leave"].firstMatch
        XCTAssertTrue(leave.waitForExistence(timeout: shellTimeout))
        let page = XCTAttachment(screenshot: app.screenshot())
        page.name = "Members page of a Viewer"
        page.lifetime = .keepAlways
        add(page)
        leave.tap()
        let confirm = app.buttons["Leave"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "You left"))
                .firstMatch.waitForExistence(timeout: shellTimeout))
    }
}
