import XCTest

/// Reads the longest native empty-state titles at the largest accessibility text size.
@MainActor
final class ShellEmptyStateTests: XCTestCase {
    func testLongestEnglishEmptyStateTitleIsFullyRendered() throws {
        try assertRootTitle(
            .transactions, arguments: ShellLaunch.english, title: "Transactions are not available yet",
            description: "Nothing is stored or shown here yet.", language: "en-US")
    }

    func testLongestRussianEmptyStateTitleIsFullyRendered() throws {
        try assertRootTitle(
            .planning, arguments: ShellLaunch.russian, title: "Планирование пока недоступно",
            description: "Здесь пока ничего не хранится и не показывается.", language: "ru-RU")
    }

    private func assertRootTitle(
        _ root: ShellRoot, arguments: [String], title: String, description: String, language: String
    ) throws {
        let device = XCUIDevice.shared
        let originalAppearance = device.appearance
        let originalOrientation = device.orientation
        addTeardownBlock {
            device.appearance = originalAppearance
            device.orientation = originalOrientation
            XCTAssertEqual(device.appearance, originalAppearance)
            XCTAssertEqual(device.orientation, originalOrientation)
        }
        for appearance in [XCUIDevice.Appearance.dark, .light] {
            device.orientation = .portrait
            device.appearance = appearance
            XCTAssertEqual(device.appearance, appearance)
            let app = launchShell(arguments + ShellLaunch.largestText)
            selectShellRoot(root, in: app)
            for landscape in [false, true] {
                device.orientation = landscape ? .landscapeLeft : .portrait
                XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape))
                XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Rotation must keep the selected root.")
                let message = app.shellText(root.emptyIdentifier)
                XCTAssertTrue(message.waitForExistence(timeout: shellTimeout))
                XCTAssertEqual(message.label, title)
                let window = app.windows.firstMatch.frame
                XCTAssertTrue(window.contains(message.frame), "The complete title must lie in the window.")
                let iconName = root == .planning ? "calendar.badge.clock" : "list.bullet.rectangle"
                let content = try contentFrames(
                    description, iconName: iconName, anchor: root.emptyIdentifier, app: app)
                XCTAssertTrue(window.contains(content.description), "The complete description must lie in the window.")
                let footer = try XCTUnwrap(
                    app.staticTexts.matching(NSPredicate(format: "label == %@", description))
                        .allElementsBoundByIndex.first { $0.frame == content.description },
                    "The description must be the actual selected root's text.")
                let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                attachment.name = "Longest \(language) root \(appearance) \(landscape ? "landscape" : "portrait")"
                attachment.lifetime = .keepAlways
                add(attachment)
                try assertRenderedShellText(
                    message, iconFrame: content.icon, equals: title, language: language, appearance: appearance)
                try assertRenderedShellText(
                    footer, iconFrame: nil, equals: description, language: language, appearance: appearance)
            }
            app.terminate()
        }
    }

    /// Reads only the nearest selected title/description container, excluding the native sidebar's duplicate glyphs.
    private func contentFrames(
        _ text: String, iconName: String, anchor: String, app: XCUIApplication
    ) throws -> (description: CGRect, icon: CGRect?) {
        let chain = try app.snapshot().chain { $0.identifier == anchor && $0.elementType == .staticText }
        var frames: (description: CGRect, icon: CGRect?)?
        for ancestor in chain.reversed() {
            if let node = ancestor.allDescendants.first(where: {
                $0.elementType == .staticText && $0.label == text
            }) {
                let icon = ancestor.allDescendants.first {
                    $0.elementType == .image && ($0.identifier == iconName || $0.label == iconName)
                }
                frames = (node.frame, icon?.frame)
                break
            }
        }
        return try XCTUnwrap(frames, "The actual selected root must contain its complete description.")
    }
}
