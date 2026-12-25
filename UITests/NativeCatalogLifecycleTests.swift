import XCTest

@MainActor
final class NativeCatalogLifecycleTests: XCTestCase {
    func testCategoryAndTagCreationArchiveAndRestart() async {
        await catalogJourney(arguments: ShellLaunch.english, capture: "Catalog EN normal", archivedLabel: "Archived")
    }

    func testRussianLargestCatalogCreationArchiveAndRestart() async {
        await catalogJourney(
            arguments: ShellLaunch.russian + ShellLaunch.largestText, capture: "Catalog RU largest",
            archivedLabel: "В архиве", darkLabel: "Тёмная")
    }

    private func catalogJourney(
        arguments: [String], capture: String, archivedLabel: String, darkLabel: String? = nil
    ) async {
        let app = await launchAcceptedShell(arguments)
        if let darkLabel {
            openShellSheet(from: "shell.toolbar.avatar", in: app)
            openSettingsPage("appearance", in: app)
            let mode = app.shellElement("native.settings.appearanceMode")
            reveal(mode, in: app); mode.tap()
            app.buttons[darkLabel].firstMatch.tap()
            XCTAssertTrue(waitForShell(mode, property: "value", equals: darkLabel))
            closeShellSheet(in: app)
        }
        openCatalog(app)
        await create("Groceries exact", kind: "category", in: app)
        await create("Work exact", kind: "tag", in: app)
        let tag = app.buttons.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND identifier != %@", "native.catalog.tag.", "native.catalog.tag.new"
            )
        ).firstMatch
        reveal(tag, in: app)
        XCTAssertTrue(tag.label.contains("Work exact"))
        tag.tap()
        let archive = app.buttons["native.catalog.archiveAction"]
        reveal(archive, in: app)
        archive.tap()
        XCTAssertEqual(app.staticTexts["native.catalog.archiveState"].label, archivedLabel)
        await saveEditor(app)
        revealFully(tag, in: app)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = capture; screenshot.lifetime = .keepAlways; add(screenshot)
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openCatalog(app)
        reveal(tag, in: app)
        XCTAssertTrue(tag.label.contains("Work exact"))
        tag.tap()
        XCTAssertTrue(archive.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.staticTexts["native.catalog.archiveState"].label, archivedLabel)
        app.buttons["native.catalog.cancel"].tap()
        XCTAssertTrue(archive.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.catalog.discard"].exists)
        tag.tap()
        XCTAssertTrue(archive.waitForExistence(timeout: shellTimeout))
        archive.tap()
        app.buttons["native.catalog.cancel"].tap()
        let discard = app.buttons["native.catalog.discard"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout)); discard.tap()
        XCTAssertTrue(app.shellElement("native.catalog.list").waitForExistence(timeout: shellTimeout))
        returnToSettingsRoot(in: app)
        let hidden = app.shellElement("shell.settings.amounts")
        showCoreControl(hidden, in: app, searchUpward: true); setShellSwitch(hidden, to: "1")
        openSettingsPage("catalog", in: app)
        XCTAssertTrue(app.staticTexts["Groceries exact"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Work exact"].exists)
    }

    func testIconPageOpensAtTheSelectedIconAndShowsTheChoice() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openCatalog(app)
        let category = app.buttons["native.catalog.category.new"]
        reveal(category, in: app); category.tap()
        let icon = app.buttons["native.catalog.icon"]
        XCTAssertTrue(icon.waitForExistence(timeout: shellTimeout))
        XCTAssertLessThan(icon.frame.height, 64)
        icon.tap()
        let tag = app.buttons["Tag"]
        let robot = app.buttons["Robot"]
        XCTAssertTrue(tag.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(tag.isSelected)
        for _ in 0..<20 where !(robot.exists && robot.isHittable) { app.swipeUp() }
        robot.tap()
        XCTAssertTrue(icon.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(icon.label.contains("Robot"), icon.label)
        icon.tap()
        XCTAssertTrue(robot.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(robot.isHittable && robot.isSelected)
    }

    private func openCatalog(_ app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("catalog", in: app)
        XCTAssertTrue(app.shellElement("native.catalog.list").waitForExistence(timeout: shellTimeout))
    }

    private func create(_ name: String, kind: String, in app: XCUIApplication) async {
        let button = app.buttons["native.catalog.\(kind).new"]
        reveal(button, in: app); button.tap()
        let field = app.textFields["native.catalog.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText(name)
        await saveEditor(app)
    }

    private func saveEditor(_ app: XCUIApplication) async {
        await finishCoreInput(in: app)
        let save = app.buttons["native.catalog.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.catalog.list").waitForExistence(timeout: shellTimeout))
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<6 {
            if element.exists && element.isHittable { break }
            if element.exists, element.frame.midY < app.windows.firstMatch.frame.midY {
                app.swipeDown()
            } else {
                app.swipeUp()
            }
        }
        XCTAssertTrue(element.exists && element.isHittable)
    }

    private func revealFully(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<6 {
            if element.exists, element.frame.maxY < app.windows.firstMatch.frame.maxY - 80 { break }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists && element.isHittable)
        XCTAssertLessThan(element.frame.maxY, app.windows.firstMatch.frame.maxY - 80)
    }
}
