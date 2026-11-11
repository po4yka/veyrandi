import XCTest

@MainActor
final class NativeSubscriptionTests: XCTestCase {
    func testSubscriptionOwnerCreationIsReachableFromAcceptedPlanningSpace() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Subscription cash")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.subscription.new"]
        for _ in 0..<4 where !create.exists || !create.isHittable { app.swipeUp() }
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Subscription owner route after accepted original cash500"
        hierarchy.lifetime = .keepAlways; add(hierarchy)
        guard create.exists else { return }; create.tap()
        chooseCustomSubscription(app)
        XCTAssertTrue(app.textFields["native.subscription.name"].waitForExistence(timeout: shellTimeout))
    }
    func testAnnualOwnerDatedEditAndLocalRenewalPausePreserveCashAcrossRelaunch() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await setup(app)
        let (amount, _) = try await createAnnualOwner(app)
        await reviewAndSave(app, normalized: "10", button: "native.subscription.save")
        await finish(app)
        app.terminate(); app.launchArguments = args; app.launch(); openOwner(app)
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
        app.terminate(); app.launchArguments = args; app.launch(); openOwner(app)
        expectCost(app, normalized: "15")
        let pause = app.buttons["native.subscription.lifecycle.pause"]
        for _ in 0..<10 where !pause.exists || !pause.isHittable { app.swipeUp() }
        XCTAssertTrue(pause.exists); guard pause.exists else { return }; pause.tap()
        await reviewAndSave(app, normalized: "15", button: "native.subscription.lifecycle.save")
        await finish(app)
        app.terminate(); app.launchArguments = args; app.launch(); openOwner(app)
        expectCost(app, normalized: "15")
        XCTAssertTrue(hasAmount(app.shellElement("native.subscription.scheduled").label, value: "0"))
        try await assertSubscriptionFactsContrast(in: app)
        capture(app, name: "Retained local paused renewals; normalized15; recorded0")
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("500.00"))
    }
    /// Archive keeps the owner in Planning with a note and takes away Edit; Restore brings both back. Cash stays.
    func testArchivedSubscriptionStaysReadOnlyAcrossRelaunchUntilItIsRestored() async throws {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await setup(app)
        _ = try await createAnnualOwner(app)
        await reviewAndSave(app, normalized: "10", button: "native.subscription.save")
        await finish(app)
        app.terminate(); app.launchArguments = args; app.launch(); openOwner(app)
        await lifecycle("archive", app: app)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        // Planning lists active subscriptions; an archived one is on the All subscriptions page (task 4.2i).
        let all = app.buttons["native.subscriptions.open"]
        for _ in 0..<5 where !all.exists || !all.isHittable { app.swipeUp() }
        XCTAssertTrue(all.waitForExistence(timeout: shellTimeout)); all.tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.subscriptions.row."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Archived"), "The row names the archive: \(row.label).")
        row.tap()
        XCTAssertTrue(app.shellElement("native.subscription.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Archived local tracking"].firstMatch.exists)
        XCTAssertFalse(app.buttons["native.subscription.edit"].exists, "An archived owner cannot be edited.")
        XCTAssertFalse(app.buttons["native.subscription.lifecycle.pause"].exists)
        expectCost(app, normalized: "10")
        capture(app, name: "Archived subscription after relaunch")
        await lifecycle("restore", app: app)
        app.terminate(); app.launchArguments = args; app.launch(); openOwner(app)
        XCTAssertFalse(app.staticTexts["Archived local tracking"].firstMatch.exists)
        XCTAssertTrue(app.buttons["native.subscription.edit"].waitForExistence(timeout: shellTimeout))
        expectCost(app, normalized: "10")
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("500.00"))
    }
    /// A subscription stores an expense category (owner decision 2026-11-08): Details names it after a relaunch.
    func testStoredCategoryShowsInDetailsAcrossARelaunch() async throws {
        try await categoryJourney(ShellLaunch.english, years: "Years", done: "Done", name: "EN")
    }
    /// The category mark and the Details row in Russian, in dark mode, at the largest text size (task 4.6).
    func testStoredCategoryInRussianDarkAtTheLargestTextSize() async throws {
        let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        try await categoryJourney(
            ShellLaunch.russian + largest, years: "Годы", done: "Готово", name: "RU dark AX5", dark: "Тёмная")
    }
    private func categoryJourney(
        _ language: [String], years: String, done: String, name: String, dark: String? = nil
    ) async throws {
        let args = language + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        await setup(app)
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
        // The picker is in the last section of a lazy form, so it exists only after the form scrolls to it.
        let picker = app.buttons["native.subscription.category"]
        let form = app.collectionViews["native.subscription.form"]
        for _ in 0..<12 where !picker.exists || !picker.isHittable { form.swipeUp() }
        lifeChoose(picker, option: NSPredicate(format: "label == %@", "Streaming"), in: app)
        await reviewAndSave(app, normalized: "10", button: "native.subscription.save")
        await finish(app)
        openOwner(app)
        capture(app, name: "\(name) subscription header with the category mark")
        let category = app.shellElement("native.subscription.details.category")
        // At the largest text size, Details is far down the page.
        for _ in 0..<30 where !category.exists || !category.isHittable { app.swipeUp() }
        lifeWaitLabel(category, contains: "Streaming", "Details names the stored category.")
        capture(app, name: "\(name) subscription with a stored category")
        app.terminate(); app.launchArguments = args; app.launch(); openOwner(app)
        for _ in 0..<30 where !category.exists || !category.isHittable { app.swipeUp() }
        lifeWaitLabel(category, contains: "Streaming", "The category survives a relaunch.")
    }
    /// The example subscriptions charge first after the example day, and an unchanged edit still saves.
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
        let saved = app.shellElement("native.subscription.saved")
        for _ in 0..<2 where !saved.exists {
            let ready = await waitForNativeAction(save, in: app)
            XCTAssertTrue(ready); guard ready else { return }; save.tap()
            _ = saved.waitForExistence(timeout: 3)
        }
        XCTAssertFalse(
            app.staticTexts["Check the subscription fields and current source. Your entries remain available."]
                .exists, "The review must accept an unchanged edit.")
        XCTAssertTrue(saved.waitForExistence(timeout: shellTimeout), "The unchanged edit must save.")
    }
    private func lifecycle(_ choice: String, app: XCUIApplication) async {
        let button = app.buttons["native.subscription.lifecycle.\(choice)"]
        for _ in 0..<10 where !button.exists || !button.isHittable { app.swipeUp() }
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
        let create = app.buttons["native.subscription.new"]
        for _ in 0..<4 where !create.exists || !create.isHittable { app.swipeUp() }
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        guard create.exists else { throw NativeSubscriptionFixtureFailure.annualOwnerUnavailable }; create.tap()
        chooseCustomSubscription(app)
        let name = app.textFields["native.subscription.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Annual service")
        app.shellElement("native.subscription.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let amount = app.textFields["native.subscription.amount"]
        amount.tap(); amount.typeText("120")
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
        // A short held drag: a full swipe can carry the row past the area between the bar and the footer.
        // At the largest text size a control can fill the start point and keep the drag, so the start point changes.
        for step in 0..<60 where !cycle.exists || !cycle.isHittable || cycle.frame.maxY >= footer.frame.minY {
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
    private func setup(_ app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Subscription cash")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }
    private func openOwner(_ app: XCUIApplication) {
        shellTabButton(.planning, in: app).tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.subscription.row."))
        for _ in 0..<5 where !rows.firstMatch.exists || !rows.firstMatch.isHittable { app.swipeUp() }
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(rows.count, 1)
        guard rows.firstMatch.exists else { return }; rows.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.subscription.detail").waitForExistence(timeout: shellTimeout))
    }
    private func reviewAndSave(_ app: XCUIApplication, normalized: String, button: String) async {
        let save = app.buttons[button]
        let reviewReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(reviewReady); guard reviewReady else { return }; save.tap()
        let values = app.descendants(matching: .any).matching(identifier: "native.subscription.proposed.normalized")
        for _ in 0..<12 where !values.firstMatch.exists {
            app.collectionViews[
                button == "native.subscription.lifecycle.save"
                    ? "native.subscription.lifecycle.form" : "native.subscription.form"
            ].swipeUp()
        }
        XCTAssertTrue(values.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(values.allElementsBoundByIndex.contains { hasAmount($0.label, value: normalized) })
        capture(app, name: "Subscription proposed review normalized" + normalized)
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }; save.tap()
        XCTAssertTrue(app.shellElement("native.subscription.saved").waitForExistence(timeout: shellTimeout))
        capture(app, name: "Accepted noncash subscription")
    }
    private func expectCost(_ app: XCUIApplication, normalized: String) {
        let value = app.shellElement("native.subscription.normalized")
        for _ in 0..<12 where !value.exists { app.swipeUp() }
        XCTAssertTrue(value.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(hasAmount(value.label, value: normalized))
        let actual = app.shellElement("native.subscription.actual")
        for _ in 0..<12 where !actual.exists { app.swipeDown() }
        XCTAssertTrue(actual.exists)
        XCTAssertTrue(hasAmount(actual.label, value: "0"))
    }
    private func finish(_ app: XCUIApplication) async {
        let done = app.buttons["native.subscription.done"]
        // The saved page is long at the largest text size; the whole button must be on the screen.
        let window = app.windows.firstMatch
        for _ in 0..<30 where !done.exists || !done.isHittable || done.frame.maxY > window.frame.maxY - 40 {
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
