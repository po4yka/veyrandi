import Vision
import XCTest

@MainActor
final class NativeLifeToolsTests: XCTestCase {
    func testShoppingListAsksOnlyAfterAnEdit() {
        let app = launchLifeExample()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        let add = app.buttons["native.life.new.list"]
        lifeTap(add, in: app)
        let name = app.textFields["native.life.list.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: shellTimeout))
        lifeTap(add, in: app)
        lifeType("Weekly shop", into: name, in: app)
        app.buttons["Cancel"].firstMatch.tap()
        let keep = app.buttons["Keep editing"]
        XCTAssertTrue(keep.waitForExistence(timeout: shellTimeout))
        keep.tap()
        XCTAssertEqual(name.value as? String, "Weekly shop")
        app.buttons["Cancel"].firstMatch.tap()
        app.buttons["Discard changes"].tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: shellTimeout))
    }

    func testHiddenCheckoutKeepsTheAccountNameAndPrefillsNoAmount() {
        let app = launchLifeExample()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: "1")
        app.buttons["shell.sheet.close"].tap()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.list"], in: app)
        lifeType("Weekly shop", into: app.textFields["native.life.list.name"], in: app)
        lifeTap(app.buttons["native.life.list.save"], in: app)
        lifeTap(lifeRow("native.life.list.row.", containing: "Weekly shop", in: app), in: app)
        addItem("Milk", price: "10", in: app)
        lifeTap(lifeRow("native.life.item.", containing: "Milk", in: app), in: app)
        lifeTap(app.buttons["native.life.checkout.review"], in: app)
        let picker = app.shellElement("native.life.checkout.account")
        XCTAssertTrue(picker.waitForExistence(timeout: shellTimeout))
        let visible = picker.label + " " + (picker.value as? String ?? "")
        XCTAssertTrue(visible.contains("Everyday · EUR"), "Hidden amounts keep the words of a name: \(visible)")
        XCTAssertEqual(app.textFields["native.life.checkout.amount"].value as? String, "Actual checkout")
    }

    func testShoppingCheckoutRecordsExplicitAmountAndReversesWithReason() {
        let app = launchLifeExample()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.list"], in: app)
        lifeType("Weekly shop", into: app.textFields["native.life.list.name"], in: app)
        lifeTap(app.buttons["native.life.list.save"], in: app)
        let list = lifeRow("native.life.list.row.", containing: "Weekly shop", in: app)
        XCTAssertTrue(list.waitForExistence(timeout: shellTimeout), "The new list must show in Life tools.")
        list.tap()
        XCTAssertTrue(app.shellElement("native.life.list").waitForExistence(timeout: shellTimeout))

        addItem("Milk", price: "10", in: app)
        addItem("Bread", price: "12.50", in: app)
        addItem("Mystery gift", price: nil, in: app)
        for name in ["Milk", "Bread", "Mystery gift"] {
            let item = lifeRow("native.life.item.", containing: name, in: app)
            lifeTap(item, in: app)
            lifeWaitValue(item, equals: "In basket", "A tap must put \(name) in the basket.")
        }
        let estimate = app.shellElement("native.life.list.estimate")
        lifeWaitLabel(estimate, contains: "Estimate incomplete", "An unknown price must leave the estimate open.")
        lifeWaitLabel(
            app.shellElement("native.life.list.known"), contains: "€22.50", "The known subtotal adds priced items.")
        lifeRetain("Shopping list with an incomplete estimate", in: app)

        lifeTap(app.buttons["native.life.checkout.review"], in: app)
        let amount = app.textFields["native.life.checkout.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String ?? "", "Actual checkout", "An incomplete estimate prefills nothing.")
        lifeType("25.40", into: amount, in: app)
        lifeTap(app.buttons["native.life.checkout.prepare"], in: app, inSheet: true)
        let actual = app.shellElement("native.life.checkout.actual")
        XCTAssertTrue(
            actual.waitForExistence(timeout: shellTimeout),
            "Review must show the actual amount. Error: \(app.shellElement("native.life.checkout.error").label)")
        lifeWaitLabel(actual, contains: "€25.40", "Review keeps the explicit amount.")
        lifeWaitLabel(
            app.shellElement("native.life.checkout.estimate"), contains: "Estimate incomplete",
            "Review keeps the incomplete estimate.")
        lifeRetain("Checkout review", in: app)
        lifeTap(app.buttons["native.life.checkout.save"], in: app, inSheet: true)
        XCTAssertTrue(
            app.shellElement("native.life.checkout.saved").waitForExistence(timeout: shellTimeout),
            "The checkout must record. Error: \(app.shellElement("native.life.checkout.error").label)")
        lifeTap(app.buttons["native.life.checkout.close"], in: app)

        let recorded = app.shellElement("native.life.checkout.recorded")
        XCTAssertTrue(recorded.waitForExistence(timeout: shellTimeout), "The list must link the recorded checkout.")
        XCTAssertFalse(app.buttons["native.life.checkout.review"].exists, "A recorded list offers no second checkout.")
        let history = app.staticTexts["Checkout history"]
        lifeReveal(history, in: app)
        XCTAssertTrue(history.exists, "The list must show Checkout history.")
        lifeRetain("Checkout history", in: app)

        let reverse = app.buttons["native.life.checkout.reverse"]
        lifeReveal(reverse, in: app)
        lifeTap(reverse, in: app)
        lifeType("Wrong receipt", into: app.shellElement("native.life.reverse.reason"), in: app)
        lifeTap(app.buttons["native.life.reverse.confirm"], in: app, inSheet: true)
        XCTAssertTrue(
            app.buttons["native.life.reverse.confirm"].waitForNonExistence(timeout: shellTimeout),
            "A saved reversal closes the sheet. Error: \(app.shellElement("native.life.reverse.error").label)")
        let reversed = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Wrong receipt")).firstMatch
        lifeReveal(reversed, in: app)
        XCTAssertTrue(reversed.waitForExistence(timeout: shellTimeout), "The history must keep the reason.")
        XCTAssertTrue(reversed.label.contains("Reversed"), "The history must show the reversal: \(reversed.label)")
        XCTAssertFalse(app.buttons["native.life.checkout.reverse"].exists, "A reversed checkout cannot reverse again.")
        lifeRetain("Reversed checkout", in: app)
    }

    func testWeekendBudgetShowsRecordedSpendingBetweenItsDates() {
        let app = launchLifeExample()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.window"], in: app)
        lifeType("Reference weekend", into: app.textFields["native.life.window.name"], in: app)
        lifeChooseDay("September 24", picker: 0, title: "New weekend budget", in: app)
        lifeType("100", into: app.textFields["native.life.window.budget.input"], in: app)
        lifeTap(app.buttons["native.life.window.save"], in: app)
        XCTAssertTrue(
            app.buttons["native.life.window.save"].waitForNonExistence(timeout: shellTimeout),
            "The form must save. Error: \(app.shellElement("native.life.form.error").label)")
        let window = lifeRow("native.life.window.row.", containing: "Reference weekend", in: app)
        lifeReveal(window, in: app)
        XCTAssertTrue(window.waitForExistence(timeout: shellTimeout)); window.tap()
        let spent = app.shellElement("native.life.window.spent")
        XCTAssertTrue(spent.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(spent.label.hasPrefix("Spent"), spent.label)
        lifeWaitLabel(spent, contains: "€43.27", "The window reads the expenses of 24 September.")
        lifeWaitLabel(
            app.shellElement("native.life.window.remaining"), contains: "€56.73",
            "The remaining budget subtracts the recorded spending.")
        lifeRetain("Weekend budget with recorded spending", in: app)
    }

    func testLargestRussianTextKeepsDatesAndItemNamesInsideTheCard() {
        let app = launchShell(
            ShellLaunch.russian + ShellLaunch.largestText
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.list"], in: app)
        lifeType("Weekly shop", into: app.textFields["native.life.list.name"], in: app)
        lifeTap(app.buttons["native.life.list.save"], in: app)
        lifeTap(lifeRow("native.life.list.row.", containing: "Weekly shop", in: app), in: app)
        lifeReveal(app.buttons["native.life.item.add"], in: app)
        addItem("Электрочайник", price: "12490", in: app)
        let item = lifeRow("native.life.item.", containing: "Электрочайник", in: app)
        lifeReveal(item, in: app)
        XCTAssertLessThan(item.frame.height, 260, "The name, the quantity, and the price take one line each.")
        lifeRetain("Shopping item at the largest text size", in: app)
        lifeBack(in: app)

        lifeReveal(app.buttons["native.life.new.window"], in: app)
        lifeTap(app.buttons["native.life.new.window"], in: app)
        let date = app.datePickers.firstMatch.buttons.firstMatch
        XCTAssertTrue(date.waitForExistence(timeout: shellTimeout))
        let card = app.windows.firstMatch.frame.insetBy(dx: 16, dy: 0)
        XCTAssertGreaterThanOrEqual(date.frame.minX, card.minX, "The date must start inside the card.")
        XCTAssertLessThanOrEqual(date.frame.maxX, card.maxX, "The date must end inside the card.")
        lifeRetain("Weekend dates at the largest text size", in: app)
    }

    func testLargestRussianTextKeepsFormTitlesChoicesAndValuesWhole() throws {
        let title = "Новый список покупок"
        let all = "Все категории"
        let app = launchShell(
            ShellLaunch.russian + ShellLaunch.largestText
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.list"], in: app)
        let heading = app.staticTexts[title].firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: shellTimeout))
        let save = app.buttons["native.life.list.save"]
        XCTAssertGreaterThanOrEqual(heading.frame.minY, save.frame.maxY - 8, "The title takes its own row.")
        lifeRetain("Sheet title at the largest text size", in: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()

        lifeReveal(app.buttons["native.life.new.window"], in: app)
        lifeTap(app.buttons["native.life.new.window"], in: app)
        let value = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", all, all))
            .firstMatch
        lifeReveal(value, in: app, inSheet: true)
        lifeRetain("Picker value at the largest text size", in: app)
        try assertRenderedShellText(
            app.shellElement("native.sheet.title"), iconFrame: nil, equals: "Новый бюджет выходных",
            language: "ru-RU", appearance: .light)
        value.tap()
        XCTAssertTrue(app.buttons[all].waitForExistence(timeout: shellTimeout), "The options open as a menu.")
        app.buttons[all].tap()
        XCTAssertTrue(app.buttons[all].waitForNonExistence(timeout: shellTimeout), "The menu must close.")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        lifeReveal(app.buttons["native.life.new.habit"], in: app)
        lifeTap(app.buttons["native.life.new.habit"], in: app)
        lifeType("Tea", into: app.textFields["native.life.habit.name"], in: app)
        lifeReveal(app.textFields["native.life.habit.baseline"], in: app, inSheet: true)
        lifeType("4", into: app.textFields["native.life.habit.baseline"], in: app)
        lifeTap(app.buttons["native.life.habit.save"], in: app, inSheet: true)
        let row = lifeRow("native.life.habit.row.", containing: "Tea", in: app)
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
        let slot = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.life.habit.slot."))
            .firstMatch
        lifeReveal(slot, in: app)
        lifeTap(slot, in: app)
        let rows = ["Не отмечено", "Воздержались", "Употреблено"].map { app.buttons[$0].firstMatch }
        XCTAssertTrue(rows[0].waitForExistence(timeout: shellTimeout))
        lifeRetain("Habit outcome at the largest text size", in: app)
        for (above, below) in zip(rows, rows.dropFirst()) {
            XCTAssertLessThanOrEqual(above.frame.maxY, below.frame.minY + 1, "Each choice takes its own row.")
        }
    }

    func testLongRussianTitleTakesItsOwnRowAtTheDefaultTextSize() {
        let app = launchShell(
            ShellLaunch.russian + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.list"], in: app)
        let heading = app.staticTexts["Новый список покупок"].firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: shellTimeout))
        let save = app.buttons["native.life.list.save"]
        XCTAssertGreaterThanOrEqual(heading.frame.minY, save.frame.maxY - 8, "The title takes its own row.")
        lifeRetain("Sheet title at the default text size", in: app)
    }

    func testLongRussianPriceHintIsWholeAtTheDefaultTextSize() throws {
        let app = launchShell(
            ShellLaunch.russian + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.list"], in: app)
        lifeType("Дом", into: app.textFields["native.life.list.name"], in: app)
        lifeTap(app.buttons["native.life.list.save"], in: app)
        lifeTap(lifeRow("native.life.list.row.", containing: "Дом", in: app), in: app)
        lifeTap(app.buttons["native.life.item.add"], in: app)
        let price = app.shellElement("native.life.item.price")
        XCTAssertTrue(price.waitForExistence(timeout: shellTimeout))
        lifeRetain("Price hint at the default text size", in: app)
        let row = app.cells.containing(.any, identifier: "native.life.item.price").firstMatch
        XCTAssertTrue(row.exists, "The price field must be in a form row.")
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["ru-RU"]
        let image = try XCTUnwrap(row.screenshot().image.cgImage)
        try VNImageRequestHandler(cgImage: image).perform([request])
        let read = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
        XCTAssertTrue(read.lowercased().contains("необязательно"), "The whole hint must be readable: \(read)")
        XCTAssertFalse(read.contains("…") || read.contains("..."), "The hint must not end with an ellipsis: \(read)")
    }

    private func addItem(_ name: String, price: String?, in app: XCUIApplication) {
        lifeTap(app.buttons["native.life.item.add"], in: app)
        lifeType(name, into: app.textFields["native.life.item.name"], in: app)
        if let price { lifeType(price, into: app.shellElement("native.life.item.price"), in: app) }
        lifeTap(app.buttons["native.life.item.save"], in: app)
        XCTAssertTrue(
            app.buttons["native.life.item.save"].waitForNonExistence(timeout: shellTimeout),
            "The item form must save. Error: \(app.shellElement("native.life.form.error").label)")
        XCTAssertTrue(lifeRow("native.life.item.", containing: name, in: app).waitForExistence(timeout: shellTimeout))
    }
}
