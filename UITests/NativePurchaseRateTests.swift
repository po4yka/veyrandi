import XCTest

/// "Add a rate" in the purchase check and the wait form: the editor starts with the missing pair, and the sheet
/// calculates again after Save. A store with an example book, a USD account, and a Groceries budget in EUR.
///
/// The check reads the first budget that covers the category: the Monthly budget of the example book. With the rate,
/// its spending converts (`ade0d501`) to about 560.47 EUR of the 400 EUR limit, so the 90 USD purchase at 0.92 is
/// over by 160.47 + 82.80 EUR.
@MainActor
final class NativePurchaseRateTests: XCTestCase {
    func testCheckNamesTheRateAndCalculatesAgainAfterSave() async {
        await checkFlow(
            language: ShellLaunch.english, caption: "Not available: No USD to EUR rate for September 24",
            editor: "Add a manual rate", pair: "USD to EUR", rate: "0.92", result: "Over by €243.27")
    }

    func testRussianCheckNamesTheRateAndCalculatesAgainAfterSave() async {
        await checkFlow(
            language: ShellLaunch.russian, caption: "Недоступно: нет курса USD к EUR на 24 сентября",
            editor: "Добавить курс вручную", pair: "USD к EUR", rate: "0,92", result: "Превышено на 243,27")
    }

    func testCheckAtTheLargestTextSize() async {
        await checkFlow(
            language: ShellLaunch.english, caption: "Not available: No USD to EUR rate for September 24",
            editor: "Add a manual rate", pair: "USD to EUR", rate: "0.92", result: "Over by €243.27", largestText: true)
    }

    func testCheckWithHiddenAmountsNamesTheRateAndHidesTheResult() async {
        await checkFlow(
            language: ShellLaunch.english, caption: "Not available: No USD to EUR rate for September 24",
            editor: "Add a manual rate", pair: "USD to EUR", rate: "0.92", result: "Amounts are hidden", hidden: true)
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

        await addRate("0.92", editor: "Add a manual rate", pair: "USD to EUR", in: app)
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
        category.tap()
        app.buttons["Groceries"].firstMatch.tap()
        let gap = text(containing: caption, in: app)
        revealInSheet(gap, in: app)
        XCTAssertTrue(gap.exists)
        retain("Check without a rate, first lines", in: app)
        revealInSheet(app.buttons["native.purchases.addRate"], in: app)
        retain("Check without a rate, the action", in: app)

        await addRate(rate, editor: editor, pair: pair, in: app)
        let left = text(containing: result, in: app)
        revealInSheet(left, in: app)
        retain("Check after the rate", in: app)
        XCTAssertTrue(left.exists)
        XCTAssertFalse(gap.exists)
        XCTAssertFalse(app.buttons["native.purchases.addRate"].exists, "No rate is missing after Save.")
    }

    /// Opens the editor, proves that an untouched sheet closes without a question, and saves the rate.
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

        // The price field takes focus again after the editor closes, and its keyboard can cover the action.
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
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
        name.tap(); name.typeText("Headphones")
        let price = app.textFields["\(form).price"]
        price.tap(); price.typeText("90")
        let picker = app.shellElement("\(form).currency")
        picker.tap()
        app.buttons[currency].firstMatch.tap()
    }

    /// The purchase decisions page of an example book with a USD account and a budget for Groceries in EUR.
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
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        _ = waitForNativeKeyboard(in: app)
        opening.typeText("100")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()

        selectShellRoot(.planning, in: app)
        await createBudget(in: app)
        if hidden {
            openShellSheet(from: "shell.toolbar.avatar", in: app)
            let control = app.switches["shell.settings.amounts"]
            XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
            setShellSwitch(control, to: "1")
            app.buttons["shell.sheet.close"].tap()
        }
        if largestText {
            // The setup rows of the Overview are out of reach at this size, so only the sheets use it.
            app.terminate()
            app.launchArguments += ShellLaunch.largestText
            app.launch()
            selectShellRoot(.planning, in: app)
        }
        let open = app.buttons["native.purchases.open"]
        reveal(open, in: app)
        open.tap()
        return app
    }

    private func createBudget(in app: XCUIApplication) async {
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
                format: "identifier BEGINSWITH %@ AND label == %@", "native.budget.envelope.category.", "Groceries")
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
        // New budget is a command of the More menu, so it exists only while the menu is open.
        XCTAssertTrue(rootMoreItemExists("native.budget.new", root: .planning, in: app))
        // The undo banner floats above the tab bar and takes taps meant for the rows under it.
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

    /// Short drags, because the keyboard stays up and a swipe can carry a row past the small visible part of a sheet.
    private func revealInSheet(_ element: XCUIElement, in app: XCUIApplication) {
        let lower = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let upper = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        for step in 0..<40 {
            if element.exists, element.isHittable {
                let keyboard = app.keyboards.firstMatch
                if !keyboard.exists || element.frame.maxY <= keyboard.frame.minY { return }
            }
            if step < 14 {
                lower.press(forDuration: 0.05, thenDragTo: upper)
            } else {
                upper.press(forDuration: 0.05, thenDragTo: lower)
            }
        }
    }

    /// Keeps the rendered screen and what VoiceOver reads from it.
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
