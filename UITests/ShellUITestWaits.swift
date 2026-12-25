import XCTest

extension XCUIElement {
    @nonobjc func waitForExistence(timeout: TimeInterval) -> Bool { poll(timeout) { exists } }
    @nonobjc func waitForNonExistence(timeout: TimeInterval) -> Bool { poll(timeout) { !exists } }

    private func poll(_ timeout: TimeInterval, _ met: () -> Bool) -> Bool {
        let deadline = Date(timeIntervalSinceNow: timeout)
        while !met() {
            guard Date() < deadline else { return false }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05))
        }
        return true
    }
}

@MainActor
enum ShellLazyRows {
    static var lastAbove: [String: Bool] = [:]
}

@MainActor
func pollUntil(
    timeout: TimeInterval = shellTimeout, holding samples: Int = 1, _ met: () -> Bool
) -> XCTWaiter.Result {
    let deadline = Date(timeIntervalSinceNow: timeout)
    let interval: TimeInterval = samples > 1 ? 0.1 : 0.2
    var held = 0
    while true {
        held = met() ? held + 1 : 0
        if held >= samples { return .completed }
        guard Date() < deadline else { return .timedOut }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: interval))
    }
}

@MainActor
extension XCTestCase {
    func waitForSettled(_ elements: [XCUIElement], timeout: TimeInterval = shellTimeout) -> Bool {
        let deadline = Date(timeIntervalSinceNow: timeout)
        var previous: [CGRect] = []
        var unchanged = 0
        while Date() < deadline {
            let frames = elements.map { $0.exists ? $0.frame : .null }
            let present = !frames.contains { $0.isNull || $0.isEmpty }
            unchanged = present && frames == previous ? unchanged + 1 : 0
            if unchanged >= 3 { return true }
            previous = frames
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
        }
        return false
    }

    func waitForImage(of element: XCUIElement, timeout: TimeInterval = 5, _ met: (UIImage) -> Bool) -> Bool {
        let deadline = Date(timeIntervalSinceNow: timeout)
        while Date() < deadline {
            if element.exists, met(element.screenshot().image) { return true }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.2))
        }
        return false
    }

    func revealLazyRow(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let window = app.windows.firstMatch
        func clear() -> Bool {
            guard element.exists, element.isHittable else { return false }
            let bar = app.tabBars.firstMatch
            return !bar.exists || bar.frame.isEmpty || element.frame.maxY <= bar.frame.minY
        }
        let key = element.description
        var above = ShellLazyRows.lastAbove[key] ?? false
        var previous: String?
        for _ in 0..<24 {
            if element.waitForExistence(timeout: 0.3), clear() { return true }
            if element.exists {
                above = element.frame.midY < window.frame.midY
                ShellLazyRows.lastAbove[key] = above
            } else {
                let layout = window.debugDescription.replacingOccurrences(
                    of: "0x[0-9a-f]+", with: "", options: .regularExpression)
                if layout == previous { above.toggle() }
                previous = layout
            }
            let (start, end): (CGFloat, CGFloat) = above ? (0.4, 0.7) : (0.7, 0.4)
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start)).press(
                forDuration: 0.1, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: end)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        return clear()
    }

    @discardableResult
    func revealRootTop(in app: XCUIApplication) -> XCUIElement {
        let avatar = app.shellElement("shell.toolbar.avatar")
        for _ in 0..<12 {
            guard !avatar.waitForExistence(timeout: 1) else { break }
            app.swipeDown()
        }
        return avatar
    }

    func waitForValue(_ text: String, of field: XCUIElement) -> Bool {
        let typed = pollUntil { field.value as? String == text } == .completed
        if !typed { print("Field value: \(String(describing: field.value)); expected: \(text)") }
        return typed
    }

    func waitForBackground(_ app: XCUIApplication) -> Bool {
        pollUntil { [.runningBackground, .runningBackgroundSuspended].contains(app.state) } == .completed
    }

    func revealShellSidebarCell(_ root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        let control = app.cells["shell.tab.\(root)"]
        let window = app.windows.firstMatch
        for _ in 0..<8 {
            let visible = window.frame.insetBy(dx: 0, dy: 80)
            let cells = app.shellSidebarCells.allElementsBoundByIndex
            guard let lane = cells.first?.frame.midX else { break }
            let below: Bool
            if control.exists {
                let centre = control.frame.midY
                guard !control.isHittable || centre < visible.minY || centre > visible.maxY else { break }
                below = centre > visible.midY
            } else {
                let first = ShellRoot.allCases.first { app.cells["shell.tab.\($0)"].exists }
                below = first.map { $0.rawValue < root.rawValue } ?? true
            }
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: lane - window.frame.minX, dy: window.frame.height / 2))
            let distance = below ? -window.frame.height / 3 : window.frame.height / 3
            start.press(
                forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)), withVelocity: .slow,
                thenHoldForDuration: 0.1)
        }
        return control
    }

    func createAccountFixture(named title: String, balance: String, in app: XCUIApplication) async {
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        nameSetupAccount(title, in: app)
        guard await openSetupBalance(in: app) else { return }
        let opening = app.textFields["native.setup.opening"]
        guard
            await prepareNativeSetupControl(
                opening, before: "native.setup.save", in: app, usesHardwareInput: true)
        else { return }
        opening.tap()
        opening.typeText(balance)
        XCTAssertTrue(waitForValue(balance, of: opening))
        _ = pollUntil(timeout: 3) {
            let keyboard = app.keyboards.firstMatch
            return keyboard.exists && keyboard.frame.intersects(app.windows.firstMatch.frame)
        }
        let save = app.buttons["native.setup.save"]
        let result = pollUntil(holding: 3) {
            guard save.exists, save.isHittable, save.isEnabled,
                app.windows.firstMatch.frame.contains(save.frame)
            else { return false }
            let keyboard = app.keyboards.firstMatch
            return !keyboard.exists || !keyboard.frame.intersects(save.frame)
        }
        XCTAssertEqual(result, .completed, "The fixture must save through the visible, enabled Create account action.")
        save.tap()
        finishSetup(in: app)
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    func prepareNativeSetupControl(
        _ control: XCUIElement, before actionIdentifier: String, in app: XCUIApplication,
        usesHardwareInput: Bool = false
    ) async -> Bool {
        guard !app.scrollViews["native.setup.page"].exists else {
            revealSetup(control, in: app)
            XCTAssertTrue(control.isHittable, "The setup control must be visible clear of the bars and the keyboard.")
            return control.isHittable
        }
        let observation = ShellSetupReadiness(
            identifier: actionIdentifier, requiresEnabled: false, usesHardwareInput: usesHardwareInput)
        let placement = pollUntil(holding: 3) { observation.evaluate(in: app) }
        observation.retain(result: placement, name: "Native setup placement same-evaluation readiness", in: self)
        var movements: [String] = []
        if placement == .completed {
            for movement in 0...8 {
                guard let viewport = nativeSetupViewport(before: actionIdentifier, in: app) else { break }
                let before = control.exists ? control.frame : nil
                if let before, viewport.contains(before), control.isHittable { break }
                guard movement < 8 else { break }
                var displacement = -viewport.height * 0.5
                if let before {
                    guard !before.isEmpty, !before.isNull, !before.isInfinite,
                        before.minX >= viewport.minX, before.maxX <= viewport.maxX,
                        before.height <= viewport.height, !viewport.contains(before)
                    else { break }
                    displacement = viewport.midY - before.midY
                }
                let margin = min(44, viewport.height * 0.1)
                let distance = min(abs(displacement), viewport.height - 2 * margin)
                guard distance > 0 else { break }
                let window = app.windows.firstMatch
                let startY = displacement > 0 ? viewport.minY + margin : viewport.maxY - margin
                let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                    CGVector(dx: viewport.midX - window.frame.minX, dy: startY - window.frame.minY))
                start.press(
                    forDuration: 0.05,
                    thenDragTo: start.withOffset(CGVector(dx: 0, dy: displacement > 0 ? distance : -distance)),
                    withVelocity: .slow, thenHoldForDuration: 0.1)
                movements.append(
                    "movement: \(movement + 1); viewport: \(viewport); before: \(String(describing: before)); "
                        + "travel: \(displacement > 0 ? distance : -distance); "
                        + "after: \(control.exists ? String(describing: control.frame) : "absent")")
            }
        }
        let viewport = nativeSetupViewport(before: actionIdentifier, in: app)
        let keyboard = app.keyboards.firstMatch
        let action = app.buttons[actionIdentifier]
        let ready =
            placement == .completed && control.exists && !control.frame.isEmpty
            && viewport?.contains(control.frame) == true && control.isHittable
        let geometry = XCTAttachment(
            string:
                "placement: \(placement); post-wait geometry (not the placement evaluation): "
                + "control: \(control.exists ? String(describing: control.frame) : "absent"); "
                + "viewport: \(String(describing: viewport)); window: \(app.windows.firstMatch.frame); "
                + "action: \(action.exists ? String(describing: action.frame) : "absent"); "
                + "keyboard: \(keyboard.exists ? String(describing: keyboard.frame) : "absent"); "
                + "movements: \(movements.count)/8\n" + movements.joined(separator: "\n") + "\n" + app.debugDescription)
        geometry.name = "Native setup control visibility"; geometry.lifetime = .keepAlways; add(geometry)
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Native setup control before one tap"; capture.lifetime = .keepAlways; add(capture)
        XCTAssertTrue(
            ready, "The complete setup control must be visible and hittable clear of the native bars and keyboard.")
        return ready
    }

    private func nativeSetupViewport(before actionIdentifier: String, in app: XCUIApplication) -> CGRect? {
        let forms = app.collectionViews
        let form = forms.firstMatch
        let action = app.buttons[actionIdentifier]
        guard forms.count == 1, form.exists, app.navigationBars.firstMatch.exists, action.exists,
            let navigation = app.visibleNavigationBarBottom()
        else { return nil }
        let content = form.frame.intersection(app.windows.firstMatch.frame)
        guard !content.isEmpty, !content.isNull, !content.isInfinite else { return nil }
        let top = max(content.minY, navigation)
        var bottom = min(content.maxY, action.frame.minY)
        let reason = app.staticTexts["\(actionIdentifier).reason"]
        if reason.exists, !reason.frame.isEmpty { bottom = min(bottom, reason.frame.minY) }
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists, content.intersects(keyboard.frame) { bottom = min(bottom, keyboard.frame.minY) }
        guard bottom > top else { return nil }
        return CGRect(x: content.minX, y: top, width: content.width, height: bottom - top)
    }
}

@MainActor
final class SettledFrame {
    private var last: CGRect?

    func repeats(_ frame: CGRect) -> Bool {
        defer { last = frame }
        return last == frame
    }
}
