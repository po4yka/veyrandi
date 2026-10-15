import XCTest

@MainActor
final class ShellPrivacyTests: XCTestCase {
    func testAuthenticationExplanationMeetsNativeLightContrastFloor() async throws {
        try await assertSettingsCaptionContrast(
            "Locks when you leave the app. System authentication restores your page and draft.",
            name: "Settings authentication explanation")
    }

    func testHideAmountsFooterMeetsNativeLightContrastFloor() async throws {
        try await assertSettingsCaptionContrast(
            "Hides amounts across the app. The setting resets when the app restarts.",
            name: "Settings Hide amounts footer")
    }

    func testMoreMenuHoldsOnlyHideAmountsOnEveryRoot() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let amounts = openShellMoreMenu(root: root, in: app)
            XCTAssertEqual(amounts.label, "Hide amounts", "The first item must be Hide amounts on \(root).")
            // The menu is the collection view that holds the item. A menu cell is one item.
            let menu = app.collectionViews.containing(.button, identifier: "shell.more.amounts").firstMatch
            XCTAssertEqual(menu.cells.count, 1, "The More menu of \(root) must hold one item.")
            XCTAssertEqual(
                menu.cells.element(boundBy: 0).buttons.matching(identifier: "shell.more.amounts").count, 1,
                "The one item of \(root) must be Hide amounts."
            )
            dismissShellMenu(amounts, root: root, in: app)
        }
    }

    func testChoosingHideAmountsInMoreClosesTheMenuAndFlipsTheItemOnEveryRoot() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        // The roots alternate between hiding and showing. So each choice is read on the next root, the symbol follows
        // the label, and every choice closes the menu. The last choice (Analytics) hides amounts.
        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let hiding = root.rawValue.isMultiple(of: 2)
            let item = openShellMoreMenu(root: root, in: app)
            XCTAssertEqual(item.label, hiding ? "Hide amounts" : "Show amounts", "Wrong label on \(root).")
            XCTAssertEqual(
                item.images.firstMatch.identifier, hiding ? "eye.slash" : "eye",
                "The symbol must show the next action on \(root).")
            chooseShellMenuItem(item, root: root)
        }

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let item = openShellMoreMenu(root: root, in: app)
            XCTAssertEqual(item.label, "Show amounts", "Amounts are hidden, so \(root) must offer Show amounts.")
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
        let device = XCUIDevice.shared, previous = device.appearance
        defer { device.appearance = previous }
        device.appearance = .light
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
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
