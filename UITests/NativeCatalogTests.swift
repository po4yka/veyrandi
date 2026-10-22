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

@MainActor
final class NativePayeeRuleTests: XCTestCase {
    func testPayeesAndRulesAreReachableFromSettings() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let payees = app.buttons["native.settings.payees"]
        XCTAssertTrue(payees.waitForExistence(timeout: shellTimeout))
        guard payees.exists else { return }
        payees.tap()
        XCTAssertTrue(app.buttons["native.payees.new"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.rules.new"].exists)
    }

    func testSavedPayeeRuleSuggestsCategoryAfterRestartWithoutSavingRecord() async {
        await ruleJourney(arguments: ShellLaunch.english, categoryLabel: "Category", captureName: "EN")
    }

    private func ruleJourney(
        arguments: [String], categoryLabel: String, captureName: String, darkLabel: String? = nil
    ) async {
        let app = await launchAcceptedShell(arguments)
        if let darkLabel {
            openShellSheet(from: "shell.toolbar.avatar", in: app)
            let mode = app.shellElement("native.settings.appearanceMode")
            show(mode, in: app); mode.tap()
            app.buttons[darkLabel].firstMatch.tap()
            XCTAssertTrue(waitForShell(mode, property: "value", equals: darkLabel))
            closeShellSheet(in: app)
        }
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        app.buttons["native.settings.catalog"].tap()
        await createCatalogItem("Rule food", button: "native.catalog.category.new", in: app)
        await createCatalogItem("Rule work", button: "native.catalog.tag.new", in: app)
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["native.settings.payees"].tap()
        await createCatalogItem("Exact shop", button: "native.payees.new", in: app)
        let add = app.buttons["native.rules.new"]
        show(add, in: app); add.tap()
        let payee = app.shellElement("native.rules.payee")
        XCTAssertTrue(payee.waitForExistence(timeout: shellTimeout)); payee.tap()
        app.buttons["Exact shop"].firstMatch.tap()
        let category = app.shellElement("native.rules.category")
        show(category, in: app); category.tap()
        app.buttons["Rule food"].firstMatch.tap()
        let account = app.shellElement("native.rules.account")
        show(account, in: app); account.tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shell fixture account")).firstMatch.tap()
        let tag = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.rules.tag.")).firstMatch
        show(tag, in: app); setShellSwitch(tag, to: "1")
        capture(app, "Rule editor \(captureName)")
        await saveEditor(app, rule: true, captureName: captureName)
        capture(app, "Payees and rules \(captureName)")
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.add", in: app)
        let manual = app.buttons["native.entry.manual"]
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout)); manual.tap()
        let selectedPayee = app.shellElement("native.entry.payee")
        show(selectedPayee, in: app); selectedPayee.tap()
        app.buttons["Exact shop"].firstMatch.tap()
        let suggestion = app.shellElement("native.entry.ruleSuggestion")
        show(suggestion, in: app)
        XCTAssertTrue(suggestion.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Rule food"].exists)
        let use = app.buttons["native.entry.useRule"]
        show(use, in: app); use.tap()
        XCTAssertTrue(suggestion.waitForNonExistence(timeout: shellTimeout))
        let selectedCategory = app.shellElement("native.entry.category")
        show(selectedCategory, in: app)
        XCTAssertTrue(waitForShell(selectedCategory, property: "label", equals: "\(categoryLabel), Rule food"))
        let selectedAccount = app.shellElement("native.entry.account")
        show(selectedAccount, in: app)
        XCTAssertTrue(selectedAccount.label.contains("Shell fixture account"))
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        let tags = app.buttons.matching(NSPredicate(format: "label == %@", captureName == "EN" ? "Tags" : "Теги"))
            .firstMatch
        show(tags, in: app)
        tags.tap()
        let selectedTag = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.tag."))
            .firstMatch
        show(selectedTag, in: app)
        XCTAssertEqual(selectedTag.value as? String, "1")
        capture(app, "Rule applied to unsaved entry \(captureName)")
    }

    private func createCatalogItem(_ name: String, button: String, in app: XCUIApplication) async {
        let add = app.buttons[button]
        show(add, in: app); add.tap()
        let field = app.textFields["native.catalog.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout)); field.tap(); field.typeText(name)
        await saveEditor(app, rule: false)
    }

    private func saveEditor(_ app: XCUIApplication, rule: Bool, captureName: String = "EN") async {
        let review = app.buttons[rule ? "native.rules.review" : "native.catalog.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        review.tap()
        let save = app.buttons["native.catalog.save"]
        show(save, in: app)
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        if rule { capture(app, "Rule review \(captureName)") }
        save.tap()
        XCTAssertTrue(
            app.shellElement(rule ? "native.rules.saved" : "native.catalog.saved").waitForExistence(
                timeout: shellTimeout))
        let done = app.buttons[rule ? "native.rules.done" : "native.catalog.done"]
        show(done, in: app); done.tap()
    }

    private func show(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            let viewport = clearViewport(in: app, for: element)
            if element.exists && element.isHittable && viewport.contains(activationFrame(element)) { return }
            let distance: CGFloat
            if element.exists, activationFrame(element).minY < viewport.minY {
                distance = min(viewport.height * 0.4, viewport.minY - activationFrame(element).minY + 16)
            } else if element.exists {
                distance = -min(viewport.height * 0.4, max(44, activationFrame(element).maxY - viewport.maxY + 16))
            } else {
                distance = -viewport.height * 0.4
            }
            let origin = app.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: viewport.midX, dy: viewport.midY))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)))
        }
        capture(app, "Control visibility failure")
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Control visibility AX"; hierarchy.lifetime = .keepAlways; add(hierarchy)
        let viewport = clearViewport(in: app, for: element)
        XCTFail("Control is not visible: \(element.identifier), frame \(element.frame), viewport \(viewport)")
    }

    private func activationFrame(_ element: XCUIElement) -> CGRect {
        let frame = element.frame
        let width = min(44, frame.width), height = min(44, frame.height)
        return CGRect(x: frame.midX - width / 2, y: frame.midY - height / 2, width: width, height: height)
    }

    private func clearViewport(in app: XCUIApplication, for element: XCUIElement) -> CGRect {
        let window = app.windows.firstMatch.frame
        let top = max(window.minY, app.navigationBars.firstMatch.frame.maxY)
        var bottom = window.maxY
        for identifier in ["native.entry.save", "native.rules.review", "native.catalog.review"]
        where identifier != element.identifier {
            let footer = app.buttons[identifier].firstMatch
            if footer.exists, footer.frame.intersects(window) { bottom = min(bottom, footer.frame.minY) }
        }
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists { bottom = min(bottom, keyboard.frame.minY) }
        return CGRect(x: window.minX, y: top, width: window.width, height: max(0, bottom - top))
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }

}
