import XCTest

@MainActor
final class NativeBudgetEnvelopeTests: XCTestCase {
    func testEnvelopeBudgetShowsCheckAndUndoesCreationAndRemoval() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)

        guard await createEnvelopeBudget(named: "Envelope trial", in: app) else { return }
        let notice = app.staticTexts["native.budget.notice"]
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(notice.label, "Budget created")
        let trial = row(named: "Envelope trial", in: app)
        XCTAssertTrue(revealLazyRow(trial, in: app), "The new budget is a row below the agenda.")
        let undo = app.buttons["native.budget.undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: shellTimeout))
        XCTAssertGreaterThanOrEqual(undo.frame.height, 44)
        undo.tap()
        XCTAssertTrue(trial.waitForNonExistence(timeout: shellTimeout), "Undo of a creation removes the budget.")
        XCTAssertTrue(notice.waitForNonExistence(timeout: shellTimeout))

        guard await createEnvelopeBudget(named: "Food envelopes", in: app) else { return }
        let food = row(named: "Food envelopes", in: app)
        XCTAssertTrue(revealLazyRow(food, in: app))
        food.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        let envelopeRows = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.envelope.row."))
        XCTAssertTrue(envelopeRows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(envelopeRows.count, 2)
        let remove = app.buttons["native.budget.remove"]
        reveal(remove, in: app)
        XCTAssertTrue(remove.isHittable); remove.tap()
        let confirm = removalConfirmation(in: app)
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout)); confirm.tap()
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(notice.label, "Budget removed")
        XCTAssertTrue(food.waitForNonExistence(timeout: shellTimeout), "A removed budget leaves Planning.")
        retain("Budget removed notice with Undo", in: app)
        XCTAssertTrue(undo.waitForExistence(timeout: shellTimeout)); undo.tap()
        XCTAssertTrue(food.waitForExistence(timeout: shellTimeout), "Undo of a removal restores the budget.")
        XCTAssertTrue(notice.waitForNonExistence(timeout: shellTimeout))
        food.tap()
        XCTAssertTrue(envelopeRows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(envelopeRows.count, 2, "The restored budget keeps its envelopes.")
    }

    func testRemovingAnEnvelopeInTheEditorSavesAndUndoes() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)

        guard await createEnvelopeBudget(named: "Split envelopes", in: app) else { return }
        let budget = row(named: "Split envelopes", in: app)
        XCTAssertTrue(revealLazyRow(budget, in: app))
        budget.tap()
        let envelopeRows = envelopeFigureRows(in: app)
        XCTAssertTrue(envelopeRows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(envelopeRows.count, 2)
        guard let eatingOut = categoryID(of: "Eating out", in: app) else { return }

        let edit = app.buttons["native.budget.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout)); edit.tap()
        XCTAssertTrue(app.textFields["native.budget.name"].waitForExistence(timeout: shellTimeout))
        let envelopeField = app.textFields["native.budget.envelope.\(eatingOut).limit"]
        let remove = app.buttons["native.budget.envelope.\(eatingOut).remove"]
        reveal(remove, in: app)
        XCTAssertTrue(envelopeField.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(envelopeField.label, "Eating out", "VoiceOver reads the name of the envelope on its field.")
        XCTAssertTrue(remove.isHittable, "Remove envelope must be reachable.")
        XCTAssertEqual(remove.label, "Remove Eating out envelope")
        remove.tap()
        let confirm = envelopeRemovalConfirmation(in: app)
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout)); confirm.tap()
        XCTAssertTrue(envelopeField.waitForNonExistence(timeout: shellTimeout), "The removed envelope row goes away.")
        XCTAssertFalse(app.shellElement("native.budget.envelope.\(eatingOut)").exists)
        let total = app.shellElement("native.budget.limit.total")
        reveal(total, in: app)
        XCTAssertTrue(total.label.contains("€250.00"), "The total drops to the remaining envelope: \(total.label)")
        retain("Budget editor after Remove envelope", in: app)
        let save = app.buttons["native.budget.save"]
        guard await waitForNativeAction(save, in: app) else {
            XCTFail("Save must be available after Remove envelope.")
            return
        }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(envelopeRows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(envelopeRows.count, 1, "The saved budget keeps one envelope.")

        goBack(in: app)
        let notice = app.staticTexts["native.budget.notice"]
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(notice.label, "Budget saved")
        retain("Budget saved notice with Undo", in: app)
        let undo = app.buttons["native.budget.undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: shellTimeout)); undo.tap()
        XCTAssertTrue(notice.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(revealLazyRow(budget, in: app)); budget.tap()
        XCTAssertTrue(envelopeRows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            app.shellElement("native.budget.envelope.row.\(eatingOut)").waitForExistence(timeout: shellTimeout),
            "Undo restores the removed envelope.")
        XCTAssertEqual(envelopeRows.count, 2, "Undo of the save restores both envelopes.")
    }

    func testCoverMovesOverspendFromAnotherEnvelope() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)

        guard
            await createEnvelopeBudget(
                named: "Cover trial", envelopes: [("Groceries", "1"), ("Eating out", "500")], total: "€501.00",
                in: app)
        else { return }
        let budget = row(named: "Cover trial", in: app)
        XCTAssertTrue(revealLazyRow(budget, in: app)); budget.tap()
        XCTAssertTrue(revealLazyRow(envelopeFigureRows(in: app).firstMatch, in: app))
        guard let groceries = categoryID(of: "Groceries", in: app) else { return }
        let groceriesRow = app.shellElement("native.budget.envelope.row.\(groceries)")
        XCTAssertTrue(groceriesRow.label.contains("Over"), "Groceries must be over: \(groceriesRow.label)")

        let cover = app.buttons["native.budget.cover.\(groceries)"]
        reveal(cover, in: app)
        XCTAssertTrue(cover.waitForExistence(timeout: shellTimeout), "The over envelope row offers Cover.")
        XCTAssertEqual(cover.label, "Cover Groceries overspend")
        XCTAssertGreaterThanOrEqual(cover.frame.height, 44)
        retain("Budget detail with an over envelope", in: app)
        cover.tap()

        let source = app.shellElement("native.budget.cover.source")
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout)); source.tap()
        let donor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Eating out ·")).firstMatch
        XCTAssertTrue(donor.waitForExistence(timeout: shellTimeout), "Eating out must be a source envelope.")
        donor.tap()
        let amountField = app.textFields["native.budget.cover.amount"]
        XCTAssertTrue(amountField.waitForExistence(timeout: shellTimeout))
        let amount = amountField.value as? String ?? ""
        XCTAssertFalse(amount.isEmpty, "Cover prefills the overspend.")
        let review = app.buttons["native.budget.cover.review"]
        XCTAssertTrue(review.waitForExistence(timeout: shellTimeout)); review.tap()

        let move = app.shellElement("native.budget.cover.move")
        XCTAssertTrue(move.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(move.label, "Move €\(amount) from Eating out to Groceries.")
        let sourceLimit = app.shellElement("native.budget.cover.sourceLimit").label
        XCTAssertTrue(sourceLimit.hasPrefix("Eating out limit: from 500.00 euros to "), sourceLimit)
        let destinationLimit = app.shellElement("native.budget.cover.destinationLimit").label
        XCTAssertTrue(destinationLimit.hasPrefix("Groceries limit: from 1.00 euros to "), destinationLimit)
        let total = app.shellElement("native.budget.cover.total").label
        XCTAssertTrue(total.hasPrefix("Total budget limit stays €501.00."), total)
        retain("Cover preview", in: app)
        let confirm = app.buttons["native.budget.cover.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(confirm.label, "Move €\(amount)")
        guard await waitForNativeAction(confirm, in: app) else {
            XCTFail("The Move action must be ready.")
            return
        }
        confirm.tap()

        XCTAssertTrue(confirm.waitForNonExistence(timeout: shellTimeout), "A saved Cover closes the sheet.")
        XCTAssertTrue(groceriesRow.waitForExistence(timeout: shellTimeout))
        let notOver = NSPredicate(format: "NOT (label CONTAINS %@)", "Over")
        let settled = XCTNSPredicateExpectation(predicate: notOver, object: groceriesRow)
        let result = await XCTWaiter().fulfillment(of: [settled], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, "Groceries is no longer over: \(groceriesRow.label)")
        XCTAssertFalse(cover.exists, "A covered envelope offers no Cover.")
        retain("Budget detail after Cover", in: app)

        goBack(in: app)
        let notice = app.staticTexts["native.budget.notice"]
        XCTAssertTrue(notice.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(notice.label, "Budget allocation changed")
        XCTAssertFalse(app.buttons["native.budget.undo"].exists, "Cover offers no Undo.")
    }

    func testCategoryListStaysUnreadableBehindTheTitleAtTheLargestTextSize() async throws {
        let store = ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(ShellLaunch.english + ShellLaunch.largestText + store)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let create = revealRootMoreItem("native.budget.new", in: app)
        guard await waitForNativeAction(create, in: app) else { return XCTFail("The New budget action must be ready.") }
        create.tap()
        let add = app.buttons["native.budget.envelope.add"]
        reveal(add, in: app)
        add.tap()
        let title = app.staticTexts.matching(identifier: "native.sheet.title")
            .matching(NSPredicate(format: "label == %@", "Choose a category")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout), "Choose a category has its title on its own row.")
        let row = title.frame
        var clear = try darkPixels(in: row)
        for _ in 0..<5 {
            let next = try darkPixels(in: row)
            if next == clear { break }
            clear = next
        }
        let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -300)))
        retain("Choose a category scrolled below its title AX5", in: app)
        let scrolled = try darkPixels(in: row)
        XCTAssertLessThan(
            Double(scrolled), Double(clear) * 1.1,
            "The categories that scroll below the title row must not be readable through it.")
    }

    private func createEnvelopeBudget(
        named name: String, envelopes: [(String, String)] = [("Groceries", "250"), ("Eating out", "120")],
        total expectedTotal: String = "€370.00", in app: XCUIApplication
    ) async -> Bool {
        let create = revealRootMoreItem("native.budget.new", in: app)
        guard await waitForNativeAction(create, in: app) else {
            XCTFail("The New budget action must be ready.")
            return false
        }
        create.tap()
        let field = app.textFields["native.budget.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText(name)
        finishInput(in: app)
        app.shellElement("native.budget.currency").tap()
        let euro = app.descendants(matching: .any).matching(identifier: "native.budget.currency.EUR").firstMatch
        XCTAssertTrue(euro.waitForExistence(timeout: shellTimeout)); euro.tap()
        XCTAssertTrue(app.textFields["native.budget.limit"].exists, "Without envelopes the one Limit field stays.")
        for (index, (category, limit)) in envelopes.enumerated() {
            let add = app.buttons["native.budget.envelope.add"]
            reveal(add, in: app)
            add.tap()
            let option = app.buttons.matching(
                NSPredicate(
                    format: "identifier BEGINSWITH %@ AND label == %@", "native.budget.envelope.category.", category)
            ).firstMatch
            XCTAssertTrue(option.waitForExistence(timeout: shellTimeout)); option.tap()
            let limitField = app.textFields.matching(
                NSPredicate(
                    format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", "native.budget.envelope.", ".limit")
            ).element(boundBy: index)
            XCTAssertTrue(limitField.waitForExistence(timeout: shellTimeout))
            reveal(limitField, in: app)
            limitField.tap()
            limitField.typeText(limit)
            finishInput(in: app)
            XCTAssertEqual(limitField.value as? String, limit)
        }
        XCTAssertFalse(app.textFields["native.budget.limit"].exists, "Envelopes replace the one Limit field.")
        let total = app.shellElement("native.budget.limit.total")
        reveal(total, in: app)
        XCTAssertTrue(total.label.contains("Budget limit"), total.label)
        XCTAssertTrue(total.label.contains(expectedTotal), total.label)
        let check = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.check.")
        ).firstMatch
        reveal(check, in: app)
        XCTAssertTrue(check.waitForExistence(timeout: shellTimeout), "The Check group shows a row.")
        retain("Envelope budget editor with Check group " + name, in: app)
        let save = app.buttons["native.budget.save"]
        guard await waitForNativeAction(save, in: app) else {
            XCTFail("Save must stay available with warnings.")
            return false
        }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        return rootMoreItemExists("native.budget.new", root: .planning, in: app)
    }

    private func finishInput(in app: XCUIApplication) {
        let done = app.buttons["native.budget.inputDone"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout)); done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
    }

    private func row(named name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.budget.row.", name)
        ).firstMatch
    }

    private func envelopeFigureRows(in app: XCUIApplication) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.envelope.row."))
    }

    private func categoryID(of name: String, in app: XCUIApplication) -> String? {
        let prefix = "native.budget.envelope.row."
        let row = envelopeFigureRows(in: app).matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        guard row.waitForExistence(timeout: shellTimeout), row.identifier.hasPrefix(prefix) else {
            XCTFail("The detail page must show the \(name) envelope.")
            return nil
        }
        return String(row.identifier.dropFirst(prefix.count))
    }

    private func envelopeRemovalConfirmation(in app: XCUIApplication) -> XCUIElement {
        let identified = app.buttons.matching(identifier: "native.budget.envelope.remove.confirm").firstMatch
        if identified.waitForExistence(timeout: 2) { return identified }
        return app.buttons.matching(
            NSPredicate(format: "label == %@ AND NOT (identifier ENDSWITH %@)", "Remove envelope", ".remove")
        ).firstMatch
    }

    private func goBack(in app: XCUIApplication) {
        let back = app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: shellTimeout)); back.tap()
        XCTAssertTrue(back.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForSettled([app.shellElement("shell.toolbar.more")]))
        XCTAssertTrue(rootMoreItemExists("native.budget.new", root: .planning, in: app))
    }

    private func removalConfirmation(in app: XCUIApplication) -> XCUIElement {
        let identified = app.buttons.matching(identifier: "native.budget.remove.confirm").firstMatch
        if identified.waitForExistence(timeout: 2) { return identified }
        return app.buttons.matching(
            NSPredicate(format: "label == %@ AND identifier != %@", "Remove budget", "native.budget.remove")
        ).firstMatch
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for step in 0..<16 {
            if element.exists, element.isHittable { return }
            if step < 6 { app.swipeUp() } else { app.swipeDown() }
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
