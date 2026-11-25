import XCTest

/// These waits replace the XCTest waits of the same name at each call site in the test targets. An XCTest wait
/// makes its first check after one second, and that second was 29% of the measured UI test time. These check at
/// once, then every 50 ms. The run loop turns between checks, as it does in an XCTest wait.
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

/// Waits that tolerate slow input and lazy lists.
@MainActor
extension XCTestCase {
    /// Reaches an element of a lazy root list. At the largest text size the rows above can fill the window, and
    /// the list builds a row only near the window. Slow drags have no momentum, so the row stays where they end.
    /// The floating tab bar covers the list end, and XCUITest still reports a covered row as hittable, so the row
    /// must end above the tab bar.
    func revealLazyRow(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let window = app.windows.firstMatch
        func clear() -> Bool {
            guard element.exists, element.isHittable else { return false }
            let bar = app.tabBars.firstMatch
            return !bar.exists || bar.frame.isEmpty || element.frame.maxY <= bar.frame.minY
        }
        // A row that exists shows the direction. A row that does not exist is first looked for further down the
        // list, then back up, because a page can open scrolled past it.
        for step in 0..<24 {
            if element.waitForExistence(timeout: 1), clear() { return true }
            let above = element.exists ? element.frame.midY < window.frame.midY : step >= 12
            let (start, end): (CGFloat, CGFloat) = above ? (0.4, 0.7) : (0.7, 0.4)
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start)).press(
                forDuration: 0.1, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: end)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        return clear()
    }

    /// The avatar leaves the toolbar while the space menu of the root is out of view. A root that a test scrolled
    /// returns to its top before the test reads the avatar.
    @discardableResult
    func revealRootTop(in app: XCUIApplication) -> XCUIElement {
        let avatar = app.shellElement("shell.toolbar.avatar")
        for _ in 0..<12 where !avatar.waitForExistence(timeout: 1) { app.swipeDown() }
        return avatar
    }

    /// Waits for typed text: on a keyboard without the typed letters, the field gets the rest of the text after
    /// `typeText` returns.
    func waitForValue(_ text: String, of field: XCUIElement) -> Bool {
        let predicate = NSPredicate { _, _ in MainActor.assumeIsolated { field.value as? String == text } }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let typed = XCTWaiter.wait(for: [expectation], timeout: shellTimeout) == .completed
        if !typed { print("Field value: \(String(describing: field.value)); expected: \(text)") }
        return typed
    }

    /// Waits for the app to leave the foreground. Under load the app can reach the suspended state before a slow
    /// poll sees `.runningBackground`.
    func waitForBackground(_ app: XCUIApplication) -> Bool {
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated { [.runningBackground, .runningBackgroundSuspended].contains(app.state) }
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        return XCTWaiter.wait(for: [expectation], timeout: shellTimeout) == .completed
    }

    /// At the largest text size the rows of the sidebar are taller than the sidebar, so a row can be outside the
    /// window. A tap on its centre then selects nothing. The sidebar scrolls, as it does for a person.
    /// Returns the control.
    func revealShellSidebarCell(_ control: XCUIElement, in app: XCUIApplication) -> XCUIElement {
        guard control.elementType == .cell else { return control }
        let window = app.windows.firstMatch
        for _ in 0..<4 {
            // The sidebar header and the Settings bar cover the top and the bottom edge.
            let visible = window.frame.insetBy(dx: 0, dy: 80)
            let centre = control.frame.midY
            guard centre < visible.minY || centre > visible.maxY else { break }
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: control.frame.midX - window.frame.minX, dy: window.frame.height / 2))
            let distance = centre > visible.maxY ? -window.frame.height / 3 : window.frame.height / 3
            start.press(
                forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)), withVelocity: .slow,
                thenHoldForDuration: 0.1)
        }
        return control
    }

    /// Creates an account for feature tests. The Simulator can enter text with its keyboard off-screen.
    /// Setup tests separately check software keyboard geometry.
    func createAccountFixture(named title: String, balance: String, in app: XCUIApplication) async {
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        let name = app.textFields["native.setup.account"]
        name.tap()
        name.typeText(title)
        XCTAssertTrue(waitForValue(title, of: name))
        let opening = app.textFields["native.setup.opening"]
        guard
            await prepareNativeSetupControl(
                opening, before: "native.setup.save", in: app, usesHardwareInput: true)
        else { return }
        opening.tap()
        opening.typeText(balance)
        XCTAssertTrue(waitForValue(balance, of: opening))
        let save = app.buttons["native.setup.save"]
        let ready = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                guard save.exists, save.isHittable, save.isEnabled,
                    app.windows.firstMatch.frame.contains(save.frame)
                else { return false }
                let keyboard = app.keyboards.firstMatch
                return !keyboard.exists || !keyboard.frame.intersects(save.frame)
            }
        }
        let result = await XCTWaiter.fulfillment(
            of: [XCTNSPredicateExpectation(predicate: ready, object: nil)], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, "The fixture must save through the visible, enabled Create account action.")
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    /// A native setup control must fit clear of navigation, the keyboard, and the fixed action before one tap.
    func prepareNativeSetupControl(
        _ control: XCUIElement, before actionIdentifier: String, in app: XCUIApplication,
        usesHardwareInput: Bool = false
    ) async -> Bool {
        let observation = ShellSetupReadiness(
            identifier: actionIdentifier, requiresEnabled: false, usesHardwareInput: usesHardwareInput)
        let keyboardPlacement = NSPredicate { _, _ in
            MainActor.assumeIsolated { observation.evaluate(in: app) }
        }
        let keyboardExpectation = XCTNSPredicateExpectation(predicate: keyboardPlacement, object: nil)
        let placement = await XCTWaiter.fulfillment(of: [keyboardExpectation], timeout: shellTimeout)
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
                // Gesture endpoints need clear space, not a full control target at each end.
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
        // A blocked action shows its reason line above the action in the same docked bar.
        let reason = app.staticTexts["\(actionIdentifier).reason"]
        if reason.exists, !reason.frame.isEmpty { bottom = min(bottom, reason.frame.minY) }
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists, content.intersects(keyboard.frame) { bottom = min(bottom, keyboard.frame.minY) }
        guard bottom > top else { return nil }
        return CGRect(x: content.minX, y: top, width: content.width, height: bottom - top)
    }
}
