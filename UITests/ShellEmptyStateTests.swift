import XCTest

/// Reads the longest native empty-state titles at the largest accessibility text size.
@MainActor
final class ShellEmptyStateTests: XCTestCase {
    func testLongestEnglishEmptyStateTitleIsFullyRendered() async throws {
        try await assertRootTitle(
            .transactions, arguments: ShellLaunch.english, title: "Transactions are not available yet",
            description: "Nothing is stored or shown here yet.", language: "en-US")
    }

    func testLongestRussianEmptyStateTitleIsFullyRendered() async throws {
        try await assertRootTitle(
            .planning, arguments: ShellLaunch.russian, title: "Планирование пока недоступно",
            description: "Здесь пока ничего не хранится и не показывается.", language: "ru-RU")
    }

    private func assertRootTitle(
        _ root: ShellRoot, arguments: [String], title: String, description: String, language: String
    ) async throws {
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
            let app = launchShell(arguments + ShellLaunch.largestText)
            selectShellRoot(root, in: app)
            device.appearance = appearance
            XCTAssertEqual(device.appearance, appearance)
            let ready = try await waitForShellCanvas(in: app.shellText(root.emptyIdentifier), appearance: appearance)
            XCTAssertTrue(ready, "The real foreground root canvas must reach the requested appearance.")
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
                let content = try shellRenderedContent(
                    anchor: root.emptyIdentifier, description: description, iconName: iconName, app: app)
                XCTAssertTrue(
                    window.contains(content.description.frame), "The complete description must lie in the window.")
                let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                attachment.name = "Longest \(language) root \(appearance) \(landscape ? "landscape" : "portrait")"
                attachment.lifetime = .keepAlways
                add(attachment)
                try assertRenderedShellText(
                    message, iconFrame: content.iconFrame, equals: title, language: language, appearance: appearance)
                try assertRenderedShellText(
                    content.description, iconFrame: nil, equals: description, language: language, appearance: appearance
                )
            }
            app.terminate()
        }
    }

}
