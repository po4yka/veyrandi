import XCTest

@MainActor
final class NativeSubscriptionTests: XCTestCase {
    func testAnnualOwnerDatedEditAndLocalRenewalPausePreserveCashAcrossRelaunch() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let book = NativeTestBook(currency: "EUR").account("Subscription cash", opening: "500")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let args = app.launchArguments
        let (amount, _) = try await createAnnualOwner(app)
        await reviewAndSave(app, normalized: "10", button: "native.subscription.save")
        await finish(app)
        openOwner(app)
        expectCost(app, normalized: "10")
        app.buttons["native.subscription.edit"].tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap(); amount.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); amount.typeText("180")
        guard await completeSyntheticNativeInput(in: app, identifier: "native.subscription.inputDone") else {
            return
        }
        XCTAssertEqual(amount.value as? String, "180")
        XCTAssertTrue(amount.exists); XCTAssertTrue(app.buttons["native.subscription.save"].exists)
        XCTAssertFalse(app.shellElement("native.subscription.saved").exists)
        XCTAssertFalse(app.shellElement("native.subscription.proposed.normalized").exists)
        await reviewAndSave(app, normalized: "15", button: "native.subscription.save")
        await finish(app)
        openOwner(app)
        expectCost(app, normalized: "15")
        let pause = app.buttons["native.subscription.lifecycle.pause"]
        for _ in 0..<10 { guard !pause.exists || !pause.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(pause.exists); guard pause.exists else { return }; pause.tap()
        await reviewAndSave(app, normalized: "15", button: "native.subscription.lifecycle.save")
        await finish(app)
        app.terminate(); app.launchArguments = args; app.launch(); openOwner(app, fromList: true)
        expectCost(app, normalized: "15")
        openAllDetails(app)
        XCTAssertTrue(hasAmount(app.shellElement("native.subscription.scheduled").label, value: "0"))
        try await assertSubscriptionFactsContrast(in: app)
        capture(app, name: "Retained local paused renewals; normalized15; recorded0")
        closeAllDetails(app)
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("500.00"))
    }
    func testArchivedSubscriptionStaysReadOnlyAcrossRelaunchUntilItIsRestored() async throws {
        let book = NativeTestBook(currency: "EUR").account("Subscription cash", opening: "500")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let args = app.launchArguments
        _ = try await createAnnualOwner(app)
        await reviewAndSave(app, normalized: "10", button: "native.subscription.save")
        await finish(app)
        openOwner(app)
        await lifecycle("archive", app: app)
        app.terminate(); app.launchArguments = args; app.launch()
        openOwner(app, fromList: true)
        openAllDetails(app)
        XCTAssertTrue(app.staticTexts["Archived local tracking"].firstMatch.exists)
        closeAllDetails(app)
        XCTAssertFalse(app.buttons["native.subscription.edit"].exists, "An archived owner cannot be edited.")
        XCTAssertFalse(app.buttons["native.subscription.lifecycle.pause"].exists)
        expectCost(app, normalized: "10")
        capture(app, name: "Archived subscription after relaunch")
        await lifecycle("restore", app: app)
        app.terminate(); app.launchArguments = args; app.launch(); openOwner(app)
        openAllDetails(app)
        XCTAssertFalse(app.staticTexts["Archived local tracking"].firstMatch.exists)
        closeAllDetails(app)
        XCTAssertTrue(app.buttons["native.subscription.edit"].waitForExistence(timeout: shellTimeout))
        expectCost(app, normalized: "10")
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("500.00"))
    }
    func testMarkAsPaidRecordsAndLinksOneExpense() async throws {
        let book = NativeTestBook(currency: "EUR").account("Subscription cash", opening: "500")
        let app = launchPreparedShell(book, ShellLaunch.english)
        _ = try await createAnnualOwner(app)
        await reviewAndSave(app, normalized: "10", button: "native.subscription.save")
        await finish(app)
        openOwner(app)
        let pay = app.buttons["native.subscription.markPaid"]
        for _ in 0..<10 { guard !pay.exists || !pay.isHittable else { break }; app.swipeUp() }
        let ready = await waitForNativeAction(pay, in: app)
        XCTAssertTrue(ready, "The charge of today is not paid yet."); guard ready else { return }
        pay.tap()
        let save = app.buttons["native.plan.editor.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout)); save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: shellTimeout), "Save closes the sheet.")
        XCTAssertTrue(app.shellElement("native.subscription.due").waitForNonExistence(timeout: shellTimeout))
        capture(app, name: "Subscription after Mark as paid")
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("380.00"))
    }
    func testServiceFoundByNameFillsTheFormWithoutAPrice() {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Subscription cash", opening: "500"), ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        let create = revealRootMoreItem("native.subscription.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); create.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout)); search.tap(); search.typeText("netflix")
        let service = app.buttons["native.subscription.brand.netflix"]
        XCTAssertTrue(service.waitForExistence(timeout: shellTimeout))
        capture(app, name: "Service search")
        service.tap()
        let name = app.textFields["native.subscription.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(name.value as? String, "Netflix")
        let amount = app.textFields["native.subscription.amount"]
        revealInEditor(amount, in: app)
        XCTAssertEqual(amount.value as? String, amount.placeholderValue, "A service suggests no price.")
        capture(app, name: "Form of a service")
    }

    func testStoredCategoryShowsInDetailsAcrossARelaunch() async throws {
        try await categoryJourney(ShellLaunch.english, years: "Years", done: "Done", name: "EN")
    }
    func testStoredCategoryInRussianDarkAtTheLargestTextSize() async throws {
        let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        try await categoryJourney(
            ShellLaunch.russian + largest, years: "Годы", done: "Готово", name: "RU dark AX5", dark: "Тёмная")
    }
    private func categoryJourney(
        _ language: [String], years: String, done: String, name: String, dark: String? = nil
    ) async throws {
        let book = NativeTestBook(currency: "EUR").account("Subscription cash", opening: "500")
        let app = launchPreparedShell(book, language)
        let args = app.launchArguments
        if let dark {
            openShellSheet(from: "shell.toolbar.avatar", in: app)
            openSettingsPage("appearance", in: app)
            let mode = app.shellElement("native.settings.appearanceMode")
            showCoreControl(mode, in: app); mode.tap()
            app.buttons[dark].firstMatch.tap()
            XCTAssertTrue(waitForShell(mode, property: "value", equals: dark))
            closeShellSheet(in: app)
        }
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("catalog", in: app)
        await createCoreCatalogItem("Streaming", button: "native.catalog.category.new", in: app)
        app.navigationBars.buttons.firstMatch.tap()
        closeShellSheet(in: app)
        _ = try await createAnnualOwner(app, years: years, done: done)
        let picker = app.buttons["native.subscription.category"]
        let form = app.collectionViews["native.subscription.form"]
        for _ in 0..<12 where !picker.exists { form.swipeUp() }
        revealInEditor(picker, in: app)
        lifeChoose(picker, option: NSPredicate(format: "label == %@", "Streaming"), in: app)
        await reviewAndSave(app, normalized: "10", button: "native.subscription.save")
        await finish(app)
        openOwner(app)
        capture(app, name: "\(name) subscription header with the category mark")
        let category = app.shellElement("native.subscription.details.category")
        for _ in 0..<30 { guard !category.exists || !category.isHittable else { break }; app.swipeUp() }
        lifeWaitLabel(category, contains: "Streaming", "Details names the stored category.")
        capture(app, name: "\(name) subscription with a stored category")
        app.terminate(); app.launchArguments = args; app.launch(); openOwner(app)
        for _ in 0..<30 { guard !category.exists || !category.isHittable else { break }; app.swipeUp() }
        lifeWaitLabel(category, contains: "Streaming", "The category survives a relaunch.")
    }
    func testExampleSubscriptionEditSavesBeforeItsFirstCharge() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.subscription.row."))
            .firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        XCTAssertTrue(app.shellElement("native.subscription.detail").waitForExistence(timeout: shellTimeout))
        app.buttons["native.subscription.edit"].tap()
        let save = app.buttons["native.subscription.save"]
        let form = app.shellElement("native.subscription.form")
        for _ in 0..<2 {
            guard form.exists else { break }
            let ready = await waitForNativeAction(save, in: app)
            XCTAssertTrue(ready); guard ready else { return }; save.tap()
            _ = form.waitForNonExistence(timeout: 3)
        }
        XCTAssertFalse(
            app.staticTexts["Check the subscription fields and the current data. Your entries remain available."]
                .exists, "The review must accept an unchanged edit.")
        XCTAssertTrue(form.waitForNonExistence(timeout: shellTimeout), "The unchanged edit must save and close.")
    }
    private func lifecycle(_ choice: String, app: XCUIApplication) async {
        let button = app.buttons["native.subscription.lifecycle.\(choice)"]
        for _ in 0..<10 { guard !button.exists || !button.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(button.exists, "The owner must offer \(choice)."); guard button.exists else { return }
        button.tap()
        await reviewAndSave(app, normalized: "10", button: "native.subscription.lifecycle.save")
        await finish(app)
    }
    private func chooseCustomSubscription(_ app: XCUIApplication) {
        let custom = app.buttons["native.subscription.custom"]
        XCTAssertTrue(custom.waitForExistence(timeout: shellTimeout))
        custom.tap()
    }
    private func createAnnualOwner(
        _ app: XCUIApplication, years: String = "Years", done: String = "Done"
    ) async throws -> (XCUIElement, XCUIElement) {
        shellTabButton(.planning, in: app).tap()
        let create = revealRootMoreItem("native.subscription.new", in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        guard create.exists else { throw NativeSubscriptionFixtureFailure.annualOwnerUnavailable }; create.tap()
        chooseCustomSubscription(app)
        let name = app.textFields["native.subscription.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Annual service")
        let currency = app.shellElement("native.subscription.currency")
        revealInEditor(currency, in: app); currency.tap(); app.buttons["EUR"].firstMatch.tap()
        let amount = app.textFields["native.subscription.amount"]
        revealInEditor(amount, in: app); amount.tap(); amount.typeText("120")
        let doneInput = app.buttons["native.subscription.inputDone"]
        guard
            await completeSyntheticNativeInput(in: app, identifier: "native.subscription.inputDone", title: done)
        else {
            throw NativeSubscriptionFixtureFailure.inputCompletionFailed
        }
        XCTAssertEqual(amount.value as? String, "120")
        XCTAssertTrue(amount.exists); XCTAssertTrue(app.buttons["native.subscription.save"].exists)
        XCTAssertFalse(app.shellElement("native.subscription.saved").exists)
        XCTAssertFalse(app.shellElement("native.subscription.proposed.normalized").exists)
        let cycle = app.shellElement("native.subscription.cycle")
        let form = app.collectionViews["native.subscription.form"]
        let footer = app.buttons["native.subscription.save"]
        for step in 0..<60 {
            guard !cycle.exists || !cycle.isHittable || cycle.frame.maxY >= footer.frame.minY else { break }
            let start = [0.5, 0.62, 0.38][step % 3]
            form.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start)).press(
                forDuration: 0.1, thenDragTo: form.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start - 0.2)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTAssertTrue(cycle.exists && cycle.isHittable)
        XCTAssertLessThan(cycle.frame.maxY, footer.frame.minY)
        guard cycle.exists && cycle.isHittable && cycle.frame.maxY < footer.frame.minY else {
            throw NativeSubscriptionFixtureFailure.annualCycleUnavailable
        }
        cycle.tap()
        app.buttons[years].firstMatch.tap()
        capture(app, name: "Annual subscription original120 editor")
        return (amount, doneInput)
    }
    private func revealInEditor(_ row: XCUIElement, in app: XCUIApplication) {
        revealInForm(
            row, in: app.collectionViews["native.subscription.form"], attempts: 12, horizontalPosition: 0.02
        ) {
            guard let top = app.visibleNavigationBarBottom() else { return .zero }
            let window = app.windows.firstMatch.frame
            let bottom = app.buttons["native.subscription.save"].frame.minY
            return CGRect(x: window.minX, y: top, width: window.width, height: max(0, bottom - top))
        }
    }
    private func openOwner(_ app: XCUIApplication, fromList: Bool = false) {
        shellTabButton(.planning, in: app).tap()
        if fromList {
            let all = app.buttons["native.subscriptions.open"]
            for _ in 0..<5 { guard !all.exists || !all.isHittable else { break }; app.swipeUp() }
            XCTAssertTrue(all.waitForExistence(timeout: shellTimeout)); guard all.exists else { return }; all.tap()
        }
        let prefix = fromList ? "native.subscriptions.row." : "native.subscription.row."
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
        for _ in 0..<5 { guard !rows.firstMatch.exists || !rows.firstMatch.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(rows.count, 1)
        guard rows.firstMatch.exists else { return }; rows.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.subscription.detail").waitForExistence(timeout: shellTimeout))
    }
    private func reviewAndSave(_ app: XCUIApplication, normalized: String, button: String) async {
        let save = app.buttons[button]
        let reviewReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(reviewReady); guard reviewReady else { return }; save.tap()
        let lifecycle = button == "native.subscription.lifecycle.save"
        if !lifecycle {
            let price = app.shellElement("native.subscription.proposed.price")
            XCTAssertTrue(price.waitForExistence(timeout: shellTimeout), "The review shows the price first.")
            openAllDetails(app, id: "native.subscription.review.allDetails")
        }
        let values = app.descendants(matching: .any).matching(identifier: "native.subscription.proposed.normalized")
        for _ in 0..<12 {
            guard !values.firstMatch.exists else { break }
            app.swipeUp()
        }
        XCTAssertTrue(values.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(values.allElementsBoundByIndex.contains { hasAmount($0.label, value: normalized) })
        capture(app, name: "Subscription proposed review normalized" + normalized)
        if !lifecycle { closeAllDetails(app) }
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }; save.tap()
        if lifecycle {
            XCTAssertTrue(app.shellElement("native.subscription.saved").waitForExistence(timeout: shellTimeout))
        } else {
            XCTAssertTrue(
                app.shellElement("native.subscription.form").waitForNonExistence(timeout: shellTimeout),
                "The form closes after the save.")
        }
        capture(app, name: "Accepted noncash subscription")
    }
    private func openAllDetails(_ app: XCUIApplication, id: String = "native.subscription.allDetails") {
        let link = app.buttons[id]
        for _ in 0..<12 { guard !link.exists || !link.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(link.waitForExistence(timeout: shellTimeout)); guard link.exists else { return }
        link.tap()
    }
    private func closeAllDetails(_ app: XCUIApplication) {
        let back = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: shellTimeout)); back.tap()
    }
    private func expectCost(_ app: XCUIApplication, normalized: String) {
        openAllDetails(app)
        defer { closeAllDetails(app) }
        let value = app.shellElement("native.subscription.normalized")
        for _ in 0..<12 { guard !value.exists else { break }; app.swipeUp() }
        XCTAssertTrue(value.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(hasAmount(value.label, value: normalized))
        let actual = app.shellElement("native.subscription.actual")
        for _ in 0..<12 { guard !actual.exists else { break }; app.swipeDown() }
        XCTAssertTrue(actual.exists)
        XCTAssertTrue(hasAmount(actual.label, value: "0"))
    }
    private func finish(_ app: XCUIApplication) async {
        let done = app.buttons["native.subscription.done"]
        guard done.waitForExistence(timeout: 2) else { return }
        let window = app.windows.firstMatch
        for _ in 0..<30 {
            guard !done.exists || !done.isHittable || done.frame.maxY > window.frame.maxY - 40 else { break }
            app.swipeUp()
        }
        let ready = await waitForNativeAction(done, in: app)
        XCTAssertTrue(ready); guard ready else { return }; done.tap()
    }
    private func hasAmount(_ label: String, value: String) -> Bool {
        label.range(of: "(?<![0-9])" + value + "(?:\\.00)?(?![0-9])", options: .regularExpression) != nil
    }
    private func capture(_ app: XCUIApplication, name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot()); screenshot.name = name
        screenshot.lifetime = .keepAlways; add(screenshot)
    }

}

private enum NativeSubscriptionFixtureFailure: Error {
    case inputCompletionFailed
    case annualCycleUnavailable
    case annualOwnerUnavailable
}
