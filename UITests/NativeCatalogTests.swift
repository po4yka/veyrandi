import XCTest

@MainActor
final class NativePayeeRuleTests: XCTestCase {
    func testSavedPayeeRuleSuggestsCategoryAfterRestartWithoutSavingRecord() async throws {
        try await ruleJourney(arguments: ShellLaunch.english, categoryLabel: "All categories", captureName: "EN")
    }

    func testRussianLargestRuleReviewAndUnsavedReuse() async throws {
        try await ruleJourney(
            arguments: ShellLaunch.russian + ShellLaunch.largestText,
            categoryLabel: "Все категории", captureName: "RU AX5 dark", darkLabel: "Тёмная")
    }

    func testSelectedRuleAccountRemainsReadableAtLargestTextSize() async throws {
        let app = await launchAcceptedShell(ShellLaunch.russian + ShellLaunch.largestText)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("payees", in: app)
        let add = app.buttons["native.rules.new"]
        showCoreControl(add, in: app); add.tap()
        let condition = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.rules.conditionKind.")
        ).firstMatch
        showCoreControl(condition, in: app); condition.tap()
        app.buttons["Тип записи"].firstMatch.tap()
        let account = app.shellElement("native.rules.account")
        showCoreControl(account, in: app); account.tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shell fixture account")).firstMatch.tap()
        showCoreControl(account, in: app, completeFrame: true)
        XCTAssertTrue(account.label.contains("Shell fixture account"))
        XCTAssertTrue(account.label.contains("EUR"))
        captureCore(app, "Rule editor full account RU AX5")
        let review = app.buttons["native.rules.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        review.tap()
        XCTAssertTrue(review.waitForNonExistence(timeout: shellTimeout))
        let value = app.staticTexts["native.rules.review.accountName"]
        showCoreControl(value, in: app, completeFrame: true)
        captureCore(app, "Rule immutable review full account RU AX5")
        let image = try XCTUnwrap(value.screenshot().image.cgImage)
        for word in ["Shell", "fixture", "account", "EUR"] {
            _ = try NativeExactValuePixels.exactValue(word, in: image)
        }
        XCTAssertFalse(app.shellElement("native.rules.saved").exists)
    }

    func testRulePurposeOffersOnlyAvailableManualEntryTypes() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("payees", in: app)
        app.buttons["native.rules.new"].tap()
        let condition = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.rules.conditionKind.")
        )
        .firstMatch
        XCTAssertTrue(condition.waitForExistence(timeout: shellTimeout)); condition.tap()
        app.buttons["Record type"].firstMatch.tap()
        let purpose = app.buttons["native.rules.purpose"]
        XCTAssertTrue(purpose.waitForExistence(timeout: shellTimeout)); purpose.tap()
        for label in ["Expense", "Income", "Transfer"] { XCTAssertTrue(app.buttons[label].firstMatch.exists) }
        XCTAssertFalse(app.buttons["Fee"].exists)
        app.buttons["Income"].firstMatch.tap()
        XCTAssertTrue((purpose.label + " " + (purpose.value as? String ?? "")).contains("Income"))
    }

    func testRuleTextAndPriorityKeepIndependentInput() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("payees", in: app)
        app.buttons["native.rules.new"].tap()
        let kind = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.rules.conditionKind."))
            .firstMatch
        XCTAssertTrue(kind.waitForExistence(timeout: shellTimeout)); kind.tap()
        app.buttons["Payee name contains"].firstMatch.tap()
        let text = app.textFields["native.rules.text"]
        showCoreControl(text, in: app); text.tap(); text.typeText("Cafe exact")
        XCTAssertEqual(text.value as? String, "Cafe exact")
        let rank = app.textFields["native.rules.rank"]
        showCoreControl(rank, in: app); rank.tap()
        rank.typeText(XCUIKeyboardKey.delete.rawValue + "3")
        XCTAssertEqual(rank.value as? String, "3")
        let done = app.buttons["native.rules.inputDone"]
        XCTAssertTrue(done.exists && done.isHittable); done.tap()
        showCoreControl(text, in: app, searchUpward: true)
        XCTAssertEqual(text.value as? String, "Cafe exact")
    }

    private func ruleJourney(
        arguments: [String], categoryLabel: String, captureName: String, darkLabel: String? = nil
    ) async throws {
        let app = launchPreparedShell(.shellFixture.category("Rule food").tag("Rule work"), arguments)
        if let darkLabel {
            openShellSheet(from: "shell.toolbar.avatar", in: app)
            openSettingsPage("appearance", in: app)
            let mode = app.shellElement("native.settings.appearanceMode")
            showCoreControl(mode, in: app); mode.tap()
            app.buttons[darkLabel].firstMatch.tap()
            XCTAssertTrue(waitForShell(mode, property: "value", equals: darkLabel))
            closeShellSheet(in: app)
        }
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("payees", in: app)
        await createCoreCatalogItem("Exact shop", button: "native.payees.new", in: app)
        let add = app.buttons["native.rules.new"]
        showCoreControl(add, in: app, searchUpward: true); add.tap()
        let payee = app.shellElement("native.rules.payee")
        XCTAssertTrue(payee.waitForExistence(timeout: shellTimeout)); payee.tap()
        app.buttons["Exact shop"].firstMatch.tap()
        let category = app.shellElement("native.rules.category")
        showCoreControl(category, in: app, completeFrame: true); category.tap()
        app.buttons["Rule food"].firstMatch.tap()
        let account = app.shellElement("native.rules.account")
        showCoreControl(account, in: app); account.tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shell fixture account")).firstMatch.tap()
        let tag = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.rules.tag.")).firstMatch
        showCoreControl(tag, in: app); setShellSwitch(tag, to: "1")
        captureCore(app, "Rule editor \(captureName)")
        await saveCoreCatalogEditor(
            app, rule: true, captureName: captureName, expectedAccountWords: ["Shell", "fixture", "account", "EUR"])
        let rule = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.rules.item."))
            .firstMatch
        showCoreControl(rule, in: app, searchUpward: true)
        for name in ["Exact shop", "Rule food", "Rule work", "Shell fixture account"] {
            XCTAssertTrue(rule.label.contains(name), rule.label)
        }
        captureCore(app, "Payees and rules \(captureName)")
        rule.tap()
        XCTAssertTrue(app.shellElement("native.rules.edit").waitForExistence(timeout: shellTimeout))
        captureCore(app, "Open rule \(captureName)")
        try app.performAccessibilityAudit(for: ShellAccessibilityTests.enforced)
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.add", in: app)
        app.openEntryMethods()
        let manual = app.buttons["native.entry.manual"]
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout)); manual.tap()
        let selectedPayee = app.shellElement("native.entry.payee")
        showCoreControl(selectedPayee, in: app); selectedPayee.tap()
        app.buttons["Exact shop"].firstMatch.tap()
        let suggestion = app.shellElement("native.entry.ruleSuggestion")
        showCoreControl(suggestion, in: app)
        XCTAssertTrue(suggestion.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Rule food"].exists)
        let use = app.buttons["native.entry.useRule"]
        showCoreControl(use, in: app); use.tap()
        let keypadDone = app.buttons["native.entry.inputDone"]
        if keypadDone.waitForExistence(timeout: 3) { keypadDone.tap() }
        XCTAssertTrue(suggestion.waitForNonExistence(timeout: shellTimeout))
        let selectedCategory = app.shellElement("native.entry.category")
        showCoreControl(selectedCategory, in: app, searchUpward: true)
        XCTAssertTrue(waitForShell(selectedCategory, property: "label", equals: "\(categoryLabel), Rule food"))
        let selectedAccount = app.shellElement("native.entry.account")
        showCoreControl(selectedAccount, in: app, searchUpward: true)
        XCTAssertTrue(selectedAccount.label.contains("Shell fixture account"))
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        let tags = app.staticTexts.matching(identifier: "native.entry.reports")
            .matching(NSPredicate(format: "label == %@", captureName == "EN" ? "Tags and reports" : "Теги и отчёты"))
            .firstMatch
        showCoreControl(tags, in: app)
        XCTAssertEqual(tags.label, captureName == "EN" ? "Tags and reports" : "Теги и отчёты")
        XCTAssertTrue(tags.isHittable)
        tags.tap()
        let selectedTag = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.tag."))
            .firstMatch
        showCoreControl(selectedTag, in: app)
        XCTAssertEqual(selectedTag.value as? String, "1")
        captureCore(app, "Rule applied to unsaved entry \(captureName)")
    }

}

@MainActor
final class NativeTemplateTests: XCTestCase {
    func testFocusedTemplateInputEndsBeforeReviewWithoutSaving() async {
        let app = await launchAcceptedShell(ShellLaunch.english + ShellLaunch.largestText)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("templates", in: app)
        app.buttons["native.templates.new"].tap()
        let name = app.textFields["native.catalog.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Focus remains")
        XCTAssertEqual(name.value as? String, "Focus remains")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        XCTAssertFalse(app.buttons["native.catalog.save"].exists)
        app.buttons["native.catalog.cancel"].tap()
        let keep = app.buttons["Keep editing"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: shellTimeout))
        keep.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(name.value as? String, "Focus remains")
        let done = app.buttons["native.catalog.inputDone"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(done.exists && done.isHittable); done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.catalog.save"].exists)
        XCTAssertEqual(name.value as? String, "Focus remains")
        captureCore(app, "Template input Done retains raw name AX5")
    }

    func testBlankTemplateKeepsChosenCurrencyAfterRestart() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("templates", in: app)
        app.buttons["native.templates.new"].tap()
        let name = app.textFields["native.catalog.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Currency only")
        let currency = app.shellElement("native.templates.currency")
        showCoreControl(currency, in: app); currency.tap()
        app.buttons["native.templates.currency.EUR"].tap()
        await saveCoreCatalogEditor(app, rule: false)
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("templates", in: app)
        let item = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.templates.item."))
            .firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout))
        let spoken = item.label + " " + (item.value as? String ?? "")
        XCTAssertTrue(spoken.contains("EUR, Not set"), "VoiceOver must read the open amount: \(spoken)")
        item.tap()
        let use = app.buttons["native.templates.use"]
        showCoreControl(use, in: app); use.tap()
        let keypadDone = app.buttons["native.entry.inputDone"]
        if keypadDone.waitForExistence(timeout: 3) { keypadDone.tap() }
        let original = app.shellElement("native.entry.originalCurrency")
        showCoreControl(original, in: app)
        XCTAssertTrue((original.label + " " + (original.value as? String ?? "")).contains("EUR"))
        XCTAssertFalse(app.shellElement("native.entry.save").isEnabled)
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        captureCore(app, "Unsaved optional-amount template EUR")
    }

    func testEmptyTemplatesOfferARecentRecord() async {
        let app = launchPreparedShell(
            .shellFixture.category("Coffee").income("900", note: "Salary", daysAgo: 1)
                .expense("4.20", category: "Coffee", note: "Flat white"), ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("templates", in: app)
        let recent = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.templates.recent."))
        let coffee = recent.matching(NSPredicate(format: "label CONTAINS %@", "Flat white")).firstMatch
        XCTAssertTrue(coffee.waitForExistence(timeout: shellTimeout))
        captureCore(app, "Templates offer recent records")
        let name = app.textFields["native.catalog.name"]
        coffee.tap()
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        app.buttons["native.catalog.cancel"].tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: shellTimeout))
        let items = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.templates.item."))
        XCTAssertFalse(items.firstMatch.exists, "A canceled form must not save a template.")
        coffee.tap()
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Morning coffee")
        await saveCoreCatalogEditor(app, rule: false)
        let item = items.firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout))
        for part in ["Morning coffee", "−€4.20", "Coffee", "Shell fixture account"] {
            XCTAssertTrue(item.label.contains(part), "The row must show \(part): \(item.label)")
        }
        XCTAssertFalse(recent.firstMatch.exists)
        XCTAssertTrue(app.buttons["native.templates.new"].exists)
        captureCore(app, "Template from a recent record")
    }

    func testTemplateCreationRestartAndEditableUse() async {
        await templateJourney(arguments: ShellLaunch.english, amount: "12.30", capture: "EN")
    }
    func testRussianLargestDarkTemplateCreationAndEditableUse() async {
        await templateJourney(
            arguments: ShellLaunch.russian + ShellLaunch.largestText, amount: "12,30", capture: "RU AX5 dark")
    }
    private func templateJourney(arguments: [String], amount rawAmount: String, capture: String) async {
        let app = await launchAcceptedShell(arguments)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        let mode = app.shellElement("native.settings.appearanceMode")
        showCoreControl(mode, in: app); mode.tap()
        let appearance = capture == "EN" ? "Light" : "Тёмная"
        app.buttons[appearance].firstMatch.tap()
        XCTAssertTrue(waitForShell(mode, property: "value", equals: appearance))
        closeShellSheet(in: app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("templates", in: app)
        let add = app.buttons["native.templates.new"]
        XCTAssertEqual(add.label, capture == "EN" ? "Add a template" : "Добавить шаблон")
        showCoreControl(add, in: app); add.tap()
        let name = app.textFields["native.catalog.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Named lunch")
        XCTAssertEqual(name.value as? String, "Named lunch")
        await finishCoreInput(in: app)
        let account = app.shellElement("native.templates.account")
        showCoreControl(account, in: app); account.tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shell fixture account")).firstMatch.tap()
        showCoreControl(account, in: app, completeFrame: true)
        captureCore(app, "Template editor full account \(capture)")
        let note = app.shellElement("native.templates.note")
        showCoreControl(note, in: app); note.tap(); note.typeText("Lunch exact")
        await finishCoreInput(in: app)
        let amount = app.textFields["native.templates.amount"]
        showCoreControl(amount, in: app); amount.tap(); amount.typeText(rawAmount)
        XCTAssertEqual(amount.value as? String, rawAmount)
        captureCore(app, "Template editor \(capture)")
        assertTemplateAmountViewport(amount, in: app)
        await saveCoreCatalogEditor(app, rule: false, reviewCapture: "Template review \(capture)")
        captureCore(app, "Templates \(capture)")
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("templates", in: app)
        let item = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.templates.item."))
            .firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout)); item.tap()
        let use = app.buttons["native.templates.use"]
        showCoreControl(use, in: app); use.tap()
        let keypadDone = app.buttons["native.entry.inputDone"]
        if keypadDone.waitForExistence(timeout: 3) { keypadDone.tap() }
        let input = app.textFields["native.entry.amount"]
        let selectedAccount = app.shellElement("native.entry.account")
        showCoreControl(selectedAccount, in: app, completeFrame: true)
        captureCore(app, "Template entry full account \(capture)")
        let form = app.collectionViews["native.entry.form"]
        for _ in 0..<4 {
            guard !input.exists else { break }
            form.swipeUp(velocity: .slow)
        }
        showCoreControl(input, in: app, searchUpward: true)
        XCTAssertTrue(input.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(input.value as? String, rawAmount)
        XCTAssertFalse(app.shellElement("native.entry.saved").exists)
        captureCore(app, "Unsaved template entry \(capture)")
    }

    private func assertTemplateAmountViewport(_ amount: XCUIElement, in app: XCUIApplication) {
        let identifier = "native.catalog.inputDone"
        let done = app.buttons[identifier]
        let owners = app.navigationBars.containing(.button, identifier: identifier)
            .allElementsBoundByAccessibilityElement
        XCTAssertEqual(owners.count, 1, "The focused Template must have one native Done header.")
        guard owners.count == 1 else { return }
        let header = owners[0].frame
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.exists)
        XCTAssertTrue(done.exists && done.isHittable && header.contains(done.frame))
        XCTAssertFalse(app.buttons["native.catalog.save"].exists)
        let window = app.windows.firstMatch.frame
        func viewport() -> CGRect {
            CGRect(x: window.minX, y: header.maxY, width: window.width, height: keyboard.frame.minY - header.maxY)
        }
        func fits() -> Bool {
            let viewport = viewport()
            return !viewport.isEmpty && !viewport.isNull && !viewport.isInfinite && viewport.contains(amount.frame)
                && !amount.frame.intersects(done.frame)
        }
        let settled = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in MainActor.assumeIsolated { fits() } }, object: nil)
        let fitted = XCTWaiter.wait(for: [settled], timeout: shellTimeout) == .completed
        XCTAssertTrue(window.contains(header) && window.contains(keyboard.frame))
        XCTAssertTrue(
            fitted,
            "The complete raw amount must stay below the native Done header and above the keyboard. "
                + "Field: \(amount.frame); Done: \(done.frame); viewport: \(viewport()).")
    }

}

@MainActor
final class NativeSettingsScopeTests: XCTestCase {
    func testPreferenceHeadersMeetLightContrastFloor() async throws {
        let appearance = try ShellSystemAppearance()
        defer { appearance.restore() }
        try appearance.set(.light)
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        try assertHeaderContrast("native.settings.appearance.header", in: app)
        returnToSettingsRoot(in: app)
        openSettingsPage("account", in: app)
        try assertHeaderContrast("native.settings.entry.header", in: app)
    }

    private func assertHeaderContrast(_ identifier: String, in app: XCUIApplication) throws {
        let header = app.staticTexts[identifier]
        XCTAssertTrue(header.waitForExistence(timeout: shellTimeout))
        let image = header.screenshot()
        let pixels = try XCTUnwrap(image.image.cgImage)
        let ratio = try NativeExactValuePixels.contrast(pixels)
        XCTAssertGreaterThanOrEqual(ratio, 4.5)
        let measurement = XCTAttachment(string: "\(identifier): actual native contrast \(ratio); floor 4.5")
        measurement.name = identifier; measurement.lifetime = .keepAlways; add(measurement)
        captureCore(app, identifier)
    }

    func testSettingsGroupsScopesAndReturnsFromAppearance() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let scope = app.staticTexts["native.settings.scope.space"]
        XCTAssertTrue(scope.waitForExistence(timeout: shellTimeout))
        guard scope.exists else { return }
        captureCore(app, "Settings current space EN")
        let appearance = app.buttons["native.settings.appearance"]
        for _ in 0..<6 {
            if appearance.exists && appearance.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(appearance.exists && appearance.isHittable)
        guard appearance.exists && appearance.isHittable else { return }
        captureCore(app, "Settings all spaces EN")
        appearance.tap()
        captureCore(app, "Settings appearance EN")
        XCTAssertTrue(app.shellElement("native.settings.appearanceMode").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.settings.form").waitForExistence(timeout: shellTimeout))
        let data = app.buttons["native.settings.data"]
        showCoreControl(data, in: app, searchUpward: true)
        let allSpaces = app.staticTexts["native.settings.scope.personAll"]
        XCTAssertTrue(allSpaces.exists && app.windows.firstMatch.frame.contains(allSpaces.frame))
        captureCore(app, "Settings local data across all spaces EN")
        data.tap()
        XCTAssertTrue(app.buttons["native.data.json.new"].waitForExistence(timeout: shellTimeout))
        returnToSettingsRoot(in: app)
        openSettingsPage("appearance", in: app)
        closeShellSheet(in: app)
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
    }
}
