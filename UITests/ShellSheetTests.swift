import XCTest

@MainActor
final class ShellSheetTests: XCTestCase {
    private static let englishFooter = "Hides amounts across the app. The setting resets when the app restarts."
    private static let russianFooter =
        "Скрывает суммы во всём приложении. Настройка сбрасывается при перезапуске приложения."

    func testAddOpensManualChooserOnEveryRoot() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            openShellSheet(from: "shell.toolbar.add", in: app)

            let message = app.buttons["native.entry.manual"]
            XCTAssertTrue(
                message.waitForExistence(timeout: shellTimeout), "The actual Manual chooser must show on \(root).")
            XCTAssertEqual(message.label, "Manual")
            XCTAssertFalse(app.buttons["Save"].exists, "The Add sheet must offer no Save on \(root).")

            closeShellSheet(in: app)
            XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Closing Add must keep \(root) selected.")
        }
    }

    func testAvatarOpensSettingsWithThePrivacySection() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            openShellSheet(from: "shell.toolbar.avatar", in: app)

            try assertSettingsRows(
                in: app, root: root, title: "Hide amounts", section: "Privacy", footer: Self.englishFooter)

            closeShellSheet(in: app)
            XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Closing Settings must keep \(root).")
        }
    }

    func testSpaceMenuListsTheActiveSpaceAndSettings() {
        assertSpaceMenus(in: launchShell(ShellLaunch.english))
    }

    func testSpaceMenuOpensAfterFreshSetupOnEveryRoot() async {
        assertSpaceMenus(in: await launchAcceptedShell(ShellLaunch.english))
    }

    private func assertSpaceMenus(in app: XCUIApplication) {
        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let settings = openSpaceMenu(in: app, root: root, spaceName: "Personal", settingsLabel: "Settings")
            dismissShellMenu(settings, root: root, in: app)
        }

        selectShellRoot(.overview, in: app)
        let settings = openSpaceMenu(in: app, root: .overview, spaceName: "Personal", settingsLabel: "Settings")
        settings.tap()
        XCTAssertTrue(
            app.shellElement("shell.settings.amounts").waitForExistence(timeout: shellTimeout),
            "The Settings command of the space menu must open the Settings sheet."
        )
    }

    func testRussianSheetsAndSpaceMenu() async throws {
        let app = await launchAcceptedShell(ShellLaunch.russian)
        selectShellRoot(.overview, in: app)

        openShellSheet(from: "shell.toolbar.add", in: app)
        let manual = app.buttons["native.entry.manual"]
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout), "The actual Manual chooser must show.")
        XCTAssertEqual(manual.label, "Вручную")
        let space = app.shellElement("native.entry.chooser").staticTexts["Личное"].firstMatch
        XCTAssertTrue(space.waitForExistence(timeout: shellTimeout), "The chooser must show the accepted space.")
        XCTAssertEqual(space.label, "Личное")
        XCTAssertFalse(app.buttons["Save"].exists)
        XCTAssertFalse(app.buttons["Сохранить"].exists, "The Add chooser must offer no Save.")
        closeShellSheet(in: app)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        try assertSettingsRows(
            in: app, root: .overview, title: "Скрыть суммы", section: "Конфиденциальность",
            footer: Self.russianFooter)
        closeShellSheet(in: app)

        _ = openSpaceMenu(in: app, root: .overview, spaceName: "Личное", settingsLabel: "Настройки")
    }

    func testManualChooserTextStaysInsideTheSheetAtTheLargestTextSize() async throws {
        try await assertAddFits(
            ShellLaunch.english + ShellLaunch.largestText,
            title: "Manual", spaceName: "Personal",
            language: "en-US")
    }

    func testRussianManualChooserTextStaysInsideTheSheetAtTheLargestTextSize() async throws {
        try await assertAddFits(
            ShellLaunch.russian + ShellLaunch.largestText,
            title: "Вручную", spaceName: "Личное", language: "ru-RU")
    }

    /// Checks complete actual chooser phrases, their native bounds and raster pixels in each supported pose.
    private func assertAddFits(
        _ arguments: [String], title: String, spaceName: String, language: String
    ) async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer {
            restoreShellPortrait()
            systemAppearance.restore()
        }
        restoreShellPortrait()
        for appearance in [XCUIDevice.Appearance.light, .dark] {
            XCUIDevice.shared.orientation = .portrait
            try systemAppearance.set(appearance)
            let app = await launchAcceptedShell(arguments)
            selectShellRoot(.planning, in: app)
            XCTAssertTrue(app.shellElement("shell.root.planning").waitForExistence(timeout: shellTimeout))
            let ready = try await waitForShellCanvas(
                in: app.shellElement("shell.root.planning"), appearance: appearance)
            XCTAssertTrue(ready, "The real foreground Planning canvas must reach the requested appearance.")
            for landscape in [false, true] {
                XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
                XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape), "The native window must rotate.")
                XCTAssertTrue(
                    shellTabButton(.planning, in: app).isSelected,
                    "Appearance and rotation must keep Planning selected.")
                XCTAssertTrue(app.shellElement("shell.root.planning").waitForExistence(timeout: shellTimeout))
                attachScreen(named: "Largest Add root \(appearance) \(landscape ? "landscape" : "portrait")")
                openShellSheet(from: "shell.toolbar.add", in: app)
                let window = app.windows.firstMatch.frame
                let frames = try sheetTextFrames([title, spaceName], in: app)
                for text in [title, spaceName] {
                    let frame = try XCTUnwrap(frames[text], "\"\(text)\" must show in the Add sheet.")
                    XCTAssertTrue(
                        window.contains(frame), "\"\(text)\" must lie inside the window: \(frame) in \(window).")
                }
                let renderedTitle = app.buttons["native.entry.manual"].staticTexts[title].firstMatch
                XCTAssertTrue(renderedTitle.waitForExistence(timeout: shellTimeout))
                attachScreen(named: "Largest Add \(appearance) \(landscape ? "landscape" : "portrait")")
                let titleViewport = try manualTitleViewport(renderedTitle, in: app)
                try assertRenderedShellText(
                    renderedTitle, iconFrame: nil, equals: title, language: language, appearance: appearance,
                    viewport: titleViewport)
                let chooser = app.shellElement("native.entry.chooser")
                let space = chooser.staticTexts[spaceName].firstMatch
                XCTAssertTrue(space.waitForExistence(timeout: shellTimeout))
                XCTAssertEqual(space.label, spaceName)
                XCTAssertTrue(window.contains(space.frame), "The actual sheet space must fit.")
                try assertRenderedShellText(
                    space, iconFrame: nil, equals: spaceName, language: language, appearance: appearance)
                closeShellSheet(in: app)
                XCTAssertTrue(shellTabButton(.planning, in: app).isSelected, "Closing Add must keep Planning selected.")
            }
            app.terminate()
        }
    }

    /// The native Label combines its leading keyboard image with the complete title in one AX crop.
    private func manualTitleViewport(_ title: XCUIElement, in app: XCUIApplication) throws -> CGRect {
        let buttons = app.buttons.matching(identifier: "native.entry.manual").allElementsBoundByAccessibilityElement
        let button = try XCTUnwrap(buttons.count == 1 ? buttons.first : nil, "The Manual button must be unique.")
        let images = button.images.allElementsBoundByAccessibilityElement
        let matches = images.filter { $0.identifier == "keyboard" || $0.label == "keyboard" }
        let geometry = XCTAttachment(
            string: "button: \(button.frame); title: \(title.frame); "
                + "native images: \(images.map { "\($0.identifier) \($0.label) \($0.frame)" })\n"
                + button.debugDescription)
        geometry.name = "Native Manual title decorative image"
        geometry.lifetime = .keepAlways
        add(geometry)
        XCTAssertEqual(matches.count, 1, "The Manual button must expose one exact native keyboard image.")
        let icon = try XCTUnwrap(matches.count == 1 ? matches.first : nil)
        let frame = icon.frame
        let complete = title.frame
        _ = try XCTUnwrap(
            !frame.isEmpty && frame.minX.isFinite && frame.minY.isFinite
                && frame.maxX.isFinite && frame.maxY.isFinite
                && button.frame.contains(frame) && complete.contains(frame)
                && frame.maxX < complete.maxX ? frame : nil,
            "The measured leading image must lie inside the Manual button and complete title crop.")
        return CGRect(
            x: frame.maxX, y: complete.minY, width: complete.maxX - frame.maxX, height: complete.height)
    }

    private func attachScreen(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The frames of the static texts with the labels, read from the open sheet. The root behind the sheet repeats the
    /// message, so the texts come from the nearest ancestor of the Close control that holds all of them.
    private func sheetTextFrames(_ labels: [String], in app: XCUIApplication) throws -> [String: CGRect] {
        let chain = try app.snapshot().chain { $0.identifier == "shell.sheet.close" }
        for ancestor in chain.reversed() {
            let texts = ancestor.allDescendants.filter { $0.elementType == .staticText && labels.contains($0.label) }
            let frames = Dictionary(texts.map { ($0.label, $0.frame) }, uniquingKeysWith: { first, _ in first })
            if frames.count == labels.count { return frames }
        }
        return [:]
    }

    /// Opens the space menu of the selected root and asserts its content: the active space as a selected row and
    /// the Settings command, and nothing else. The row has no identifier, because a picker row loses it on iOS 27.0.
    /// Returns the Settings command.
    private func openSpaceMenu(
        in app: XCUIApplication, root: ShellRoot, spaceName: String, settingsLabel: String
    ) -> XCUIElement {
        let spaceMenu = app.shellElement("shell.space.menu")
        XCTAssertTrue(spaceMenu.waitForExistence(timeout: shellTimeout), "The space menu must exist on \(root).")
        let geometry = XCTAttachment(
            string: "menu: \(spaceMenu.frame); label: \(spaceMenu.label); root: \(root)\n" + app.debugDescription)
        geometry.name = "Native space Menu before ordinary center tap"
        geometry.lifetime = .keepAlways
        add(geometry)
        spaceMenu.tap()

        let settings = app.shellElement("shell.space.settings")
        XCTAssertTrue(settings.waitForExistence(timeout: shellTimeout), "The space menu must open on \(root).")
        XCTAssertEqual(settings.label, settingsLabel, "The Settings command must read \(settingsLabel).")

        let menu = app.collectionViews.containing(.button, identifier: "shell.space.settings").firstMatch
        let row = menu.buttons.matching(NSPredicate(format: "label == %@", spaceName)).firstMatch
        XCTAssertTrue(row.exists, "The space menu of \(root) must list \(spaceName).")
        XCTAssertTrue(row.isSelected, "The active space must be selected on \(root).")
        XCTAssertEqual(menu.cells.count, 2, "The space menu of \(root) must hold the space and Settings only.")
        return settings
    }

    /// Checks the original privacy boundary inside the complete native Settings form.
    private func assertSettingsRows(
        in app: XCUIApplication, root: ShellRoot, title: String, section: String, footer: String
    ) throws {
        let toggle = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout), "The switch must exist on \(root).")
        XCTAssertEqual(toggle.label, title)
        XCTAssertEqual(toggle.value as? String, "0", "Amounts must be shown at the start on \(root).")
        XCTAssertTrue(toggle.isEnabled)
        let form = app.collectionViews.containing(.switch, identifier: "shell.settings.amounts").firstMatch
        let nodes = try form.snapshot().allDescendants
        for text in [title, section, footer] {
            XCTAssertEqual(
                nodes.filter { $0.elementType == .staticText && $0.label == text }.count, 1,
                "The original privacy phrase must appear exactly once in Settings (\(root)).")
        }
        let privacyRows = nodes.filter { cell in
            cell.elementType == .cell && cell.allDescendants.contains { $0.identifier == "shell.settings.amounts" }
        }
        XCTAssertEqual(privacyRows.count, 1, "Settings must hold exactly one amounts privacy row (\(root)).")
        let privacy = try XCTUnwrap(privacyRows.first)
        XCTAssertEqual(
            privacy.allDescendants.filter {
                $0.elementType == .switch && $0.identifier == "shell.settings.amounts"
            }.count, 1, "The Privacy group must contain one identified amounts switch.")
        XCTAssertEqual(privacy.allDescendants.filter { $0.elementType == .button }.count, 0)
        XCTAssertTrue(privacy.isEnabled)
        XCTAssertTrue(
            app.shellElement("native.settings.appearanceMode").exists,
            "The implemented appearance preferences remain in the complete Settings form.")
    }
}
