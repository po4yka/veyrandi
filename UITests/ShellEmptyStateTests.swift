import XCTest

/// Reaches and reads the longest native empty-state text at the largest accessibility text size.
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
        addTeardownBlock {
            device.appearance = originalAppearance
            restoreShellPortrait()
            XCTAssertEqual(device.appearance, originalAppearance)
        }
        restoreShellPortrait()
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
                let nativeScroll = app.scrollViews.containing(.staticText, identifier: root.emptyIdentifier).firstMatch
                let scroll = nativeScroll.exists ? nativeScroll : nil
                let titleViewport = try revealRootText(message, in: scroll, app: app)
                let iconName = root == .planning ? "calendar.badge.clock" : "list.bullet.rectangle"
                let content = try shellRenderedContent(
                    anchor: root.emptyIdentifier, description: description, iconName: iconName, app: app)
                attachRootScreen(
                    named: "Longest \(language) title \(appearance) \(landscape ? "landscape" : "portrait")")
                try assertRenderedShellText(
                    message, iconFrame: content.iconFrame, equals: title, language: language, appearance: appearance,
                    viewport: titleViewport)
                let descriptionViewport = try revealRootText(content.description, in: scroll, app: app)
                XCTAssertEqual(content.description.label, description)
                attachRootScreen(
                    named: "Longest \(language) description \(appearance) \(landscape ? "landscape" : "portrait")")
                try assertRenderedShellText(
                    content.description, iconFrame: nil, equals: description, language: language,
                    appearance: appearance, viewport: descriptionViewport
                )
                XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Scrolling must keep the selected root.")
            }
            app.terminate()
        }
    }

    /// Reaches the native text and returns the unobscured viewport for the complete rendered-phrase check.
    private func revealRootText(_ text: XCUIElement, in scroll: XCUIElement?, app: XCUIApplication) throws -> CGRect {
        var frames: [String] = []
        for _ in 0..<6 {
            let viewport = rootViewport(in: scroll, app: app)
            let frame = text.frame
            frames.append("text: \(frame); unobscured viewport: \(viewport)")
            if !frame.isEmpty, viewport.contains(frame) {
                let geometry = XCTAttachment(string: frames.joined(separator: "\n"))
                geometry.name = "Visible root text \(text.label)"
                geometry.lifetime = .keepAlways
                add(geometry)
                return viewport
            }
            guard scroll != nil, !viewport.isEmpty else { break }
            let moveUp = frame.maxY > viewport.maxY
            let overflow = moveUp ? frame.maxY - viewport.maxY : viewport.minY - frame.minY
            let distance = min(viewport.height * 0.35, max(viewport.height * 0.15, overflow))
            let startY = viewport.midY
            let window = app.windows.firstMatch
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(
                CGVector(
                    dx: viewport.midX - window.frame.minX,
                    dy: startY - window.frame.minY))
            let end = origin.withOffset(
                CGVector(
                    dx: viewport.midX - window.frame.minX,
                    dy: startY - window.frame.minY + (moveUp ? -distance : distance)))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        let geometry = XCTAttachment(string: frames.joined(separator: "\n") + "\n" + app.debugDescription)
        geometry.name = "Root text reachability \(text.label)"
        geometry.lifetime = .keepAlways
        add(geometry)
        attachRootScreen(named: "Root text at the native scroll limit \(text.label)")
        let viewport = rootViewport(in: scroll, app: app)
        return try XCTUnwrap(
            text.frame.intersects(viewport) ? viewport : nil,
            "Native text pixels must reach the unobscured viewport before the complete phrase is checked.")
    }

    private func rootViewport(in scroll: XCUIElement?, app: XCUIApplication) -> CGRect {
        let window = app.windows.firstMatch.frame
        let bounds = scroll?.frame.intersection(window) ?? window
        var top = bounds.minY
        var bottom = bounds.maxY
        for bar in [app.navigationBars.firstMatch, app.tabBars.firstMatch] where bar.exists {
            let frame = bar.frame.intersection(window)
            guard !frame.isEmpty else { continue }
            if frame.midY < window.midY {
                top = max(top, frame.maxY)
            } else {
                bottom = min(bottom, frame.minY)
            }
        }
        for field in app.searchFields.allElementsBoundByAccessibilityElement where field.isHittable {
            top = max(top, field.frame.maxY)
        }
        return CGRect(x: bounds.minX, y: top, width: bounds.width, height: max(0, bottom - top))
    }

    private func attachRootScreen(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

}
