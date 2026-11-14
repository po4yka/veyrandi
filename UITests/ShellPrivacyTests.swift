import XCTest

@MainActor
final class ShellPrivacyTests: XCTestCase {
    func testSettingsScopesUseRussianAtLargestTextSize() async throws {
        let appearance = try ShellSystemAppearance()
        defer { appearance.restore() }
        try appearance.set(.light)
        let app = await launchAcceptedShell(ShellLaunch.russian + ShellLaunch.largestText)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let labels = [
            ("space", "Это пространство"), ("personHere", "Вы в этом пространстве"),
            ("personAll", "Вы во всех пространствах"),
        ]
        for (identifier, expected) in labels {
            let header = app.staticTexts["native.settings.scope.\(identifier)"]
            showCoreControl(header, in: app, completeFrame: true)
            XCTAssertEqual(header.label, expected)
            XCTAssertTrue(app.windows.firstMatch.frame.contains(header.frame))
            captureCore(app, "Russian Settings scope \(identifier) AX5")
        }
        let books = app.buttons["native.settings.localBooks"]
        showCoreControl(books, in: app)
        XCTAssertTrue(books.exists && books.isHittable)
        XCTAssertFalse(app.staticTexts["Data"].exists)
    }

    func testAuthenticationExplanationMeetsNativeLightContrastFloor() async throws {
        try await assertSettingsCaptionContrast(
            "Restarting the app always locks it. System authentication restores your page and draft.",
            name: "Settings authentication explanation")
    }

    func testHideAmountsFooterMeetsNativeLightContrastFloor() async throws {
        try await assertSettingsCaptionContrast(
            "Hides amounts across the app. The setting resets when the app restarts.",
            name: "Settings Hide amounts footer")
    }

    func testMoreMenuKeepsPrivacyFirstAndOnlyOverviewAddsCustomization() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let amounts = openShellMoreMenu(root: root, in: app)
            XCTAssertEqual(amounts.label, "Hide amounts", "The first item must be Hide amounts on \(root).")
            assertMoreMenuItems(root: root, in: app)
            dismissShellMenu(amounts, root: root, in: app)
        }
    }

    private func assertMoreMenuItems(root: ShellRoot, in app: XCUIApplication) {
        let menu = app.collectionViews.containing(.button, identifier: "shell.more.amounts").firstMatch
        let privacy = menu.buttons["shell.more.amounts"].label
        XCTAssertTrue(["Hide amounts", "Show amounts"].contains(privacy))
        var expected = [("shell.more.amounts", privacy)]
        if root == .overview { expected.append(("native.overview.customize", "Customize Overview")) }
        // The accepted shell has one account and no record, so Export these records and Reorder accounts are absent.
        if root == .transactions {
            expected.append(("native.transactions.select", "Select"))
            expected.append(("native.transactions.filters", "Filters"))
            expected.append(("native.transactions.import", "Import statement"))
            expected.append(("shell.more.calendar", "Calendar"))
            expected.append(("shell.more.trash", "Trash"))
        }
        if root == .capital {
            expected.append(("shell.more.accounts", "Accounts"))
            expected.append(("shell.more.portfolio", "Portfolio"))
            expected.append(("native.investment.new", "New investment holding"))
            expected.append(("native.noncash.new.asset", "New asset"))
            expected.append(("native.debt.new", "New debt"))
            expected.append(("native.noncash.new.liability", "New liability"))
            expected.append(("native.capital.snapshot.save", "Save snapshot"))
            expected.append(("native.growth.open", "Growth scenario"))
            expected.append(("native.accounts.add", "Add account"))
        }
        if root == .planning {
            expected.append(("shell.more.calendar", "Month calendar"))
            expected.append(("shell.more.plans", "Plans"))
            expected.append(("shell.more.purchases", "Purchase decisions"))
            expected.append(("native.budget.new", "Set a budget"))
            expected.append(("native.budget.cash.new", "New cash budget"))
            expected.append(("native.subscription.new", "Add subscription"))
            expected.append(("native.repeating.new", "New repeating payment"))
            expected.append(("native.goal.new", "New goal"))
            expected.append(("native.planning.more.purchase", "New purchase"))
            expected.append(("native.planning.more.expense", "New expense or event"))
        }
        if root == .analytics {
            expected.append(("shell.more.categories", "Categories report"))
            expected.append(("native.analytics.comparePeriods", "Compare periods"))
            expected.append(("native.analytics.placesReport", "Places report"))
        }
        XCTAssertEqual(menu.cells.count, expected.count, "The More menu must keep its exact commands on \(root).")
        guard menu.cells.count == expected.count else { return }
        for (index, command) in expected.enumerated() {
            let buttons = menu.cells.element(boundBy: index).buttons
            XCTAssertEqual(buttons.count, 1, "Each menu cell must expose one command.")
            XCTAssertEqual(buttons.matching(identifier: command.0).count, 1, "Wrong command order on \(root).")
            XCTAssertEqual(menu.buttons.matching(identifier: command.0).count, 1, "Duplicate command on \(root).")
            XCTAssertEqual(buttons.firstMatch.label, command.1)
        }
        if root != .overview {
            XCTAssertEqual(menu.buttons.matching(identifier: "native.overview.customize").count, 0)
        }
    }

    func testChoosingHideAmountsInMoreClosesTheMenuAndFlipsTheItemOnEveryRoot() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        // The roots alternate between hiding and showing. So each choice is read on the next root, the symbol shows
        // the state, and every choice closes the menu. The last choice (Analytics) hides amounts.
        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let hiding = root.rawValue.isMultiple(of: 2)
            let item = openShellMoreMenu(root: root, in: app)
            XCTAssertEqual(item.label, hiding ? "Hide amounts" : "Show amounts", "Wrong label on \(root).")
            XCTAssertEqual(
                item.images.firstMatch.identifier, hiding ? "eye" : "eye.slash",
                "The symbol must show the amounts state on \(root).")
            assertMoreMenuItems(root: root, in: app)
            chooseShellMenuItem(item, root: root)
        }

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let item = openShellMoreMenu(root: root, in: app)
            XCTAssertEqual(item.label, "Show amounts", "Amounts are hidden, so \(root) must offer Show amounts.")
            assertMoreMenuItems(root: root, in: app)
            dismissShellMenu(item, root: root, in: app)
        }
    }

    func testContextItemShowsTheNextActionWithAnotherSymbol() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        // Overview, Planning, and Capital hold the Hide amounts item. Each root flips it, and the label on the next
        // root shows that the state is shared.
        selectShellRoot(.overview, in: app)
        flipAmountsItem(root: .overview, from: "Hide amounts", to: "Show amounts", in: app)
        selectShellRoot(.planning, in: app)
        flipAmountsItem(root: .planning, from: "Show amounts", to: "Hide amounts", in: app)
        selectShellRoot(.capital, in: app)
        flipAmountsItem(root: .capital, from: "Hide amounts", to: "Show amounts", in: app)
    }

    func testSettingsSwitchFollowsMoreAndTurnsAmountsOffAgain() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        let item = openShellMoreMenu(root: .overview, in: app)
        chooseShellMenuItem(item, root: .overview)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let toggle = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout), "The Settings switch must exist.")
        XCTAssertTrue(
            waitForShell(toggle, property: "value", equals: "1"),
            "Hiding amounts in More must turn the Settings switch on.")
        setShellSwitch(toggle, to: "0")
        closeShellSheet(in: app)

        selectShellRoot(.planning, in: app)
        let planning = openShellMoreMenu(root: .planning, in: app)
        XCTAssertEqual(planning.label, "Hide amounts", "Turning the switch off must show amounts again.")
        dismissShellMenu(planning, root: .planning, in: app)
    }

    func testSettingsSwitchOnFromTheDefaultStateReachesPlanning() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let toggle = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout), "The Settings switch must exist.")
        XCTAssertEqual(toggle.value as? String, "0", "Amounts must be shown at the start.")
        setShellSwitch(toggle, to: "1")
        closeShellSheet(in: app)

        selectShellRoot(.planning, in: app)
        let planning = openShellMoreMenu(root: .planning, in: app)
        XCTAssertEqual(planning.label, "Show amounts", "The Settings switch must hide amounts on Planning.")
        dismissShellMenu(planning, root: .planning, in: app)
    }

    func testRussianHideAndShowAmountsLabels() async {
        let app = await launchAcceptedShell(ShellLaunch.russian)

        let context = shellContextItem(.overview, in: app)
        XCTAssertTrue(context.waitForExistence(timeout: shellTimeout), "The context item must exist.")
        XCTAssertEqual(context.label, "Скрыть суммы")
        let item = openShellMoreMenu(root: .overview, in: app)
        XCTAssertEqual(item.label, "Скрыть суммы")
        chooseShellMenuItem(item, root: .overview)

        XCTAssertTrue(
            waitForShell(context, property: "label", equals: "Показать суммы"),
            "The context item must read Показать суммы.")
        let shown = openShellMoreMenu(root: .overview, in: app)
        XCTAssertEqual(shown.label, "Показать суммы")
        dismissShellMenu(shown, root: .overview, in: app)
    }

    private func assertSettingsCaptionContrast(_ expected: String, name: String) async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        if expected.hasPrefix("Restarting the app") { openSettingsPage("privacy", in: app) }
        let caption = app.staticTexts[expected].firstMatch
        XCTAssertTrue(caption.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(caption.label, expected)
        XCTAssertTrue(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100).contains(caption.frame))
        let light = try await waitForShellCanvas(in: caption, appearance: .light)
        XCTAssertTrue(light, "Measure the actual light caption surface.")
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name + " actual Settings screen"; screen.lifetime = .keepAlways; add(screen)
        let measured = caption.screenshot()
        let crop = XCTAttachment(screenshot: measured)
        crop.name = name + " complete native caption"; crop.lifetime = .keepAlways; add(crop)
        let pixels = try XCTUnwrap(measured.image.cgImage)
        let ratio = try NativeExactValuePixels.contrast(pixels)
        let reading = XCTAttachment(
            string: "Actual native core-glyph contrast: \(ratio); floor: 4.5; "
                + "caption: \(caption.frame); window: \(app.windows.firstMatch.frame)\n" + app.debugDescription)
        reading.name = name + " ratio and native geometry"; reading.lifetime = .keepAlways; add(reading)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Meaningful Settings captions must meet DESIGN.md.")
    }

    /// Taps the Hide amounts item of the selected root. It asserts the label before and after, and that the pixels of
    /// the item change. A toolbar button exposes no child image, so a changed symbol is a changed image; the exact
    /// symbol names are proved by `RootDestinationTests`.
    private func flipAmountsItem(root: ShellRoot, from before: String, to after: String, in app: XCUIApplication) {
        let item = shellContextItem(root, in: app)
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout), "The context item must exist on \(root).")
        XCTAssertEqual(item.label, before, "The context item of \(root) must read \(before).")
        let beforePixels = item.screenshot().pngRepresentation
        item.tap()
        XCTAssertTrue(
            waitForShell(item, property: "label", equals: after), "The context item of \(root) must read \(after).")
        XCTAssertNotEqual(item.screenshot().pngRepresentation, beforePixels, "The symbol of \(root) must change.")
    }
}
