import XCTest

@MainActor
final class NativeWorkComparisonSpaceTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testAnEmptySpaceGroupsBothRowsAndAMissingCostOpensTheInputs() async {
        let store = UUID().uuidString
        let app = launchPreparedShell(.shellFixture, store: store, ShellLaunch.english + ShellLaunch.fullOverview)
        await createSpace(in: app)
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons["native.planning.workComparison"]
        reveal(row, in: app)
        XCTAssertTrue(app.shellElement("shell.empty.planning").exists, "The empty state heads the group.")
        XCTAssertTrue(app.buttons["native.purchases.open"].exists, "Purchase decisions shares the group.")
        XCTAssertTrue(row.label.contains("Choose a cost"), row.label)
        attach("Empty space with both rows", app: app)

        setAmountsHidden(true, in: app)
        shellTabButton(.planning, in: app).tap()
        reveal(row, in: app)
        XCTAssertTrue(row.label.contains("Amounts are hidden"), row.label)
        setAmountsHidden(false, in: app)
        shellTabButton(.planning, in: app).tap()
        reveal(row, in: app)

        row.tap()
        XCTAssertTrue(app.staticTexts["Uses your own jobs and pay"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Choose a cost"].exists)
        let setup = app.buttons["native.overview.insight.setup"]
        reveal(setup, in: app)
        attach("Comparison page with a missing cost", app: app)
        setup.tap()
        XCTAssertTrue(app.shellElement("native.overview.insight.editor").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.overview.insight.save"].exists)
        let own = app.shellElement("native.overview.insight.editor").staticTexts["Uses your own jobs and pay"]
        reveal(own, in: app)
        attach("Inputs sheet of a shared space", app: app)
        app.terminate()

        let viewer = launchShell(ShellLaunch.english + ["-native-test-store", store, "-native-test-shared-viewer"])
        XCTAssertTrue(viewer.shellElement("native.access.banner").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: viewer).tap()
        let entry = viewer.buttons["native.planning.workComparison"]
        reveal(entry, in: viewer)
        entry.tap()
        let edit = viewer.buttons["native.overview.insight.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        edit.tap()
        XCTAssertTrue(
            viewer.staticTexts["Read-only space. Ask the owner for access to edit comparison inputs."]
                .waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(viewer.buttons["native.overview.insight.save"].exists, "A Viewer cannot save the inputs.")
        attach("Inputs sheet of a Viewer", app: viewer)
    }

    private func createSpace(in app: XCUIApplication) async {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let new = app.buttons["native.settings.space.new"]
        XCTAssertTrue(new.waitForExistence(timeout: shellTimeout))
        new.tap()
        let name = app.textFields["native.space.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.typeText("Synthetic home")
        app.buttons["native.space.save"].tap()
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout * 2))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let field = app.textFields["native.setup.account"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout)); field.tap(); field.typeText("Home cash")
        guard await typeSetupOpening("10", in: app) else { return }
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
    }

    private func setAmountsHidden(_ hidden: Bool, in app: XCUIApplication) {
        shellTabButton(.overview, in: app).tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: hidden ? "1" : "0")
        app.buttons["shell.sheet.close"].tap()
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        _ = element.waitForExistence(timeout: shellTimeout)
        for _ in 0..<8 {
            guard !(element.exists && element.isHittable) else { break }
            app.swipeUp()
            _ = element.waitForExistence(timeout: 1)
        }
        for _ in 0..<12 {
            guard !(element.exists && element.isHittable) else { break }
            app.swipeDown()
            _ = element.waitForExistence(timeout: 1)
        }
        XCTAssertTrue(element.exists && element.isHittable, element.identifier)
    }

    private func attach(_ name: String, app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
