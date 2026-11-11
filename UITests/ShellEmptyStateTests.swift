import XCTest

/// Reaches and reads the current native no-result and no-budget phrases at the largest accessibility text size.
@MainActor
final class ShellEmptyStateTests: XCTestCase {
    func testEnglishNoMatchingRecordsIsFullyRendered() async throws {
        try await assertRootTitle(
            .transactions, arguments: ShellLaunch.english, title: "No matching records", language: "en-US")
    }

    func testRussianNoBudgetRecordsIsFullyRendered() async throws {
        try await assertRootTitle(
            .planning, arguments: ShellLaunch.russian, title: "Бюджеты ещё не созданы", language: "ru-RU")
    }

    private func assertRootTitle(
        _ root: ShellRoot, arguments: [String], title: String, language: String
    ) async throws {
        let device = XCUIDevice.shared
        let systemAppearance = try ShellSystemAppearance()
        defer {
            systemAppearance.restore()
            restoreShellPortrait()
        }
        restoreShellPortrait()
        for appearance in [XCUIDevice.Appearance.dark, .light] {
            device.orientation = .portrait
            try systemAppearance.set(appearance)
            let app = await launchAcceptedShell(arguments + ShellLaunch.largestText)
            selectShellRoot(root, in: app)
            let ready = try await waitForShellCanvas(
                in: app.shellElement(root.acceptedContentIdentifier), appearance: appearance)
            XCTAssertTrue(ready, "The real foreground root canvas must reach the requested appearance.")
            for landscape in [false, true] {
                device.orientation = landscape ? .landscapeLeft : .portrait
                XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape))
                XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Rotation must keep the selected root.")
                let message = app.staticTexts[title].firstMatch
                let nativeScroll = app.collectionViews.matching(identifier: root.acceptedContentIdentifier).firstMatch
                let scroll = nativeScroll.exists ? nativeScroll : nil
                // A rotation returns the list to its top, and the lazy list builds a row only near the window.
                // Slow drags stop where they end, so the row stays in the tree.
                for _ in 0..<12 where !message.waitForExistence(timeout: 1) { dragTowardEnd(in: app) }
                XCTAssertTrue(message.waitForExistence(timeout: shellTimeout))
                XCTAssertEqual(message.label, title)
                let titleViewport = try revealRootText(message, in: scroll, app: app)
                attachRootScreen(
                    named: "Current \(language) empty state \(appearance) \(landscape ? "landscape" : "portrait")")
                let iconFrame =
                    root == .transactions ? try unavailableTitleIconFrame(message, root: root, in: app) : nil
                try assertRenderedShellText(
                    message, iconFrame: iconFrame, equals: title, language: language, appearance: appearance,
                    viewport: titleViewport)
                XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Scrolling must keep the selected root.")
            }
            app.terminate()
        }
    }

    /// Compact accessibility content omits the decorative image; other native size classes retain it.
    private func unavailableTitleIconFrame(
        _ title: XCUIElement, root: ShellRoot, in app: XCUIApplication
    ) throws -> CGRect? {
        let containers = app.collectionViews.matching(identifier: root.acceptedContentIdentifier)
            .allElementsBoundByAccessibilityElement
        let container = try XCTUnwrap(
            containers.count == 1 ? containers.first : nil, "The selected native result collection must be unique.")
        let candidates = container.images.allElementsBoundByAccessibilityElement
        let matches = candidates.filter { $0.identifier == "magnifyingglass" || $0.label == "magnifyingglass" }
        let sizeClass = container.verticalSizeClass
        let geometry = XCTAttachment(
            string: "root: \(root.acceptedContentIdentifier); content: \(container.frame); title: \(title.frame); "
                + "vertical size class: \(sizeClass.rawValue); "
                + "native images: \(candidates.map { "\($0.identifier) \($0.label) \($0.frame)" })\n"
                + container.debugDescription)
        geometry.name = "Native unavailable title decorative image"
        geometry.lifetime = .keepAlways
        add(geometry)
        if sizeClass == .compact {
            XCTAssertEqual(matches.count, 0, "Compact accessibility content must omit its decorative magnifyingglass.")
            return nil
        }
        _ = try XCTUnwrap(
            sizeClass == .regular ? sizeClass : nil, "The selected native collection must have a known size class.")
        XCTAssertEqual(matches.count, 1, "The unavailable content must expose one exact native magnifyingglass image.")
        let icon = try XCTUnwrap(matches.count == 1 ? matches.first : nil)
        let frame = icon.frame
        return try XCTUnwrap(
            !frame.isEmpty && !frame.isInfinite && !frame.isNull
                && container.frame.contains(frame) && title.frame.contains(frame) ? frame : nil,
            "The measured decorative image must lie inside the native content and complete title crop.")
    }

    /// Reaches the native text and returns the unobscured viewport for the complete rendered-phrase check.
    private func revealRootText(_ text: XCUIElement, in scroll: XCUIElement?, app: XCUIApplication) throws -> CGRect {
        var frames: [String] = []
        for _ in 0..<6 {
            let viewport = rootViewport(in: scroll, app: app)
            // A row that left the lazy list has no frame; it is further down.
            guard text.exists else {
                frames.append("text: not in the list; unobscured viewport: \(viewport)")
                dragTowardEnd(in: app)
                continue
            }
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

    private func dragTowardEnd(in app: XCUIApplication) {
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65)).press(
            forDuration: 0.1, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)),
            withVelocity: .slow, thenHoldForDuration: 0.1)
    }

    private func rootViewport(in scroll: XCUIElement?, app: XCUIApplication) -> CGRect {
        let window = app.windows.firstMatch.frame
        let bounds = scroll?.frame.intersection(window) ?? window
        guard let navigation = app.visibleNavigationBarBottom() else { return .null }
        var top = max(bounds.minY, navigation)
        var bottom = bounds.maxY
        for bar in [app.tabBars.firstMatch] where bar.exists {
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
