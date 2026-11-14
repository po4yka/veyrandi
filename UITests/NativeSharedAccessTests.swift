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

    /// A Viewer reads every root and a record, and no control that starts a change shows.
    func testViewerSeesNoControlThatChangesTheBook() async {
        let store = ["-native-test-store", UUID().uuidString]
        let first = launchShell(ShellLaunch.english + store)
        await createAccount(first)
        await createExpense("60", in: first)
        first.terminate()

        let app = launchShell(ShellLaunch.english + store + ["-native-test-shared-viewer"])
        XCTAssertTrue(app.shellElement("native.access.banner").waitForExistence(timeout: shellTimeout))
        for root in ShellRoot.allCases {
            app.shellRootControl(root).tap()
            XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
            XCTAssertFalse(app.shellElement("shell.toolbar.add").exists, "Add shows on \(root)")
        }
        app.shellRootControl(.planning).tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(rootMoreItemExists("native.budget.new", root: .planning, in: app))
        app.shellRootControl(.capital).tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(rootMoreItemExists("native.debt.new", root: .capital, in: app))

        openFirstRecord(app)
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "60")).firstMatch
                .waitForExistence(timeout: shellTimeout))
        for control in [
            "native.transaction.edit", "native.transaction.more", "native.attachment.addPhoto",
            "native.transaction.metadata",
        ] {
            XCTAssertFalse(app.buttons[control].exists, "\(control) shows for a Viewer")
        }
        let record = XCTAttachment(screenshot: app.screenshot())
        record.name = "Record page of a Viewer"
        record.lifetime = .keepAlways
        add(record)
    }

    /// The synthetic iCloud reports a new role, then a removal. The real sync check records each change, the banner
    /// states it until OK, and the change controls follow the role.
    func testAccessChangesShowTheirStatesAndControls() async {
        let store = ["-native-test-store", UUID().uuidString]
        let first = launchShell(ShellLaunch.english + store)
        await createAccount(first)
        first.terminate()
        let shared = ShellLaunch.english + store + ["-native-test-shared-viewer"]

        let viewer = launchShell(shared)
        XCTAssertTrue(viewer.staticTexts["View only. Ask the owner for edit access."].waitForExistence(timeout: 20))
        XCTAssertFalse(viewer.shellElement("shell.toolbar.add").exists)
        viewer.terminate()

        let editor = launchShell(shared + ["-native-test-shared-now", "editor"])
        XCTAssertTrue(editor.staticTexts["Your role is now Editor."].waitForExistence(timeout: 20))
        XCTAssertTrue(editor.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        attach(editor, "Role changed to Editor")
        editor.buttons["native.access.acknowledge"].tap()
        XCTAssertTrue(editor.shellElement("native.access.banner").waitForNonExistence(timeout: shellTimeout))
        editor.terminate()

        let demoted = launchShell(shared + ["-native-test-shared-now", "viewer"])
        XCTAssertTrue(demoted.staticTexts["Your role is now Viewer."].waitForExistence(timeout: 20))
        XCTAssertTrue(demoted.shellElement("shell.toolbar.add").waitForNonExistence(timeout: shellTimeout))
        demoted.buttons["native.access.acknowledge"].tap()
        XCTAssertTrue(
            demoted.staticTexts["View only. Ask the owner for edit access."].waitForExistence(timeout: shellTimeout))
        demoted.terminate()

        let removed = launchShell(shared + ["-native-test-shared-now", "removed"])
        let ended = removed.staticTexts.containing(
            NSPredicate(format: "label BEGINSWITH %@", "You no longer have access")
        ).firstMatch
        XCTAssertTrue(ended.waitForExistence(timeout: 20))
        XCTAssertFalse(removed.shellElement("shell.toolbar.add").exists)
        attach(removed, "Access removed")
        removed.buttons["native.access.acknowledge"].tap()
        // The removal stays stated after OK, because this copy no longer updates.
        XCTAssertTrue(ended.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(removed.buttons["native.access.acknowledge"].exists)
    }

    // MARK: - Steps

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func openFirstRecord(_ app: XCUIApplication) {
        app.shellRootControl(.transactions).tap()
        let row = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", "native\\.transaction\\.[0-9A-F-]+")
        )
        .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
    }

    private func createAccount(_ app: XCUIApplication) async {
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Shared source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    private func createExpense(_ value: String, in app: XCUIApplication) async {
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.buttons["native.entry.manual"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.manual"].tap()
        app.shellElement("native.entry.account").tap()
        app.buttons["Shared source · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText(value)
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let save = app.shellElement("native.entry.save")
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        let done = app.buttons["native.entry.done"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        done.tap()
    }
}
