import UIKit
import XCTest

/// Launch arguments of the shell UI tests.
enum ShellLaunch {
    /// English with the POSIX locale, as the earlier launch tests used.
    static let english = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US_POSIX"]

    /// Russian for the language and the region.
    static let russian = ["-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]

    /// The largest accessibility text size.
    static let largestText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
}

@MainActor
extension XCTestCase {
    /// Measure native activation at the corners of a 44-point target, outside the observed 38-point AX frame.
    func probeRussianEntryCommandTargets(amount: XCUIElement, in app: XCUIApplication) -> Bool {
        let expectedRaw = amount.value as? String
        let keyboardWasPresent = app.keyboards.firstMatch.exists
        let cancel = app.buttons["native.entry.cancel"]
        let method = app.buttons.matching(NSPredicate(format: "label == %@", "Выбрать способ")).firstMatch
        for command in [cancel, method] {
            for (horizontal, vertical) in [(-21.5, -21.5), (21.5, -21.5), (-21.5, 21.5), (21.5, 21.5)] {
                let frame = command.frame
                let point = CGPoint(x: frame.midX + horizontal, y: frame.midY + vertical)
                let target = CGRect(x: frame.midX - 22, y: frame.midY - 22, width: 44, height: 44)
                let window = app.windows.firstMatch
                let otherCommands = [cancel, method].filter { $0.label != command.label }
                let keyboard = app.keyboards.firstMatch
                let clear = !keyboard.exists || !target.intersects(keyboard.frame)
                let fits =
                    window.frame.contains(target) && target.contains(point)
                    && otherCommands.allSatisfy { !target.intersects($0.frame) } && clear
                XCTAssertTrue(command.isEnabled && command.isHittable)
                XCTAssertTrue(fits, "The measured target must be clear of the keyboard and other command.")
                guard fits, command.isEnabled, command.isHittable else { return false }
                let receipt = "command: \(command.label); AX frame: \(frame); sample square: \(target); point: \(point)"
                let before = XCTAttachment(string: receipt + "\n" + app.debugDescription)
                before.name = "Native command corner before tap"; before.lifetime = .keepAlways; add(before)
                window.coordinate(withNormalizedOffset: .zero).withOffset(
                    CGVector(dx: point.x - window.frame.minX, dy: point.y - window.frame.minY)
                ).tap()
                let keepEditing = app.buttons["Продолжить редактирование"]
                let opened = keepEditing.waitForExistence(timeout: shellTimeout)
                let dialog = XCTAttachment(string: receipt + "; opened: \(opened)\n" + app.debugDescription)
                dialog.name = "Native command corner dialog"; dialog.lifetime = .keepAlways; add(dialog)
                let pixels = XCTAttachment(screenshot: app.screenshot())
                pixels.name = "Native command corner dialog"; pixels.lifetime = .keepAlways; add(pixels)
                XCTAssertTrue(opened, "One corner tap must activate the intended native command: \(receipt)")
                guard opened else { return false }
                let correctDialog = app.staticTexts["Оставить черновик?"].exists
                XCTAssertTrue(correctDialog)
                guard correctDialog else { return false }
                keepEditing.tap()
                let closed = keepEditing.waitForNonExistence(timeout: shellTimeout)
                XCTAssertTrue(closed)
                guard closed else { return false }
                XCTAssertEqual(amount.value as? String, expectedRaw)
                if keyboardWasPresent, !keyboard.exists { amount.tap() }
                let restored =
                    keyboardWasPresent
                    ? keyboard.waitForExistence(timeout: shellTimeout)
                    : keyboard.waitForNonExistence(timeout: shellTimeout)
                XCTAssertTrue(restored, "Keep editing must restore the previous keyboard state.")
                XCTAssertEqual(amount.value as? String, expectedRaw)
                let unsaved = !app.shellElement("native.entry.saved").exists
                XCTAssertTrue(unsaved)
                guard restored, amount.value as? String == expectedRaw, unsaved else { return false }
            }
        }
        return true
    }

    /// Keep the localized entry commands reachable in every keyboard phase, regardless of bar axis.
    func assertRussianEntryCommands(_ phase: String, amount: XCUIElement, in app: XCUIApplication) {
        let previousFailurePolicy = continueAfterFailure
        continueAfterFailure = true
        defer { continueAfterFailure = previousFailurePolicy }
        let cancel = app.buttons.matching(identifier: "native.entry.cancel")
        let method = app.buttons.matching(NSPredicate(format: "label == %@", "Выбрать способ"))
        let commands = cancel.allElementsBoundByIndex + method.allElementsBoundByIndex
        let observations = commands.map {
            "identifier: \($0.identifier); label: \($0.label); frame: \($0.frame); "
                + "enabled: \($0.isEnabled); hittable: \($0.isHittable)"
        }
        let window = app.windows.firstMatch.frame
        let geometry = XCTAttachment(
            string: "phase: \(phase); window: \(window); Cancel count: \(cancel.count); "
                + "Choose method count: \(method.count); raw Amount: \(String(describing: amount.value)); "
                + "navigation: \(app.navigationBars.allElementsBoundByIndex.map(\.frame)); "
                + "toolbars: \(app.toolbars.allElementsBoundByIndex.map(\.frame))\n"
                + observations.joined(separator: "\n") + "\n" + app.debugDescription)
        geometry.name = "Native Entry bar \(phase) AX"; geometry.lifetime = .keepAlways; add(geometry)
        let pixels = XCTAttachment(screenshot: app.screenshot())
        pixels.name = "Native Entry bar \(phase) pixels"; pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertEqual(cancel.count, 1, "Keep one native Cancel command.")
        XCTAssertEqual(method.count, 1, "Keep one native Choose method command.")
        if cancel.count == 1 { XCTAssertEqual(cancel.firstMatch.label, "Отменить") }
        for command in commands {
            XCTAssertTrue(command.isEnabled)
            XCTAssertTrue(command.isHittable)
            XCTAssertTrue(window.contains(command.frame))
            XCTAssertFalse(command.frame.isEmpty || command.frame.isNull || command.frame.isInfinite)
        }
    }

    /// A native setup control must fit clear of navigation, the keyboard, and the fixed action before one tap.
    func prepareNativeSetupControl(
        _ control: XCUIElement, before actionIdentifier: String, in app: XCUIApplication
    ) async -> Bool {
        let placement = await waitForNativeSetupKeyboard(before: actionIdentifier, in: app)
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
                "placement: \(placement); control: \(control.exists ? String(describing: control.frame) : "absent"); "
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

    private func waitForNativeSetupKeyboard(
        before actionIdentifier: String, in app: XCUIApplication
    ) async -> XCTWaiter.Result {
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                let keyboard = app.keyboards.firstMatch
                let action = app.buttons[actionIdentifier]
                let window = app.windows.firstMatch.frame
                guard action.exists, !action.frame.isEmpty, window.contains(action.frame) else { return false }
                guard keyboard.exists else { return true }
                let frame = keyboard.frame
                return !frame.isEmpty && window.contains(frame) && action.frame.maxY <= frame.minY
            }
        }
        if predicate.evaluate(with: nil) { return .completed }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        return await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
    }

    private func nativeSetupViewport(before actionIdentifier: String, in app: XCUIApplication) -> CGRect? {
        let forms = app.collectionViews
        let form = forms.firstMatch
        let navigation = app.navigationBars.firstMatch
        let action = app.buttons[actionIdentifier]
        guard forms.count == 1, form.exists, navigation.exists, action.exists else { return nil }
        let content = form.frame.intersection(app.windows.firstMatch.frame)
        guard !content.isEmpty, !content.isNull, !content.isInfinite else { return nil }
        let top = max(content.minY, navigation.frame.maxY)
        var bottom = min(content.maxY, action.frame.minY)
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists, content.intersects(keyboard.frame) { bottom = min(bottom, keyboard.frame.minY) }
        guard bottom > top else { return nil }
        return CGRect(x: content.minX, y: top, width: content.width, height: bottom - top)
    }

    func waitForNativeKeyboard(in app: XCUIApplication) -> Bool {
        let keyboard = app.keyboards.firstMatch
        let window = app.windows.firstMatch
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                keyboard.exists && ShellFrameContainment.contains(keyboard.frame, in: window.frame)
            }
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let ready = XCTWaiter.wait(for: [expectation], timeout: shellTimeout) == .completed
        XCTAssertTrue(
            ready,
            "The visible native keyboard must fit inside the application window before financial input; "
                + "keyboard: \(keyboard.exists ? String(describing: keyboard.frame) : "absent"); "
                + "window: \(window.frame)"
        )
        return ready
    }

    /// Keyboard reflow must update the native action's activation frame before the one standard tap.
    func waitForNativeAction(
        _ action: XCUIElement, in app: XCUIApplication, requiresVisibleKeyboard: Bool = false
    ) async -> Bool {
        let observation = NativeActionReadinessObservation()
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                observation.evaluate(action, in: app, requiresVisibleKeyboard: requiresVisibleKeyboard)
            }
        }
        // The first AX snapshot can outlast the transition wait even when the action is ready.
        let result: XCTWaiter.Result
        if observation.evaluate(action, in: app, requiresVisibleKeyboard: requiresVisibleKeyboard) {
            result = .completed
        } else {
            let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
            result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        }
        let keyboard = app.keyboards.firstMatch
        let keyboardFrame = keyboard.exists ? String(describing: keyboard.frame) : "absent"
        let originalGeometry =
            action.exists
            ? "action: \(action.frame); keyboard: \(keyboardFrame); enabled: \(action.isEnabled)"
            : "action absent; keyboard: \(keyboardFrame)\n" + app.debugDescription
        let geometry = XCTAttachment(
            string: originalGeometry + "; requires visible keyboard: \(requiresVisibleKeyboard)"
                + "\nwaiter result: \(result) (raw \(result.rawValue)); "
                + "trace limit: 32; overflow: \(observation.overflow)\n"
                + "Monotonic seconds from readiness entry; phase elapsed includes local guard overhead.\n"
                + observation.evaluations.joined(separator: "\n"),
        )
        geometry.name = "Native action keyboard readiness"
        geometry.lifetime = .keepAlways
        add(geometry)
        return result == .completed
    }
}

@MainActor
private final class NativeActionReadinessObservation {
    private let waitStarted = ProcessInfo.processInfo.systemUptime
    private(set) var evaluations: [String] = []
    private(set) var overflow = 0

    func evaluate(_ action: XCUIElement, in app: XCUIApplication, requiresVisibleKeyboard: Bool) -> Bool {
        let started = ProcessInfo.processInfo.systemUptime
        var phaseStarted = started
        var phases: [String] = []
        var ready = false
        func phase(_ name: String, value: String) {
            let ended = ProcessInfo.processInfo.systemUptime
            phases.append("\(name): \(value); elapsed: \(ended - phaseStarted)")
            phaseStarted = ended
        }
        defer {
            let ended = ProcessInfo.processInfo.systemUptime
            if evaluations.count < 32 {
                evaluations.append(
                    "start: \(started - waitStarted); end: \(ended - waitStarted); "
                        + "ready: \(ready); " + phases.joined(separator: " | "),
                )
            } else {
                overflow += 1
            }
        }
        let exists = action.exists
        phase("action.exists", value: String(exists))
        guard exists else { return false }
        let enabled = action.isEnabled
        phase("action.isEnabled", value: String(enabled))
        guard enabled else { return false }
        let frame = action.frame
        phase("action.frame", value: String(describing: frame))
        let window = app.windows.firstMatch.frame
        phase("window.frame", value: String(describing: window))
        guard !frame.isNull, !frame.isInfinite, !frame.isEmpty,
            [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy(\.isFinite), window.contains(frame)
        else { return false }
        let keyboard = app.keyboards.firstMatch
        let keyboardExists = keyboard.exists
        phase("keyboard.exists", value: String(keyboardExists))
        guard !requiresVisibleKeyboard || keyboardExists else { return false }
        if keyboardExists {
            let keyboardFrame = keyboard.frame
            phase("keyboard.frame", value: String(describing: keyboardFrame))
            if requiresVisibleKeyboard {
                guard ShellFrameContainment.contains(keyboardFrame, in: window) else { return false }
            }
            guard frame.maxY <= keyboardFrame.minY else { return false }
        }
        ready = action.isHittable
        phase("action.isHittable", value: String(ready))
        return ready
    }
}

/// The five roots in the order of the tab bar. The raw value is the position of the tab.
enum ShellRoot: Int, CaseIterable {
    case overview
    case transactions
    case planning
    case capital
    case analytics

    /// Complete labels for the native tab and sidebar controls in the supported languages.
    var titles: [String] {
        let english = ["Overview", "Transactions", "Planning", "Capital", "Analytics"]
        let russian = ["Обзор", "Операции", "Планирование", "Капитал", "Аналитика"]
        return [english[rawValue], russian[rawValue]]
    }

    /// The identifier of the context item of the root.
    var contextIdentifier: String {
        switch self {
        case .transactions: "shell.toolbar.search"
        case .analytics: "shell.toolbar.askAI"
        case .overview, .planning, .capital: "shell.toolbar.amounts"
        }
    }

    /// The identifier of the empty state of the root.
    var emptyIdentifier: String { "shell.empty.\(self)" }
}

/// The bounded wait of the shell UI tests, in seconds.
let shellTimeout: TimeInterval = 10

/// XCTest guarantees that synchronous teardown blocks run on the main thread. Keep cleanup synchronous:
/// failure interruption can hold the main actor while XCTest waits for an asynchronous teardown to finish.
nonisolated func restoreShellPortrait() {
    precondition(Thread.isMainThread, "XCTest orientation cleanup must run on its documented main thread.")
    MainActor.assumeIsolated {
        XCUIDevice.shared.orientation = .portrait
        let screenshot = XCUIScreen.main.screenshot()
        XCTContext.runActivity(named: "Canonical portrait cleanup") { activity in
            attachShellOrientation(screenshot, named: "Canonical portrait cleanup", to: activity)
        }
        XCTAssertEqual(
            XCUIDevice.shared.orientation, .portrait, "The fixture must return its dedicated device to portrait.")
        XCTAssertEqual(
            screenshot.image.imageOrientation, .up, "The canonical portrait capture must have upright metadata.")
        XCTAssertLessThan(
            screenshot.image.size.width, screenshot.image.size.height, "The actual screen must be portrait.")
    }
}

@MainActor
private func attachShellOrientation(_ screenshot: XCUIScreenshot, named name: String, to activity: any XCTActivity) {
    let image = screenshot.image
    let metadata = XCTAttachment(
        string: "provider orientation: \(XCUIDevice.shared.orientation.rawValue); "
            + "actual image orientation: \(image.imageOrientation.rawValue); size: \(image.size); "
            + "scale: \(image.scale); pixels: \(image.cgImage?.width ?? 0)×\(image.cgImage?.height ?? 0)")
    metadata.name = name + " metadata"
    metadata.lifetime = .keepAlways
    activity.add(metadata)
    let pixels = XCTAttachment(screenshot: screenshot)
    pixels.name = name
    pixels.lifetime = .keepAlways
    activity.add(pixels)
}

@MainActor
extension XCUIApplication {
    /// The first element with the identifier, whatever its type. An identifier sits on buttons, menus,
    /// `ContentUnavailableView`, and the privacy cover, so a query for one element type would miss some.
    func shellElement(_ identifier: String) -> XCUIElement {
        descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// The first static text with the identifier. On iOS 26.5 the first element with the identifier of a
    /// `ContentUnavailableView` is its image, so a test reads the text of an empty state from here.
    func shellText(_ identifier: String) -> XCUIElement {
        staticTexts.matching(identifier: identifier).firstMatch
    }

    /// The native root control. iPad identifiers take precedence over copy,
    /// and a back button cannot substitute for a destination.
    func shellRootControl(_ root: ShellRoot) -> XCUIElement {
        if tabBars.firstMatch.exists {
            return tabBars.buttons.element(boundBy: root.rawValue)
        }
        let identifier = "shell.tab.\(root)"
        let identified = [
            cells.matching(identifier: identifier).firstMatch,
            buttons.matching(identifier: identifier).firstMatch,
        ]
        if let control = identified.first(where: { $0.exists && $0.isHittable }) { return control }
        let title = NSPredicate(format: "label IN %@ AND identifier != %@", root.titles as NSArray, "BackButton")
        let cell = cells.matching(title).firstMatch
        if cell.exists && cell.isHittable { return cell }
        return buttons.matching(title).firstMatch
    }

    /// Native iOS 27.1 sidebar buttons can expose their system title without an identifier.
    func shellSidebarToggle() -> XCUIElement {
        buttons.matching(
            NSPredicate(
                format: "identifier ==[c] %@ OR label ==[c] %@ OR label ==[c] %@",
                "ToggleSidebar", "Toggle sidebar", "Включить или выключить боковое меню")
        ).firstMatch
    }
}

extension XCUIElementSnapshot {
    /// Every descendant of the snapshot, depth first. One snapshot resolves the tree once, so a test that reads many
    /// elements does not query the app for each of them.
    var allDescendants: [any XCUIElementSnapshot] {
        children.flatMap { [$0] + $0.allDescendants }
    }

    /// The chain of snapshots from this one down to the first descendant that matches, depth first. The chain is
    /// empty when nothing matches.
    func chain(toFirst matches: (any XCUIElementSnapshot) -> Bool) -> [any XCUIElementSnapshot] {
        let node: any XCUIElementSnapshot = self
        if matches(node) { return [node] }
        for child in children {
            let rest = child.chain(toFirst: matches)
            if !rest.isEmpty { return [node] + rest }
        }
        return []
    }
}

@MainActor
extension XCTestCase {
    /// Waits for actual screen metadata, rather than crediting the device orientation getter.
    func waitForShellScreenOrientation(_ orientation: UIImage.Orientation) async -> Bool {
        let predicate = NSPredicate { _, _ in
            // Async fulfillment evaluates this predicate on the main actor, as the SDK documents.
            MainActor.assumeIsolated { XCUIScreen.main.screenshot().image.imageOrientation == orientation }
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        let screenshot = XCUIScreen.main.screenshot()
        XCTContext.runActivity(named: "Actual physical pose wait expected \(orientation.rawValue)") { activity in
            attachShellOrientation(
                screenshot, named: "Actual physical pose wait expected \(orientation.rawValue)", to: activity)
            let metadata = XCTAttachment(string: "waiter: \(result.rawValue)")
            metadata.name = "Actual physical pose readiness result"
            metadata.lifetime = .keepAlways
            activity.add(metadata)
        }
        return result == .completed
    }

    /// Launches the app with the arguments and terminates it when the test ends. A missing element then costs one
    /// bounded wait, because the test stops at its first failure.
    func launchShell(_ arguments: [String]) -> XCUIApplication {
        continueAfterFailure = false
        let bundleIdentifier = "dev.po4yka.veyrandi"
        let app = XCUIApplication(bundleIdentifier: bundleIdentifier)
        app.launchArguments = arguments
        app.launch()
        addTeardownBlock { app.terminate() }
        let header = String(app.debugDescription.prefix { $0 != "\n" })
        guard header.hasPrefix("Attributes: Application,"), let marker = header.range(of: "pid: "),
            let pid = Int32(header[marker.upperBound...].prefix(while: \.isNumber)), pid > 0
        else {
            XCTFail("The exact launched AUT must provide a positive public Application-header PID.")
            return app
        }
        print("VEYRANDI_AUT_PID bundle=\(bundleIdentifier) pid=\(pid) origin=launchShell")
        return app
    }

    /// Establishes the accepted shell through native setup in a fresh store retained by this app's launch arguments.
    func launchAcceptedShell(_ arguments: [String]) async -> XCUIApplication {
        let app = launchShell(arguments + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        let currency = app.buttons["EUR"].firstMatch
        guard await prepareNativeSetupControl(currency, before: "native.setup.continue", in: app) else { return app }
        currency.tap()
        let next = app.buttons["native.setup.continue"]
        let nextReady = await waitForNativeAction(next, in: app)
        XCTAssertTrue(nextReady)
        guard nextReady else { return app }
        next.tap()

        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        guard waitForNativeKeyboard(in: app) else { return app }
        account.typeText("Shell fixture account")
        XCTAssertEqual(account.value as? String, "Shell fixture account")
        let opening = app.textFields["native.setup.opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: shellTimeout))
        guard await prepareNativeSetupControl(opening, before: "native.setup.save", in: app) else { return app }
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return app }
        opening.typeText("0")
        XCTAssertEqual(opening.value as? String, "0")

        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready, "The native first-account save must be ready above the keyboard.")
        save.tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        return app
    }

    /// Reveals an Overview row after lazy content loads, without assuming that the root is the accounts section.
    func revealNativeOverview(
        _ element: XCUIElement, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line
    ) {
        let scroll = app.scrollViews["native.accounts"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: shellTimeout), file: file, line: line)
        var positions: [String] = []
        for attempt in 0..<16 {
            let viewport = scroll.frame.intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100))
            let exists = element.exists
            let hittable = exists && element.isHittable
            let target = exists ? element.frame : .null
            positions.append("attempt: \(attempt); viewport: \(viewport); target: \(target); hittable: \(hittable)")
            if exists && hittable && viewport.contains(target) { return }
            guard exists else { scroll.swipeUp(); continue }
            guard !viewport.isNull, !viewport.isEmpty, !target.isEmpty, target.height <= viewport.height else {
                break
            }
            let above = max(0, viewport.minY - target.minY)
            let below = max(0, target.maxY - viewport.maxY)
            guard above > 0 || below > 0 else { break }
            let moveUp = below > 0
            // Small overflow still needs enough movement to activate the native scroll gesture.
            let distance = min(viewport.height * 0.35, max(44, (moveUp ? below : above) + 4))
            let window = app.windows.firstMatch
            let origin = window.coordinate(withNormalizedOffset: .zero)
            // The root has 20-point horizontal padding; its gutter avoids chart selection gestures.
            let dragX = min(viewport.minX + 8, viewport.midX) - window.frame.minX
            let start = origin.withOffset(
                CGVector(dx: dragX, dy: viewport.midY - window.frame.minY))
            let end = origin.withOffset(
                CGVector(
                    dx: dragX,
                    dy: viewport.midY - window.frame.minY + (moveUp ? -distance : distance)))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        let frames = positions.joined(separator: "\n")
        let diagnostics = frames + "\n" + app.debugDescription
        let geometry = XCTAttachment(string: diagnostics)
        geometry.name = "Overview row positioning frames and hierarchy"; geometry.lifetime = .keepAlways; add(geometry)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "Overview row at positioning failure"; image.lifetime = .keepAlways; add(image)
        XCTAssertTrue(
            element.exists, "The Overview item must exist after scrolling.\n" + diagnostics, file: file, line: line)
        XCTAssertTrue(
            element.isHittable, "The Overview item must be reachable.\n" + diagnostics, file: file, line: line)
        XCTAssertTrue(
            scroll.frame.intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100)).contains(element.frame),
            "The Overview item must fit above the tab bar.\n" + diagnostics, file: file, line: line)
    }

    /// The native control of the root. Phone tests find a tab by position and label, because the system exposes the
    /// `shell.tab.*` identifier to XCUITest late or not at all: never at launch on the iOS 26.5 runtime, and on many
    /// launches not on the iOS 27.0 runtime either (design decision 20). The iPad sidebar exposes a cell; its top
    /// tab bar exposes a navigation-bar button. Both accept the identifier or the complete localized label.
    func shellTabButton(_ root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        app.shellRootControl(root)
    }

    /// The context item of the root.
    func shellContextItem(_ root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        app.shellElement(root.contextIdentifier)
    }

    /// Selects the tab of the root and asserts that it is selected.
    func selectShellRoot(_ root: ShellRoot, in app: XCUIApplication) {
        var tab = shellTabButton(root, in: app)
        if !tab.exists || !tab.isHittable || shellTabOverlapsPaging(tab, in: app) {
            let sidebar = app.shellSidebarToggle()
            if sidebar.exists && sidebar.isHittable {
                sidebar.tap()
                tab = shellTabButton(root, in: app)
            }
        }
        XCTAssertTrue(tab.waitForExistence(timeout: shellTimeout), "The tab of \(root) must exist.")
        tab.tap()
        let selected = NSPredicate(
            format: "selected == true AND identifier != %@ AND (identifier == %@ OR label IN %@)",
            "BackButton", "shell.tab.\(root)", root.titles as NSArray)
        let selectedControl = app.descendants(matching: .any).matching(selected).firstMatch
        var openedForSelection = false
        if !selectedControl.exists {
            let sidebar = app.shellSidebarToggle()
            if sidebar.exists && sidebar.isHittable {
                sidebar.tap()
                openedForSelection = true
            }
        }
        XCTAssertTrue(
            selectedControl.waitForExistence(timeout: shellTimeout),
            "The tab of \(root) must be selected after the tap.")
        if openedForSelection {
            let sidebar = app.shellSidebarToggle()
            XCTAssertTrue(sidebar.exists && sidebar.isHittable, "The native sidebar must close after selection review.")
            sidebar.tap()
        }
    }

    /// A native top-tab page can expose the frame of a clipped tab as hittable. The visible paging button
    /// covers that frame, so selection must use the sidebar instead of tapping the clipped tab centre.
    private func shellTabOverlapsPaging(_ control: XCUIElement, in app: XCUIApplication) -> Bool {
        guard !app.tabBars.firstMatch.exists, control.exists, control.elementType != .cell else { return false }
        let pagingLabels = ["Next Page", "Previous Page", "Следующая страница", "Предыдущая страница"]
        let paging = app.buttons.matching(NSPredicate(format: "label IN[c] %@", pagingLabels as NSArray))
        for button in paging.allElementsBoundByIndex where button.isHittable {
            let overlap = control.frame.intersection(button.frame)
            if overlap.width > 0 && overlap.height > 0 { return true }
        }
        return false
    }

    /// Taps the control with the identifier and waits for the Close control of the sheet that it opens.
    func openShellSheet(from identifier: String, in app: XCUIApplication) {
        let control = app.shellElement(identifier)
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout), "\(identifier) must exist.")
        control.tap()
        let close = app.shellElement("shell.sheet.close")
        XCTAssertTrue(close.waitForExistence(timeout: shellTimeout), "\(identifier) must open a sheet.")
    }

    /// Closes the open sheet with its Close control and waits until the control is gone.
    func closeShellSheet(in app: XCUIApplication) {
        let close = app.shellElement("shell.sheet.close")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: shellTimeout), "The sheet must close.")
    }

    /// Opens the More menu of the selected root and returns its Hide amounts item.
    func openShellMoreMenu(root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        let more = app.shellElement("shell.toolbar.more")
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout), "More must exist on \(root).")
        more.tap()
        let item = app.shellElement("shell.more.amounts")
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout), "The More menu must open on \(root).")
        return item
    }

    /// Closes the open menu with a tap outside it, without a choice.
    func dismissShellMenu(_ item: XCUIElement, root: ShellRoot, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let windowFrame = window.frame
        let bars = window.navigationBars.matching(NSPredicate(format: "identifier IN %@", root.titles))
        let navigation = bars.count == 1 ? bars.firstMatch.frame : CGRect.null
        let identifier = item.exists ? item.identifier : ""
        let menus = app.collectionViews.containing(.button, identifier: identifier)
        let count = identifier.isEmpty ? 0 : menus.count
        let menuFrame = count == 1 ? menus.firstMatch.frame : CGRect.null
        let commands = count == 1 ? menus.firstMatch.buttons.allElementsBoundByIndex.map(\.frame) : []
        let point = nativeMenuDismissalPoint(
            window: windowFrame, navigation: navigation, menu: menuFrame, commands: commands)
        let facts = XCTAttachment(
            string: "root: \(root); owning collections: \(count); window: \(windowFrame); menu: \(menuFrame); "
                + "navigation bars/frame: \(bars.count)/\(navigation); commands: \(commands); "
                + "outside point: \(String(describing: point))\n\n\(app.debugDescription)")
        facts.name = "Native menu before outside dismissal geometry"; facts.lifetime = .keepAlways; add(facts)
        let pixels = XCTAttachment(screenshot: window.screenshot())
        pixels.name = "Native menu before outside dismissal"; pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertEqual(count, 1, "The menu item must have one owning native collection.")
        XCTAssertEqual(bars.count, 1, "The dismissal surface must have one native root navigation bar.")
        XCTAssertNotNil(point, "A measured point outside the complete menu and every command must exist.")
        guard let point else { return }
        window.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: point.x - windowFrame.minX, dy: point.y - windowFrame.minY)
        ).tap()
        XCTAssertTrue(item.waitForNonExistence(timeout: shellTimeout), "The menu must close on \(root).")
    }

    private func nativeMenuDismissalPoint(
        window: CGRect, navigation: CGRect, menu: CGRect, commands: [CGRect]
    ) -> CGPoint? {
        let frames = [window, navigation, menu] + commands
        guard !commands.isEmpty,
            frames.allSatisfy({ frame in
                !frame.isNull && !frame.isInfinite
                    && [frame.minX, frame.minY, frame.maxX, frame.maxY, frame.width, frame.height].allSatisfy(
                        \.isFinite)
                    && frame.size.width > 0 && frame.size.height > 0
            }), window.width > 2, window.height > 2, window.contains(navigation), window.intersects(menu)
        else { return nil }
        let top = max(window.minY, navigation.minY)
        let body = CGRect(x: window.minX, y: top, width: window.width, height: window.maxY - top)
        guard body.height > 2 else { return nil }
        let safeWindow = body.insetBy(dx: 1, dy: 1)
        let excluded = commands.reduce(menu.intersection(window)) { bounds, command in
            bounds.union(command.intersection(window))
        }
        let bounds = [
            (safeWindow.minX, safeWindow.minY, excluded.minX, safeWindow.maxY),
            (excluded.maxX, safeWindow.minY, safeWindow.maxX, safeWindow.maxY),
            (safeWindow.minX, safeWindow.minY, safeWindow.maxX, excluded.minY),
            (safeWindow.minX, excluded.maxY, safeWindow.maxX, safeWindow.maxY),
        ]
        let strips = bounds.compactMap { bounds -> CGRect? in
            let (left, top, right, bottom) = bounds
            let width = right - left, height = bottom - top
            guard width > 0, height > 0, (width * height).isFinite else { return nil }
            return CGRect(x: left, y: top, width: width, height: height)
        }
        let free = strips.max { left, right in
            left.width * left.height < right.width * right.height
        }
        guard let free else { return nil }
        let point = CGPoint(x: free.midX, y: free.midY)
        guard point.x.isFinite, point.y.isFinite, safeWindow.contains(point), !menu.contains(point),
            commands.allSatisfy({ !$0.contains(point) })
        else { return nil }
        return point
    }

    /// Chooses the item of the open menu and waits until the menu closes.
    func chooseShellMenuItem(_ item: XCUIElement, root: ShellRoot) {
        item.tap()
        XCTAssertTrue(
            item.waitForNonExistence(timeout: shellTimeout), "Choosing the item must close the menu on \(root).")
    }

    /// Waits until the property of the element (for example `label`, or `value` of a switch: "0" or "1") equals the
    /// text. The label of a control follows a state change after the tap that caused it, so a test reads it through
    /// this bounded wait.
    func waitForShell(_ element: XCUIElement, property: String, equals text: String) -> Bool {
        let predicate = NSPredicate(format: "%K == %@", property, text)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: shellTimeout) == .completed
    }

    /// Waits until the window of the app is wider than high (`landscape`) or higher than wide, so a test knows that a
    /// rotation took effect.
    func waitForShellWindow(in app: XCUIApplication, landscape: Bool) -> Bool {
        let window = app.windows.firstMatch
        let predicate = NSPredicate { _, _ in (window.frame.width > window.frame.height) == landscape }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        return XCTWaiter.wait(for: [expectation], timeout: shellTimeout) == .completed
    }

    /// Sets the Settings switch to the value ("0" or "1") and waits for the value. A centre tap on a `Form` `Toggle`
    /// can miss the switch, so the tap lands near the trailing edge.
    func setShellSwitch(_ toggle: XCUIElement, to value: String) {
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        XCTAssertTrue(
            waitForShell(toggle, property: "value", equals: value), "The switch must read \(value) after the tap.")
    }

    /// Dismisses the "Speed up your typing" card that the first keyboard of a new Simulator shows (button Continue).
    /// The wait is short, because the card shows once and a later keyboard has none.
    func dismissKeyboardTip(in app: XCUIApplication) {
        let next = app.buttons["Continue"]
        if next.waitForExistence(timeout: 2) {
            next.tap()
        }
    }

    /// Asserts native navigation order and selection. A sidebar runs top to bottom;
    /// phone and top tabs run left to right.
    func assertShellTabs(_ titles: [String], selected: ShellRoot, in app: XCUIApplication) {
        if UIDevice.current.userInterfaceIdiom == .pad {
            for root in ShellRoot.allCases {
                let control = shellTabButton(root, in: app)
                if !control.exists || !control.isHittable || shellTabOverlapsPaging(control, in: app) {
                    let sidebar = app.shellSidebarToggle()
                    XCTAssertTrue(
                        sidebar.waitForExistence(timeout: shellTimeout), "The native sidebar must be available.")
                    XCTAssertTrue(sidebar.isHittable)
                    sidebar.tap()
                    break
                }
            }
        }
        let first = shellTabButton(.overview, in: app)
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout), "Overview navigation must exist.")
        let vertical = first.elementType == .cell
        var previousEdge = -CGFloat.infinity
        for (root, title) in zip(ShellRoot.allCases, titles) {
            let button = shellTabButton(root, in: app)
            XCTAssertTrue(button.waitForExistence(timeout: shellTimeout), "Tab \(root) (\(title)) must exist.")
            XCTAssertEqual(button.label, title, "Tab \(root) must read \(title).")
            XCTAssertEqual(button.isSelected, root == selected, "Tab \(title) must have the expected selection.")
            let edge = vertical ? button.frame.minY : button.frame.minX
            XCTAssertGreaterThan(edge, previousEdge, "Tab \(title) must follow the earlier tab.")
            previousEdge = edge
        }
    }
}
