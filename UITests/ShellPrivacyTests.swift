import XCTest

@MainActor
final class ShellPrivacyTests: XCTestCase {
    func testSettingsDataSectionsUseRussianAtLargestTextSize() async throws {
        let appearance = try ShellSystemAppearance()
        defer { appearance.restore() }
        try appearance.set(.light)
        let app = await launchAcceptedShell(ShellLaunch.russian + ShellLaunch.largestText)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let books = app.shellElement("native.settings.localBooks")
        revealSettingsData(books: books, in: app)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Russian Settings data sections at largest text size"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "Russian Settings data sections actual device"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTAssertTrue(books.exists && books.isHittable, "The actual local books row must be visible.")
        let headers = app.staticTexts.matching(NSPredicate(format: "label == %@", "Данные")).allElementsBoundByIndex
        XCTAssertEqual(headers.count, 2, "Both existing Data sections must use the Russian catalog value.")
        XCTAssertFalse(app.staticTexts["Data"].exists, "Settings must not fall back to the English section key.")
        let window = app.windows.firstMatch.frame
        for header in headers {
            XCTAssertTrue(window.contains(header.frame), "The complete Russian header must fit at the largest size.")
        }
    }

    /// Traverses the actual largest-text Form, then aligns its real Data rows without more than eight movements.
    private func revealSettingsData(books: XCUIElement, in app: XCUIApplication) {
        var geometry: [String] = []
        for movement in 0...8 {
            let headers = app.staticTexts.matching(NSPredicate(format: "label == %@", "Данные")).allElementsBoundByIndex
            let window = app.windows.firstMatch.frame
            let rowVisible = books.exists && books.isHittable
            let headersVisible = headers.count == 2 && headers.allSatisfy { window.contains($0.frame) }
            if rowVisible && headersVisible { break }
            let collection = app.collectionViews["native.settings.form"]
            guard movement < 8, collection.exists else { break }
            guard let viewport = settingsDataViewport(collection, app: app) else { break }
            geometry.append(
                "movement: \(movement); books: \(books.exists ? String(describing: books.frame) : "absent"); "
                    + "headers: \(headers.map { String(describing: $0.frame) }); viewport: \(viewport)")
            guard books.exists, !books.frame.isEmpty else {
                let earlyHeader = app.staticTexts["native.settings.data.header"]
                if earlyHeader.exists && viewport.intersects(earlyHeader.frame) {
                    let displacement = earlyHeader.frame.minY - viewport.minY
                    guard displacement != 0 else { break }
                    geometry.append(moveSettingsData(displacement, viewport: viewport, app: app))
                } else {
                    collection.swipeUp(velocity: .fast)
                }
                continue
            }
            let target = headers.map(\.frame).filter { !$0.isEmpty }.reduce(books.frame) { $0.union($1) }
            let moveUp = target.maxY > viewport.maxY
            let overflow = moveUp ? target.maxY - viewport.maxY : viewport.minY - target.minY
            guard overflow > 0 else {
                geometry.append(
                    "Stopped: the present target has no viewport overflow, but its original assertions are not ready.")
                break
            }
            let distance = min(viewport.height * 0.35, overflow)
            geometry.append(moveSettingsData(moveUp ? distance : -distance, viewport: viewport, app: app))
        }
        let attachment = XCTAttachment(string: geometry.joined(separator: "\n"))
        attachment.name = "Russian Settings Data traversal geometry"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func settingsDataViewport(_ collection: XCUIElement, app: XCUIApplication) -> CGRect? {
        let navigation = app.navigationBars["Настройки"]
        guard navigation.exists else { return nil }
        let bounds = collection.frame.intersection(app.windows.firstMatch.frame)
        let top = max(bounds.minY, navigation.frame.maxY) + 8
        let viewport = CGRect(x: bounds.minX, y: top, width: bounds.width, height: max(0, bounds.maxY - top - 8))
        return viewport.isEmpty ? nil : viewport
    }

    private func moveSettingsData(_ displacement: CGFloat, viewport: CGRect, app: XCUIApplication) -> String {
        let distance = min(abs(displacement), viewport.height * 0.8, max(0, viewport.height - 88))
        guard distance > 0 else {
            XCTFail("The actual Settings Form must contain a complete gesture interior.")
            return "Stopped: no contained drag distance remains."
        }
        let upward = displacement > 0
        let startY = upward ? viewport.maxY - 44 : viewport.minY + 44
        let endY = startY + (upward ? -distance : distance)
        let window = app.windows.firstMatch
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: viewport.midX - window.frame.minX, dy: startY - window.frame.minY))
        let end = origin.withOffset(CGVector(dx: viewport.midX - window.frame.minX, dy: endY - window.frame.minY))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        return "Measured drag: \(displacement); distance: \(distance); "
            + "start: \(CGPoint(x: viewport.midX, y: startY)); end: \(CGPoint(x: viewport.midX, y: endY)); "
            + "viewport: \(viewport)"
    }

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
