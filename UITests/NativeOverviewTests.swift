import XCTest

/// Real local stores. Each test owns its store identity and keeps it across relaunch.
@MainActor
final class NativeOverviewTests: XCTestCase {
    func testOverviewChartModeAndCustomizationSurviveRelaunch() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(arguments)
        await createAccount(app)
        let mode = app.segmentedControls["native.overview.mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout), "Overview must expose both real chart modes.")
        guard mode.exists else { return }
        mode.buttons["Flow"].tap()
        XCTAssertTrue(app.shellElement("native.overview.flow").waitForExistence(timeout: shellTimeout))
        let summary = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Difference")).firstMatch
        XCTAssertTrue(summary.exists)
        summary.tap()
        let report = app.shellElement("native.overview.cashFlow.report")
        XCTAssertTrue(report.waitForExistence(timeout: shellTimeout))
        let reportMode = report.segmentedControls["native.overview.mode"]
        XCTAssertEqual(reportMode.buttons["Flow"].value as? String, "1")
        reportMode.buttons["Over time"].tap()
        XCTAssertTrue(
            report.descendants(matching: .any)["native.overview.dailyChart"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertEqual(mode.buttons["Over time"].value as? String, "1")
        mode.buttons["Flow"].tap()
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForExistence(timeout: shellTimeout))
        app.buttons["native.overview.hide.week"].tap()
        app.buttons["native.overview.customize.done"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(mode.buttons["Flow"].value as? String, "1")
        XCTAssertFalse(app.buttons["native.overview.tile.week"].exists)
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        XCTAssertTrue(app.buttons["native.overview.show.week"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.overview.show.week"].tap()
        app.buttons["native.overview.customize.cancel"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.overview.tile.week"].exists)
    }

    func testFirstLaunchDemoIsSeparateAndStartOwnDataPersists() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        let banner = app.staticTexts["native.overview.demo.label"]
        XCTAssertTrue(banner.waitForExistence(timeout: shellTimeout))
        guard banner.exists else { return }
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.setup.save"].exists)
        app.buttons["native.overview.demo.startOwn"].tap()
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(banner.exists)
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(banner.exists)
    }

    func testRelaunchKeepsReplacementExampleBookAndAcceptedRecord() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        guard await replaceInitialExampleBook(in: app) else { return }
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        guard name.exists else { return }
        name.tap(); name.typeText("Replacement example account")
        let opening = app.textFields["native.setup.opening"]
        opening.tap(); opening.typeText("100")
        let save = app.buttons["native.setup.save"]
        guard await waitForNativeAction(save, in: app) else { XCTFail("Account review must be ready"); return }
        save.tap()
        XCTAssertTrue(app.buttons["shell.toolbar.add"].waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.add"].tap()
        XCTAssertTrue(app.buttons["native.entry.manual"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.manual"].tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        app.buttons["Replacement example account · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        amount.tap(); amount.typeText("12.50")
        app.buttons["native.entry.inputDone"].tap()
        let note = app.textFields["native.entry.note"]
        note.tap(); note.typeText("Replacement book accepted expense")
        app.buttons["native.entry.inputDone"].tap()
        let commit = app.buttons["native.entry.save"]
        guard await waitForNativeAction(commit, in: app) else { XCTFail("Expense review must be ready"); return }
        commit.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].exists)
        XCTAssertTrue(app.buttons["shell.toolbar.avatar"].label.contains("Replacement example book"))
        app.shellRootControl(.transactions).tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue(rows.firstMatch.label.contains("Replacement book accepted expense"))
        XCTAssertTrue(rows.firstMatch.label.contains("12.50"))
        capture(app, name: "Replacement example book survives relaunch without seeding")
    }

    func testPopulatedDemoSourcesTilesAndContextRoutes() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        capture(app, name: "Overview loaded English")
        let slider = app.sliders["native.overview.daySelection"]
        reveal(slider, in: app)
        slider.adjust(toNormalizedSliderPosition: 1)
        let records = app.buttons["native.overview.day.records"]
        XCTAssertTrue(records.waitForExistence(timeout: shellTimeout))
        reveal(records, in: app); records.tap()
        XCTAssertTrue(app.shellElement("native.overview.sources").waitForExistence(timeout: shellTimeout))
        XCTAssertGreaterThan(
            app.buttons.matching(
                NSPredicate(
                    format: "identifier BEGINSWITH %@",
                    "native.overview.source.")
            ).count, 0)
        app.navigationBars.buttons.firstMatch.tap()
        for key in ["week", "topSpending", "netWorth", "liabilities", "assets", "goals"] {
            let tile = app.buttons["native.overview.tile." + key]
            reveal(tile, in: app); tile.tap()
            XCTAssertTrue(app.navigationBars.buttons.firstMatch.waitForExistence(timeout: shellTimeout))
            capture(app, name: "Overview detail " + key)
            app.navigationBars.buttons.firstMatch.tap()
        }
        let trip = app.buttons["native.overview.trip.card"]
        reveal(trip, in: app); capture(app, name: "Overview trip and insight")
        trip.tap()
        XCTAssertTrue(app.shellElement("native.overview.trip.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.overview.trip.link"].exists)
        app.navigationBars.buttons.firstMatch.tap()
        let insight = app.buttons["native.overview.insight.open"]
        reveal(insight, in: app); insight.tap()
        XCTAssertTrue(app.buttons["native.overview.insight.edit"].waitForExistence(timeout: shellTimeout))
    }

    func testDemoRussianLargestTextAndHiddenAmounts() {
        let app = launchShell(
            ShellLaunch.russian + ShellLaunch.largestText
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        capture(app, name: "Overview Russian AX5")
        let hidden = shellContextItem(.overview, in: app)
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout)); hidden.tap()
        capture(app, name: "Overview hidden Russian AX5")
        XCTAssertFalse(app.sliders["native.overview.daySelection"].exists)
        XCTAssertFalse(app.staticTexts["Housing"].exists)
        let week = app.buttons["native.overview.tile.week"]
        reveal(week, in: app)
        capture(app, name: "Overview hidden tile Russian AX5")
        XCTAssertGreaterThan(week.frame.width, app.frame.width * 0.65)
    }

    func testOptionalBlocksOpenTheirCreationEditors() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        for kind in ["budget", "subscriptions", "debt"] {
            let add = app.buttons["native.overview.add." + kind]
            reveal(add, in: app); add.tap()
        }
        app.buttons["native.overview.customize.done"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
        for (kind, form, title) in [
            ("budget", "budget", "New budget"), ("subscriptions", "subscription", "New subscription"),
            ("debt", "debt", "New debt"),
        ] {
            let create = app.buttons["native.overview.new." + kind]
            reveal(create, in: app); create.tap()
            XCTAssertTrue(app.shellElement("native." + form + ".form").waitForExistence(timeout: shellTimeout))
            capture(app, name: "Overview creation " + kind)
            let cancel = app.navigationBars[title].buttons["Cancel"]
            guard await waitForNativeAction(cancel, in: app) else {
                XCTFail("The creation editor must provide Cancel"); return
            }
            cancel.tap()
            let discard = app.buttons["Discard changes"].firstMatch
            XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout)); discard.tap()
            XCTAssertTrue(app.navigationBars[title].waitForNonExistence(timeout: shellTimeout))
        }
    }

    func testDemoAuthenticationPreferenceDoesNotChangePersonalSetup() {
        let arguments =
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString,
                "-native-test-demo", "-native-test-auth", "authenticated",
            ]
        let app = launchShell(arguments)
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let lock = app.shellElement("native.settings.lock")
        XCTAssertTrue(lock.waitForExistence(timeout: shellTimeout))
        setShellSwitch(lock, to: "1")
        XCTAssertTrue(waitForShell(lock, property: "value", equals: "1"))
        app.shellElement("shell.sheet.close").tap()
        app.buttons["native.overview.demo.startOwn"].tap()
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.lock.title").exists)
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.lock.title").exists)
    }

    private func replaceInitialExampleBook(in app: XCUIApplication) async -> Bool {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let deletion = app.buttons["native.data.delete.open"]
        for _ in 0..<10 where !deletion.isHittable { app.swipeUp() }
        guard await waitForNativeAction(deletion, in: app) else {
            XCTFail("Deletion route must be ready"); return false
        }
        deletion.tap()
        let deletionReview = app.buttons["native.data.delete.review"]
        guard await waitForNativeAction(deletionReview, in: app) else {
            XCTFail("Deletion scope must be ready"); return false
        }
        deletionReview.tap()
        let confirmation = app.buttons["native.data.delete.requestConfirmation"]
        for _ in 0..<10 where !confirmation.isHittable { app.swipeUp() }
        guard await waitForNativeAction(confirmation, in: app) else {
            XCTFail("Deletion review must be ready"); return false
        }
        confirmation.tap()
        let confirm = app.buttons["native.data.delete.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.data.delete.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.data.delete.continue"].tap()
        let name = app.textFields["native.localBooks.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        guard name.exists else { return false }
        name.tap(); name.typeText("Replacement example book")
        let review = app.buttons["native.localBooks.create.review"]
        guard await waitForNativeAction(review, in: app) else { XCTFail("Space review must be ready"); return false }
        review.tap()
        let create = app.buttons["native.localBooks.create.confirm"]
        guard await waitForNativeAction(create, in: app) else { XCTFail("Space creation must be ready"); return false }
        create.tap()
        return app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<16 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists && element.isHittable)
    }
    private func capture(_ app: XCUIApplication, name: String) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name; image.lifetime = .keepAlways; add(image)
    }

    private func createAccount(_ app: XCUIApplication) async {
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Overview source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap(); opening.typeText("1000")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.buttons["shell.toolbar.add"].waitForExistence(timeout: shellTimeout))
    }
}
