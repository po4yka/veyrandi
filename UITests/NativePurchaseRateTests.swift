import XCTest

@MainActor
final class NativePurchaseRateTests: XCTestCase {
    func testCheckNamesTheRateAndCalculatesAgainAfterSave() async {
        await checkFlow(
            language: ShellLaunch.english, caption: "Not available: No USD to EUR rate for September 24",
            editor: "New rate", pair: "USD to EUR", rate: "0.92", result: "Over by €243.27")
    }

    func testRussianCheckNamesTheRateAndCalculatesAgainAfterSave() async {
        await checkFlow(
            language: ShellLaunch.russian, caption: "Недоступно: нет курса USD к EUR на 24 сентября",
            editor: "Новый курс", pair: "USD к EUR", rate: "0,92", result: "Перерасход 243,27")
    }

    func testCheckAtTheLargestTextSize() async {
        await checkFlow(
            language: ShellLaunch.english, caption: "Not available: No USD to EUR rate for September 24",
            editor: "New rate", pair: "USD to EUR", rate: "0.92", result: "Over by €243.27", largestText: true)
    }

    func testCheckWithHiddenAmountsNamesTheRateAndHidesTheResult() async {
        await checkFlow(
            language: ShellLaunch.english, caption: "Not available: No USD to EUR rate for September 24",
            editor: "New rate", pair: "USD to EUR", rate: "0.92", result: "Amounts are hidden", hidden: true)
    }

    func testWaitFormNamesTheRateAndOffersTheWaitAfterSave() async {
        let app = await prepared(ShellLaunch.english)
        let add = app.buttons["native.purchases.wait.add"]
        reveal(add, in: app)
        add.tap()
        fill(app, "native.purchases.wait", currency: "USD")
        let caption = text(containing: "Wait not available: No USD to EUR rate for September 24", in: app)
        revealInSheet(app.buttons["native.purchases.addRate"], in: app)
        XCTAssertTrue(caption.waitForExistence(timeout: shellTimeout))
        retain("Wait form without a rate", in: app)

        await addRate("0.92", editor: "New rate", pair: "USD to EUR", in: app)
        let result = text(containing: "Wait 1 day.", in: app)
        revealInSheet(result, in: app)
        XCTAssertTrue(result.exists)
        XCTAssertFalse(caption.exists)
        XCTAssertFalse(app.buttons["native.purchases.addRate"].exists, "No rate is missing after Save.")
        retain("Wait form after the rate", in: app)
    }

    private func checkFlow(
        language: [String], caption: String, editor: String, pair: String, rate: String, result: String,
        hidden: Bool = false, largestText: Bool = false
    ) async {
        let app = await prepared(language, hidden: hidden, largestText: largestText)
        let check = app.buttons["native.purchases.check"]
        reveal(check, in: app)
        check.tap()
        fill(app, "native.purchases.check", currency: "USD")
        let category = app.shellElement("native.purchases.check.category")
        if hidden {
            XCTAssertFalse(category.exists)
            XCTAssertFalse(app.buttons[groceries(language)].firstMatch.exists)
        } else {
            revealInSheet(category, in: app)
            category.tap()
            app.buttons[groceries(language)].firstMatch.tap()
        }
        let gap = text(containing: caption, in: app)
        revealInSheet(gap, in: app)
        XCTAssertTrue(gap.exists)
        retain("Check without a rate, first lines", in: app)
        revealInSheet(app.buttons["native.purchases.addRate"], in: app)
        retain("Check without a rate, the action", in: app)

        await addRate(rate, editor: editor, pair: pair, in: app)
        let left = text(containing: result, in: app)
        revealInSheet(left, in: app, upward: true)
        retain("Check after the rate", in: app)
        XCTAssertTrue(left.exists)
        XCTAssertFalse(gap.exists)
        XCTAssertFalse(app.buttons["native.purchases.addRate"].exists, "No rate is missing after Save.")
        if largestText || language == ShellLaunch.russian {
            revealInSheet(app.buttons["native.purchases.check.skip"], in: app)
            retain("Purchase decisions", in: app)
            assertDecisionsStack(in: app)
        }
    }

    private func addRate(_ rate: String, editor: String, pair: String, in app: XCUIApplication) async {
        let action = app.buttons["native.purchases.addRate"]
        revealInSheet(action, in: app)
        XCTAssertTrue(action.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(action.value as? String, pair)
        action.tap()
        XCTAssertTrue(app.navigationBars[editor].waitForExistence(timeout: shellTimeout))
        let source = app.shellElement("native.settings.manualRate.source")
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        retain("Rate editor with the pair", in: app)
        XCTAssertTrue(source.label.contains("USD") || (source.value as? String) == "USD", source.debugDescription)
        let destination = app.shellElement("native.settings.manualRate.destination")
        XCTAssertTrue(
            destination.label.contains("EUR") || (destination.value as? String) == "EUR", destination.debugDescription)

        let navigation = app.navigationBars[editor]
        navigation.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(navigation.waitForNonExistence(timeout: shellTimeout), "An untouched editor closes at once.")

        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        let done = app.buttons["native.purchases.check.price.done"]
        if done.exists { done.tap() }
        revealInSheet(action, in: app)
        action.tap()
        let field = app.textFields["native.settings.manualRate.value"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText(rate)
        let save = app.buttons["native.settings.manualRate.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: shellTimeout))
    }

    private func fill(_ app: XCUIApplication, _ form: String, currency: String) {
        let name = app.textFields["\(form).name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        enter("Headphones", in: name, of: app)
        let picker = app.shellElement("\(form).currency")
        revealInSheet(picker, in: app)
        picker.tap()
        let option = app.buttons[currency].firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: shellTimeout), "The currency list must show \(currency).")
        option.tap()
        let price = app.textFields["\(form).price"]
        revealInSheet(price, in: app, upward: true)
        enter("90", in: price, of: app)
    }

    private func enter(_ text: String, in field: XCUIElement, of app: XCUIApplication) {
        field.tap(); field.typeText(text)
        _ = pollUntil(timeout: 3, holding: 3) {
            let keyboard = app.keyboards.firstMatch
            return keyboard.exists && keyboard.frame.intersects(app.windows.firstMatch.frame)
        }
    }

    private func prepared(
        _ language: [String], hidden: Bool = false, largestText: Bool = false
    ) async -> XCUIApplication {
        let app = launchShell(language + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        let addAccount = app.buttons["native.accounts.add"]
        revealNativeOverview(addAccount, in: app)
        addAccount.tap()
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["USD"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Dollars")
        guard await typeSetupOpening("100", in: app) else { return app }
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()

        selectShellRoot(.planning, in: app)
        await createBudget(in: app, category: groceries(language))
        if hidden {
            openShellSheet(from: "shell.toolbar.avatar", in: app)
            let control = app.switches["shell.settings.amounts"]
            XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
            setShellSwitch(control, to: "1")
            app.buttons["shell.sheet.close"].tap()
        }
        if largestText {
            app.terminate()
            app.launchArguments += ShellLaunch.largestText
            app.launch()
            selectShellRoot(.planning, in: app)
        }
        let open = app.buttons["native.purchases.open"]
        revealFromMargin(open, in: app, attempts: largestText ? 60 : 24)
        open.tap()
        return app
    }

    private func groceries(_ language: [String]) -> String {
        language == ShellLaunch.russian ? "Продукты" : "Groceries"
    }

    private func createBudget(in app: XCUIApplication, category: String) async {
        let create = revealRootMoreItem("native.budget.new", in: app)
        let ready = await waitForNativeAction(create, in: app)
        XCTAssertTrue(ready)
        create.tap()
        let field = app.textFields["native.budget.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText("Food")
        finishInput(in: app)
        app.shellElement("native.budget.currency").tap()
        let euro = app.descendants(matching: .any).matching(identifier: "native.budget.currency.EUR").firstMatch
        XCTAssertTrue(euro.waitForExistence(timeout: shellTimeout)); euro.tap()
        let add = app.buttons["native.budget.envelope.add"]
        reveal(add, in: app)
        add.tap()
        let option = app.buttons.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND label == %@", "native.budget.envelope.category.", category)
        ).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: shellTimeout)); option.tap()
        let limit = app.textFields.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", "native.budget.envelope.", ".limit")
        ).firstMatch
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout))
        reveal(limit, in: app)
        limit.tap(); limit.typeText("250")
        finishInput(in: app)
        let save = app.buttons["native.budget.save"]
        reveal(save, in: app)
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        XCTAssertTrue(rootMoreItemExists("native.budget.new", root: .planning, in: app))
        let close = app.buttons["native.budget.notice.close"]
        if close.waitForExistence(timeout: 2) { close.tap() }
    }

    private func finishInput(in app: XCUIApplication) {
        let done = app.buttons["native.budget.inputDone"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout)); done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
    }

    private func text(containing value: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", value)).firstMatch
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for step in 0..<28 {
            if element.exists, element.isHittable { return }
            if step < 18 { app.swipeUp() } else { app.swipeDown() }
        }
    }

    private func retain(_ name: String, in app: XCUIApplication) {
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = name + " hierarchy"
        tree.lifetime = .keepAlways
        add(tree)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
