import XCTest

@MainActor
extension XCTestCase {
    func assertNativeSpaceHeader(_ root: ShellRoot, russian: Bool, in app: XCUIApplication) -> Bool {
        let headers = app.buttons.matching(identifier: "shell.space.menu")
        let header = headers.firstMatch
        guard positionNativeRootControl(header, root: root, in: app) else { return false }
        XCTAssertEqual(headers.count, 1, "Each selected root must have one space header.")
        XCTAssertTrue(app.windows.firstMatch.frame.contains(header.frame))
        XCTAssertTrue(header.isHittable)
        header.tap()
        let settings = app.buttons["shell.space.settings"]
        guard settings.waitForExistence(timeout: shellTimeout) else {
            captureNativeHeader(header, root: root, in: app, name: "Space menu absent after center activation")
            XCTFail("Standard center activation must open the native space menu.")
            return false
        }
        XCTAssertEqual(settings.label, russian ? "Настройки" : "Settings")
        let menu = app.collectionViews.containing(.button, identifier: "shell.space.settings").firstMatch
        let checked = menu.buttons.matching(NSPredicate(format: "label == %@", russian ? "Личное" : "Personal"))
        XCTAssertEqual(checked.count, 1)
        XCTAssertTrue(checked.firstMatch.isSelected, "The current personal space must remain checked.")
        XCTAssertEqual(menu.cells.count, 2, "The native menu must keep only the space and Settings commands.")
        captureNativeHeader(header, root: root, in: app, name: "Native space menu on \(root)")
        if root == .overview {
            chooseShellMenuItem(settings, root: root)
            XCTAssertTrue(app.shellElement("shell.settings.amounts").waitForExistence(timeout: shellTimeout))
            closeShellSheet(in: app)
        } else {
            dismissShellMenu(settings, root: root, in: app)
        }
        XCTAssertTrue(shellTabButton(root, in: app).isSelected, "The menu must preserve the selected root.")
        XCTAssertTrue(app.shellElement(root.acceptedContentIdentifier).exists)
        return true
    }

    func positionNativeRootControl(_ header: XCUIElement, root: ShellRoot, in app: XCUIApplication) -> Bool {
        for movement in 0...8 {
            guard let viewport = nativeHeaderViewport(root, in: app) else { break }
            if header.exists && viewport.contains(header.frame) && header.isHittable { return true }
            guard movement < 8, viewport.height > 88 else { break }
            var upward = false
            var overflow = viewport.height * 0.5
            if header.exists {
                let frame = header.frame
                guard !frame.isEmpty, !frame.isNull, !frame.isInfinite,
                    frame.minX >= viewport.minX, frame.maxX <= viewport.maxX,
                    frame.height <= viewport.height
                else { break }
                if frame.minY < viewport.minY {
                    overflow = viewport.minY - frame.minY
                } else if frame.maxY > viewport.maxY {
                    upward = true; overflow = frame.maxY - viewport.maxY
                } else {
                    break
                }
            }
            let distance = min(overflow, viewport.height * 0.8, viewport.height - 88)
            guard distance > 0 else { break }
            let window = app.windows.firstMatch
            let startY = upward ? viewport.maxY - 44 : viewport.minY + 44
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: viewport.midX - window.frame.minX, dy: startY - window.frame.minY))
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: upward ? -distance : distance)))
        }
        captureNativeHeader(header, root: root, in: app, name: "Unpositioned native space header")
        XCTFail("The complete root control must be reachable within eight native scroll movements.")
        return false
    }

    func nativeHeaderViewport(_ root: ShellRoot, in app: XCUIApplication) -> CGRect? {
        let scroll =
            root == .analytics
            ? app.collectionViews.containing(.any, identifier: root.acceptedContentIdentifier).firstMatch
            : app.shellElement(root.acceptedContentIdentifier)
        let bars = app.navigationBars.matching(NSPredicate(format: "identifier IN %@", root.titles as NSArray))
        guard scroll.exists, bars.count == 1 else { return nil }
        let content = scroll.frame.intersection(app.windows.firstMatch.frame)
        guard !content.isEmpty, !content.isNull else { return nil }
        var (left, right) = (content.minX, content.maxX)
        var top = max(content.minY, bars.firstMatch.frame.maxY)
        var bottom = content.maxY
        for bar in app.tabBars.allElementsBoundByIndex where content.intersects(bar.frame) {
            let frame = bar.frame.intersection(content)
            if frame.width >= frame.height {
                if frame.midY >= content.midY { bottom = min(bottom, frame.minY) } else { top = max(top, frame.maxY) }
            } else if frame.midX < content.midX {
                left = max(left, frame.maxX)
            } else {
                right = min(right, frame.minX)
            }
        }
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists && content.intersects(keyboard.frame) { bottom = min(bottom, keyboard.frame.minY) }
        guard right - left > 16, bottom - top > 16 else { return nil }
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    func captureNativeHeader(_ header: XCUIElement, root: ShellRoot, in app: XCUIApplication, name: String) {
        let facts = XCTAttachment(
            string: "root: \(root); control: \(header.exists ? String(describing: header.frame) : "absent"); "
                + "viewport: \(String(describing: nativeHeaderViewport(root, in: app)))\n\n\(app.debugDescription)")
        facts.name = name + " geometry"; facts.lifetime = .keepAlways; add(facts)
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = name; screenshot.lifetime = .keepAlways; add(screenshot)
    }

}
