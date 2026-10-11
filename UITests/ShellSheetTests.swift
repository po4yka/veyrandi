import XCTest

@MainActor
final class ShellSheetTests: XCTestCase {
    private static let englishFooter = "Hides amounts across the app. The setting resets when the app restarts."
    private static let russianFooter =
        "Скрывает суммы во всём приложении. Настройка сбрасывается при перезапуске приложения."

    func testAddOpensRefusalSheetOnEveryRoot() {
        let app = launchShell(ShellLaunch.english)

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            openShellSheet(from: "shell.toolbar.add", in: app)

            let message = app.shellText("shell.add.unavailable")
            XCTAssertTrue(message.waitForExistence(timeout: shellTimeout), "The Add message must show on \(root).")
            XCTAssertEqual(message.label, "Adding records is not available yet")
            XCTAssertFalse(app.buttons["Save"].exists, "The Add sheet must offer no Save on \(root).")

            closeShellSheet(in: app)
            XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Closing Add must keep \(root) selected.")
        }
    }

    func testAvatarOpensSettingsWithOnlyTheHideAmountsRow() throws {
        let app = launchShell(ShellLaunch.english)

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
        let app = launchShell(ShellLaunch.english)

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

    func testRussianSheetsAndSpaceMenu() throws {
        let app = launchShell(ShellLaunch.russian)

        openShellSheet(from: "shell.toolbar.add", in: app)
        let message = app.shellText("shell.add.unavailable")
        XCTAssertTrue(message.waitForExistence(timeout: shellTimeout), "The Add message must show.")
        XCTAssertEqual(message.label, "Добавление операций пока недоступно")
        closeShellSheet(in: app)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        try assertSettingsRows(
            in: app, root: .overview, title: "Скрыть суммы", section: "Конфиденциальность",
            footer: Self.russianFooter)
        closeShellSheet(in: app)

        _ = openSpaceMenu(in: app, root: .overview, spaceName: "Личное", settingsLabel: "Настройки")
    }

    func testAddMessageStaysInsideTheSheetAtTheLargestTextSize() async throws {
        try await assertAddFits(
            ShellLaunch.english + ShellLaunch.largestText,
            title: "Adding records is not available yet", description: "Nothing is stored or shown here yet.",
            language: "en-US")
    }

    func testRussianAddMessageStaysInsideTheSheetAtTheLargestTextSize() async throws {
        try await assertAddFits(
            ShellLaunch.russian + ShellLaunch.largestText,
            title: "Добавление операций пока недоступно",
            description: "Здесь пока ничего не хранится и не показывается.", language: "ru-RU")
    }

    /// Checks bounds and actual title pixels. Accessibility exposes the complete label even when the rendered
    /// ContentUnavailableView title ends with an ellipsis.
    private func assertAddFits(
        _ arguments: [String], title: String, description: String, language: String
    ) async throws {
        let originalOrientation = XCUIDevice.shared.orientation
        let originalAppearance = XCUIDevice.shared.appearance
        addTeardownBlock {
            XCUIDevice.shared.orientation = originalOrientation
            XCUIDevice.shared.appearance = originalAppearance
            XCTAssertEqual(
                XCUIDevice.shared.orientation, originalOrientation, "Restore the original device orientation.")
            XCTAssertEqual(XCUIDevice.shared.appearance, originalAppearance, "Restore the original device appearance.")
        }
        for appearance in [XCUIDevice.Appearance.light, .dark] {
            XCUIDevice.shared.orientation = .portrait
            let app = launchShell(arguments)
            selectShellRoot(.planning, in: app)
            XCTAssertTrue(app.shellText(ShellRoot.planning.emptyIdentifier).waitForExistence(timeout: shellTimeout))
            XCUIDevice.shared.appearance = appearance
            XCTAssertEqual(XCUIDevice.shared.appearance, appearance, "Use the real foreground device appearance.")
            let ready = try await waitForShellCanvas(
                in: app.shellText(ShellRoot.planning.emptyIdentifier), appearance: appearance)
            XCTAssertTrue(ready, "The real foreground Planning canvas must reach the requested appearance.")
            for landscape in [false, true] {
                XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
                XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape), "The native window must rotate.")
                XCTAssertTrue(
                    shellTabButton(.planning, in: app).isSelected,
                    "Appearance and rotation must keep Planning selected.")
                XCTAssertTrue(app.shellText(ShellRoot.planning.emptyIdentifier).waitForExistence(timeout: shellTimeout))
                attachScreen(named: "Largest Add root \(appearance) \(landscape ? "landscape" : "portrait")")
                openShellSheet(from: "shell.toolbar.add", in: app)
                let window = app.windows.firstMatch.frame
                let frames = try sheetTextFrames([title, description], in: app)
                for text in [title, description] {
                    let frame = try XCTUnwrap(frames[text], "\"\(text)\" must show in the Add sheet.")
                    XCTAssertTrue(
                        window.contains(frame), "\"\(text)\" must lie inside the window: \(frame) in \(window).")
                }
                let renderedTitle = app.shellText("shell.add.unavailable")
                XCTAssertTrue(renderedTitle.waitForExistence(timeout: shellTimeout))
                attachScreen(named: "Largest Add \(appearance) \(landscape ? "landscape" : "portrait")")
                let content = try shellRenderedContent(
                    anchor: "shell.add.unavailable", description: description, iconName: "plus.circle", app: app,
                    close: "shell.sheet.close")
                try assertRenderedShellText(
                    renderedTitle, iconFrame: content.iconFrame, equals: title, language: language,
                    appearance: appearance)
                XCTAssertTrue(window.contains(content.description.frame), "The actual sheet description must fit.")
                try assertRenderedShellText(
                    content.description, iconFrame: nil, equals: description, language: language, appearance: appearance
                )
                closeShellSheet(in: app)
                XCTAssertTrue(shellTabButton(.planning, in: app).isSelected, "Closing Add must keep Planning selected.")
            }
            app.terminate()
        }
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

    /// Asserts the content of the open Settings sheet: the one section, the one switch (off), and the footer. One
    /// snapshot of the form resolves its tree once, so the checks do not query the app for every element.
    private func assertSettingsRows(
        in app: XCUIApplication, root: ShellRoot, title: String, section: String, footer: String
    ) throws {
        let toggle = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout), "The switch must exist on \(root).")
        XCTAssertEqual(toggle.label, title)
        XCTAssertEqual(toggle.value as? String, "0", "Amounts must be shown at the start on \(root).")

        let form = app.collectionViews.containing(.switch, identifier: "shell.settings.amounts").firstMatch
        let nodes = try form.snapshot().allDescendants
        let texts = nodes.filter { $0.elementType == .staticText }.map { $0.label.lowercased() }
        XCTAssertEqual(
            Set(texts), Set([title, section, footer].map { $0.lowercased() }),
            "Settings must show the section title, the one row, and the footer only (\(root))."
        )
        XCTAssertEqual(texts.count, 3, "Settings must show no repeated or extra text (\(root)).")
        let switchRows = nodes.filter { cell in
            cell.elementType == .cell && cell.allDescendants.contains { $0.elementType == .switch }
        }
        XCTAssertEqual(switchRows.count, 1, "Settings must hold one switch row (\(root)).")
        XCTAssertEqual(
            nodes.filter { $0.elementType == .button }.count, 0, "Settings must hold no other control (\(root)).")
        let rows = nodes.filter { $0.elementType == .cell || $0.elementType == .switch }
        XCTAssertTrue(rows.allSatisfy(\.isEnabled), "No Settings row may be disabled (\(root)).")
    }
}
