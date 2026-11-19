import XCTest

@MainActor
final class NativePlanningDraftTests: XCTestCase {
    func testIncompleteBudgetPausesReopensAndSavesCorrectedInputOnce() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        guard await pauseIncompleteBudget(in: app) else { return }
        let name = app.textFields["native.budget.name"]
        let limit = app.textFields["native.budget.limit"]
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let draft = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.planning.draft."))
            .firstMatch
        lifeReveal(draft, in: app)
        XCTAssertTrue(draft.waitForExistence(timeout: shellTimeout)); guard draft.exists else { return }
        draft.tap()
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(name.value as? String, "Paused budget")
        XCTAssertEqual(limit.value as? String, "12.")
        keepRender("Exact incomplete budget after relaunch", in: app)
        let currency = app.shellElement("native.budget.currency")
        XCTAssertTrue((currency.label + (currency.value as? String ?? "")).contains("EUR"))
        limit.tap()
        await replaceSoftwareBudgetInput(limit, with: "20", previous: "12.", in: app)
        XCTAssertEqual(limit.value as? String, "20")
        let saveReady = await waitForNativeAction(app.buttons["native.budget.save"], in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        app.buttons["native.budget.save"].tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        keepRender("Corrected paused budget saved", in: app)
        app.buttons["native.budget.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let budgets = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row."))
        XCTAssertTrue(revealLazyRow(budgets.firstMatch, in: app), "The budget row is below the agenda and the lead.")
        XCTAssertEqual(budgets.count, 1)
        XCTAssertTrue(budgets.firstMatch.label.contains("Paused budget"))
        XCTAssertFalse(draft.exists)
        shellTabButton(.overview, in: app).tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("500.00"))
    }
    func testDeniedAndStaleDraftWritesKeepThePausedDraftUntilItIsDiscarded() async {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        guard await pauseIncompleteBudget(in: app) else { return }
        let limit = app.textFields["native.budget.limit"]
        let failure = app.staticTexts["Draft could not be kept. Keep this form open and try again."]
        for flag in ["-native-test-planning-draft-write-failure", "-native-test-planning-draft-stale-write"] {
            app.terminate(); app.launchArguments = args + [flag]; app.launch()
            guard openDraft(in: app) else { return }
            XCTAssertEqual(limit.value as? String, "12.", "\(flag): the paused draft must open unchanged.")
            limit.tap()
            await replaceSoftwareBudgetInput(limit, with: "20", previous: "12.", in: app)
            XCTAssertEqual(limit.value as? String, "20", "\(flag): the editor must keep its unsaved input.")
            // The report is the last section of a lazy form, so it exists only after the form scrolls to it.
            // The keyboard closes first, because a swipe on the keyboard does not scroll the form.
            let done = app.buttons["Done"].firstMatch
            if done.waitForExistence(timeout: shellTimeout) { done.tap() }
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
            for _ in 0..<8 where !failure.waitForExistence(timeout: 2) { app.swipeUp() }
            XCTAssertTrue(failure.exists, "\(flag): the form must report the write.")
            app.buttons["native.planning.pause"].tap()
            XCTAssertFalse(
                app.shellElement("native.budget.form").waitForNonExistence(timeout: 3),
                "\(flag): a failed pause must keep the form open.")
            keepRender("Failed draft write \(flag)", in: app)
        }
        app.terminate(); app.launchArguments = args; app.launch()
        guard openDraft(in: app) else { return }
        XCTAssertEqual(app.textFields["native.budget.name"].value as? String, "Paused budget")
        XCTAssertEqual(limit.value as? String, "12.", "The accepted prior draft must stay unchanged.")
        app.buttons["Cancel"].firstMatch.tap()
        // The dialog can list the button twice; only one copy is on screen.
        let discards = app.buttons.matching(NSPredicate(format: "label == %@", "Discard changes"))
        XCTAssertTrue(discards.firstMatch.waitForExistence(timeout: shellTimeout))
        let discard = (0..<discards.count).map { discards.element(boundBy: $0) }.first { $0.isHittable }
        XCTAssertNotNil(discard, "The dialog must offer Discard changes."); discard?.tap()
        XCTAssertTrue(app.shellElement("native.budget.form").waitForNonExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        XCTAssertTrue(rootMoreItemExists("native.budget.new", root: .planning, in: app))
        let prefix = NSPredicate(
            format: "identifier BEGINSWITH %@ OR identifier BEGINSWITH %@",
            "native.planning.draft.", "native.budget.row.")
        XCTAssertFalse(app.buttons.matching(prefix).firstMatch.exists, "Discard must leave no draft and no budget.")
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("500.00"), "Discard must not move cash: \(account.label).")
    }

    private func openDraft(in app: XCUIApplication) -> Bool {
        shellTabButton(.planning, in: app).tap()
        let draft = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.planning.draft."))
            .firstMatch
        lifeReveal(draft, in: app)
        XCTAssertTrue(draft.waitForExistence(timeout: shellTimeout)); guard draft.exists else { return false }
        draft.tap()
        return app.textFields["native.budget.limit"].waitForExistence(timeout: shellTimeout)
    }

    /// Sets up a 500 EUR account, then pauses a new budget with the name "Paused budget" and the raw limit "12.".
    private func pauseIncompleteBudget(in app: XCUIApplication) async -> Bool {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Planning source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return false }
        app.textFields["native.setup.opening"].typeText("500")
        let setupReady = await waitForNativeAction(
            app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return false }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let newBudget = revealRootMoreItem("native.budget.new", in: app)
        XCTAssertTrue(newBudget.waitForExistence(timeout: shellTimeout)); guard newBudget.exists else { return false }
        newBudget.tap()
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Paused budget")
        await selectNativeBudgetEuro(after: name, raw: "Paused budget", in: app)
        let limit = app.textFields["native.budget.limit"]
        XCTAssertTrue(limit.waitForExistence(timeout: shellTimeout)); limit.tap()
        XCTAssertTrue(app.keyboards.keys["1"].waitForExistence(timeout: shellTimeout)); limit.typeText("12.")
        await completeNativeBudgetInput(limit, raw: "12.", in: app, numeric: true)
        XCTAssertFalse(app.buttons["native.budget.save"].isEnabled)
        keepRender("Incomplete budget before pause", in: app)
        let pause = app.buttons["native.planning.pause"]
        let pauseReady = await waitForNativeAction(pause, in: app)
        XCTAssertTrue(pauseReady); guard pauseReady else { return false }
        pause.tap()
        XCTAssertTrue(app.shellElement("native.budget.form").waitForNonExistence(timeout: shellTimeout))
        // New budget is an item of More, so the closed menu does not show it on the root.
        XCTAssertTrue(rootMoreItemExists("native.budget.new", root: .planning, in: app))
        XCTAssertFalse(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
                .exists)
        return true
    }

    private func keepRender(_ name: String, in app: XCUIApplication) {
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = name; capture.lifetime = .keepAlways; add(capture)
    }
}
