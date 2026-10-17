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
        XCTAssertTrue(reportMode.buttons["Flow"].isSelected)
        reportMode.buttons["Over time"].tap()
        XCTAssertTrue(
            report.descendants(matching: .any)["native.overview.dailyChart"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(mode.buttons["Over time"].isSelected)
        mode.buttons["Flow"].tap()
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForExistence(timeout: shellTimeout))
        app.buttons["native.overview.hide.week"].tap()
        app.buttons["native.overview.customize.done"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(mode.buttons["Flow"].isSelected)
        XCTAssertFalse(app.buttons["native.overview.tile.week"].exists)
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        let showWeek = app.buttons["native.overview.show.week"]
        reveal(showWeek, in: app); XCTAssertTrue(showWeek.exists)
        showWeek.tap()
        app.buttons["native.overview.customize.cancel"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.overview.tile.week"].exists)
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        reveal(showWeek, in: app)
        XCTAssertTrue(showWeek.exists, "Cancel must keep the accepted hidden block.")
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
        let currentMonth = Date().formatted(.dateTime.locale(Locale(identifier: "en_US_POSIX")).year().month(.wide))
        let period = app.staticTexts["native.overview.period"]
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(period, property: "label", equals: currentMonth))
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
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        await assertReplacementOverview(in: app)
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].exists)
        XCTAssertTrue(app.buttons["shell.toolbar.avatar"].label.contains("Replacement example book"))
        await assertReplacementOverview(in: app)
        app.shellRootControl(.transactions).tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue(rows.firstMatch.label.contains("Replacement book accepted expense"))
        XCTAssertTrue(rows.firstMatch.label.contains("12.50"))
        capture(app, name: "Replacement example book survives relaunch without seeding")
    }

    private func assertReplacementOverview(in app: XCUIApplication) async {
        let currentMonth = Date().formatted(.dateTime.locale(Locale(identifier: "en_US_POSIX")).year().month(.wide))
        let period = app.staticTexts["native.overview.period"]
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(period, property: "label", equals: currentMonth))
        let difference = app.buttons["summary.difference"]
        XCTAssertTrue(difference.waitForExistence(timeout: shellTimeout))
        let accepted = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", "Difference, −€12.50,"), object: difference)
        let result = await XCTWaiter.fulfillment(of: [accepted], timeout: shellTimeout)
        XCTAssertEqual(
            result, .completed, "An opening balance is not income; the only expense makes Difference −€12.50.")
        XCTAssertTrue(difference.label.contains("Difference, −€12.50,"))
        XCTAssertFalse(difference.label.contains("Unavailable"))
        XCTAssertFalse(difference.label.contains("Incomplete"))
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

    func testTripCreationEditingAndAcceptedLinksSurviveRelaunch() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        openOverviewTrips(in: app)
        app.buttons["native.overview.trip.new"].tap()
        let editor = "native.overview.trip.editor"
        enterOverviewText("Lake weekend", field: "native.overview.trip.name", editor: editor, in: app, replacing: false)
        enterOverviewText("250", field: "native.overview.trip.budget", editor: editor, in: app, replacing: false)
        let link = app.shellElement(editor).buttons["native.overview.trip.link"]
        revealOverviewEditor(link, editor: editor, in: app); link.tap()
        let source = app.switches.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND label CONTAINS %@ AND label CONTAINS %@",
                "native.overview.trip.link.", "Expense", "702.00")
        ).firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(source.value as? String, "0")
        let sourceIdentity = source.identifier
        setShellSwitch(source, to: "1")
        XCTAssertEqual(source.value as? String, "1")
        app.navigationBars["Link existing records"].buttons.firstMatch.tap()
        await saveOverviewEditor("native.overview.trip.save", editor: editor, in: app)
        let trip = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Lake weekend")).firstMatch
        XCTAssertTrue(trip.waitForExistence(timeout: shellTimeout)); trip.tap()
        XCTAssertTrue(app.shellElement("native.overview.trip.detail").waitForExistence(timeout: shellTimeout))
        app.buttons["native.overview.trip.edit"].tap()
        enterOverviewText("Lake weekend revised", field: "native.overview.trip.name", editor: editor, in: app)
        enterOverviewText("350.25", field: "native.overview.trip.budget", editor: editor, in: app)
        await saveOverviewEditor("native.overview.trip.save", editor: editor, in: app)
        XCTAssertTrue(app.navigationBars["Lake weekend revised"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["€350.25"].waitForExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        openOverviewTrips(in: app)
        let restored = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Lake weekend revised")).firstMatch
        XCTAssertTrue(restored.waitForExistence(timeout: shellTimeout)); restored.tap()
        XCTAssertTrue(app.navigationBars["Lake weekend revised"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["€350.25"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.overview.trip.edit"].tap()
        for (field, value) in [("name", "Lake weekend revised"), ("budget", "350.25")] {
            let input = app.textFields["native.overview.trip." + field]
            revealOverviewEditor(input, editor: editor, in: app)
            XCTAssertEqual(input.value as? String, value, "Accepted trip edits must survive relaunch.")
        }
        let restoredLink = app.shellElement(editor).buttons["native.overview.trip.link"]
        revealOverviewEditor(restoredLink, editor: editor, in: app); restoredLink.tap()
        let restoredSource = app.switches[sourceIdentity]
        XCTAssertTrue(restoredSource.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(
            restoredSource.value as? String, "1", "The same accepted event must remain linked after relaunch.")
        capture(app, name: "Native trip retains edited budget and accepted event link")
    }

    func testWorkInsightEditedInputsAndCalculatedHoursSurviveRelaunch() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let insight = app.buttons["native.overview.insight.open"]
        revealNativeOverview(insight, in: app); insight.tap()
        XCTAssertTrue(app.buttons["native.overview.insight.edit"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.overview.insight.edit"].tap()
        let editor = "native.overview.insight.editor"
        for (field, value) in [("name", "Studio laptop"), ("cost", "900"), ("pay", "3000"), ("paidHours", "120")] {
            enterOverviewText(value, field: "native.overview.insight." + field, editor: editor, in: app)
        }
        await saveOverviewEditor("native.overview.insight.save", editor: editor, in: app)
        let hours = app.shellElement("native.overview.insight.hours")
        XCTAssertTrue(hours.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(hours, property: "label", equals: "36"))
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        revealNativeOverview(insight, in: app)
        XCTAssertTrue(insight.label.contains("Studio laptop")); insight.tap()
        XCTAssertTrue(hours.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(hours, property: "label", equals: "36"))
        app.buttons["native.overview.insight.edit"].tap()
        for (field, value) in [("name", "Studio laptop"), ("cost", "900"), ("pay", "3000"), ("paidHours", "120")] {
            let input = app.textFields["native.overview.insight." + field]
            revealOverviewEditor(input, editor: editor, in: app)
            XCTAssertEqual(input.value as? String, value, "Accepted work-equivalent inputs must survive relaunch.")
        }
        capture(app, name: "Native work equivalent retains supplied inputs and exact 36 hours")
    }

    func testDemoRussianLargestTextAndHiddenAmounts() async {
        let app = launchShell(
            ShellLaunch.russian + ShellLaunch.largestText
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        dismissOverviewSidebar(in: app)
        capture(app, name: "Overview Russian AX5")
        let exampleDetails = app.buttons.containing(.staticText, identifier: "native.overview.demo.label").firstMatch
        XCTAssertTrue(exampleDetails.waitForExistence(timeout: shellTimeout))
        exampleDetails.tap()
        let startOwn = app.buttons["native.overview.demo.startOwn"]
        guard await waitForNativeAction(startOwn, in: app) else {
            XCTFail("The example exit must remain reachable at AX5"); return
        }
        capture(app, name: "Overview example exit Russian AX5")
        exampleDetails.tap()
        XCTAssertTrue(startOwn.waitForNonExistence(timeout: shellTimeout))
        let mode = app.buttons["native.overview.mode.overTime"]
        revealNativeOverview(mode, in: app); XCTAssertTrue(mode.exists)
        let hidden = shellContextItem(.overview, in: app)
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout)); hidden.tap()
        capture(app, name: "Overview hidden Russian AX5")
        XCTAssertFalse(app.sliders["native.overview.daySelection"].exists)
        XCTAssertFalse(app.staticTexts["Housing"].exists)
        let week = app.buttons["native.overview.tile.week"]
        reveal(week, in: app)
        capture(app, name: "Overview hidden tile Russian AX5")
        XCTAssertGreaterThan(week.frame.width, app.frame.width * 0.65)
        let goal = app.buttons["native.overview.tile.goals"]
        reveal(goal, in: app)
        XCTAssertTrue(goal.isHittable, "Hidden goal content must remain reachable.")
        XCTAssertFalse(goal.label.contains("Emergency fund"), "Hidden mode must conceal the supplied goal name.")
        let percentage = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^60\\s*%$")).firstMatch
        XCTAssertFalse(percentage.exists, "The separate accessible goal percentage must be absent when hidden.")
        capture(app, name: "Overview hidden goal Russian AX5")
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
            if element.exists && element.frame.maxY < app.frame.midY { app.swipeDown() } else { app.swipeUp() }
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

@MainActor
extension NativeOverviewTests {
    func testEmptyReplacementExampleKeepsExitBeforeFirstAccount() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        guard await replaceInitialExampleBook(in: app) else { return }
        XCTAssertTrue(app.buttons["EUR"].firstMatch.exists, "The replacement book must still need its first account.")
        let banner = app.staticTexts["native.overview.demo.label"]
        XCTAssertTrue(
            banner.waitForExistence(timeout: shellTimeout),
            "A mounted empty example book must retain its example label and exit during first-account setup.")
        let startOwn = app.buttons["native.overview.demo.startOwn"]
        let ready = await waitForNativeAction(startOwn, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        startOwn.tap()
        XCTAssertTrue(banner.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(banner.exists, "Starting personal setup must remain accepted after relaunch.")
    }

    func testLargestTextVerticalChartModesSelectAndSurviveRelaunch() {
        let arguments =
            ShellLaunch.english + ShellLaunch.largestText
            + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        dismissOverviewSidebar(in: app)
        let mode = app.shellElement("native.overview.mode")
        revealNativeOverview(mode, in: app)
        XCTAssertFalse(
            app.segmentedControls["native.overview.mode"].exists,
            "Accessibility text sizes must replace the segmented control with vertical native choices.")
        let overTime = app.buttons["native.overview.mode.overTime"]
        let flow = app.buttons["native.overview.mode.flow"]
        XCTAssertTrue(overTime.exists, "The native Over time choice must exist at AX5.")
        XCTAssertTrue(flow.exists, "The native Flow choice must exist at AX5.")
        guard overTime.exists && flow.exists else { return }
        let viewport = app.scrollViews["native.accounts"].frame.intersection(
            app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100))
        XCTAssertTrue(overTime.isHittable && viewport.contains(overTime.frame))
        XCTAssertTrue(flow.isHittable && viewport.contains(flow.frame))
        XCTAssertGreaterThanOrEqual(overTime.frame.height, 44)
        XCTAssertGreaterThanOrEqual(flow.frame.height, 44)
        XCTAssertLessThanOrEqual(overTime.frame.maxY, flow.frame.minY, "The mode choices must form separate rows.")
        XCTAssertEqual(overTime.label, "Over time")
        XCTAssertEqual(flow.label, "Flow")
        XCTAssertTrue(overTime.isSelected)
        XCTAssertFalse(flow.isSelected)
        capture(app, name: "English AX5 vertical chart choices with complete native targets")
        flow.tap()
        XCTAssertTrue(app.shellElement("native.overview.flow").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(flow.isSelected)
        XCTAssertFalse(overTime.isSelected)
        XCTAssertFalse(app.shellElement("native.overview.dailyChart").exists)
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        dismissOverviewSidebar(in: app)
        revealNativeOverview(mode, in: app)
        XCTAssertFalse(app.segmentedControls["native.overview.mode"].exists)
        XCTAssertTrue(flow.isSelected, "The accepted Flow choice must survive relaunch in the same isolated demo.")
        XCTAssertFalse(overTime.isSelected)
        XCTAssertTrue(app.shellElement("native.overview.flow").exists)
        XCTAssertTrue(overTime.isHittable)
        overTime.tap()
        XCTAssertTrue(app.shellElement("native.overview.dailyChart").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(overTime.isSelected)
        XCTAssertFalse(flow.isSelected)
        XCTAssertFalse(app.shellElement("native.overview.flow").exists)
    }

    /// Adds native caller coverage to the existing Overview boundary red; no separate red is claimed.
    func testCustomizationMenuAndNativeDragPersistOrder() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        guard await expectOverviewCustomizationOrder(["cashFlow", "week", "topSpending"], in: app) else { return }
        let week = overviewCustomizationRow("week", in: app)
        let menu = week.buttons["Move block"]
        guard await waitForNativeAction(menu, in: app) else { XCTFail("Week must expose its Move block menu"); return }
        menu.tap()
        let moveToTop = app.buttons["Move to top"]
        XCTAssertTrue(moveToTop.waitForExistence(timeout: shellTimeout))
        guard moveToTop.exists else { return }; moveToTop.tap()
        guard await expectOverviewCustomizationOrder(["week", "cashFlow", "topSpending"], in: app) else { return }
        let source = overviewCustomizationRow("topSpending", in: app)
        let handles = source.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Reorder"))
        XCTAssertTrue(handles.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(handles.count, 1, "Drag must use the native List reorder control in the exact source row.")
        guard handles.count == 1 else { capture(app, name: "Missing native Overview reorder handle"); return }
        let handle = handles.firstMatch
        guard await waitForNativeAction(handle, in: app) else {
            XCTFail("Native reorder handle must be hittable"); return
        }
        let destination = overviewCustomizationRow("cashFlow", in: app)
        XCTAssertTrue(destination.isHittable)
        capture(app, name: "Overview order after Move to top before native drag")
        handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
            forDuration: 0.6,
            thenDragTo: destination.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.2)),
            withVelocity: .slow, thenHoldForDuration: 0.1)
        let acceptedOrder = ["week", "topSpending", "cashFlow"]
        guard await expectOverviewCustomizationOrder(acceptedOrder, in: app) else { return }
        capture(app, name: "Overview order after native List drag")
        app.buttons["native.overview.customize.done"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        guard await expectOverviewCustomizationOrder(acceptedOrder, in: app) else { return }
        capture(app, name: "Accepted Overview menu and drag order survives relaunch")
        app.buttons["native.overview.customize.cancel"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
    }

    private func overviewCustomizationRow(_ kind: String, in app: XCUIApplication) -> XCUIElement {
        app.shellElement("native.overview.customization").cells.containing(
            .button, identifier: "native.overview.hide." + kind
        ).firstMatch
    }

    private func expectOverviewCustomizationOrder(_ kinds: [String], in app: XCUIApplication) async -> Bool {
        let list = app.shellElement("native.overview.customization")
        XCTAssertTrue(list.waitForExistence(timeout: shellTimeout))
        let rows = kinds.map { overviewCustomizationRow($0, in: app) }
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated {
                    guard rows.allSatisfy({ $0.exists && $0.isHittable && !$0.frame.isEmpty }) else { return false }
                    return zip(rows, rows.dropFirst()).allSatisfy { $0.frame.maxY <= $1.frame.minY }
                }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        if result != .completed {
            let hierarchy = XCTAttachment(string: "Expected native row order: \(kinds)\n" + app.debugDescription)
            hierarchy.name = "Overview reorder hierarchy"; hierarchy.lifetime = .keepAlways; add(hierarchy)
            capture(app, name: "Overview native row order failure")
        }
        XCTAssertEqual(result, .completed, "Native cells must appear in the exact requested relative order: \(kinds)")
        return result == .completed
    }
}

@MainActor
private extension NativeOverviewTests {
    func dismissOverviewSidebar(in app: XCUIApplication) {
        let root = shellTabButton(.overview, in: app)
        guard root.exists, root.elementType == .cell else { return }
        let toggle = app.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "ToggleSidebar")).firstMatch
        XCTAssertTrue(toggle.exists && toggle.isHittable)
        guard toggle.exists && toggle.isHittable else { return }
        toggle.tap()
        XCTAssertTrue(
            root.waitForNonExistence(timeout: shellTimeout),
            "The native sidebar must close before the single Overview content action.")
    }

    func openOverviewTrips(in app: XCUIApplication) {
        let trips = app.buttons["native.overview.trips.open"]
        revealNativeOverview(trips, in: app); trips.tap()
        XCTAssertTrue(app.buttons["native.overview.trip.new"].waitForExistence(timeout: shellTimeout))
    }

    func revealOverviewEditor(_ element: XCUIElement, editor: String, in app: XCUIApplication) {
        let form = app.shellElement(editor)
        XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
        func viewport() -> CGRect {
            var frame = form.frame.intersection(app.windows.firstMatch.frame)
            let keyboard = app.keyboards.firstMatch
            if keyboard.exists, keyboard.frame.intersects(frame) {
                frame.size.height = max(0, keyboard.frame.minY - frame.minY)
            }
            return frame.isNull || frame.isEmpty ? frame : frame.insetBy(dx: 0, dy: 4)
        }
        for _ in 0..<8 {
            let visible = viewport()
            guard !visible.isNull, !visible.isEmpty else { break }
            if element.exists {
                let target = element.frame
                if element.isHittable && visible.contains(target) { return }
                if target.minY < visible.minY {
                    form.swipeDown()
                } else if target.maxY > visible.maxY {
                    form.swipeUp()
                } else {
                    break
                }
            } else {
                form.swipeUp()
            }
        }
        if element.exists && element.isHittable && viewport().contains(element.frame) { return }
        let target = element.exists ? String(describing: element.frame) : "absent"
        let keyboard = app.keyboards.firstMatch
        let keyboardFrame = keyboard.exists ? String(describing: keyboard.frame) : "absent"
        let geometry = XCTAttachment(
            string: "editor: \(editor); form: \(form.frame); viewport: \(viewport()); "
                + "target: \(target); keyboard: \(keyboardFrame)\n" + app.debugDescription)
        geometry.name = "Unreachable Overview editor control geometry and hierarchy"
        geometry.lifetime = .keepAlways; add(geometry)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Unreachable Overview editor control"
        screenshot.lifetime = .keepAlways; add(screenshot)
        XCTAssertTrue(
            element.exists && element.isHittable && viewport().contains(element.frame),
            "The editor control must be visible inside its current form above the keyboard.")
    }

    func enterOverviewText(
        _ value: String, field: String, editor: String, in app: XCUIApplication, replacing: Bool = true
    ) {
        let input = app.textFields[field]
        revealOverviewEditor(input, editor: editor, in: app); input.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        if replacing {
            input.press(forDuration: 1)
            let selectAll = app.menuItems["Select All"]
            XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); selectAll.tap()
        }
        input.typeText(value)
        XCTAssertEqual(input.value as? String, value)
        let done = app.buttons[field + ".done"]
        let ready = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND hittable == true"), object: done)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: shellTimeout), .completed)
        done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
    }

    func saveOverviewEditor(_ saveID: String, editor: String, in app: XCUIApplication) async {
        let save = app.buttons[saveID]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        XCTAssertTrue(
            app.shellElement(editor).waitForNonExistence(timeout: shellTimeout),
            "The editor dismisses only after durable Overview acceptance.")
    }
}
