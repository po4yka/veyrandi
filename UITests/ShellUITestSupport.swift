import ImageIO
import UIKit
import XCTest

enum ShellLaunch {
    static let english = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US_POSIX"]

    static let russian = ["-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]

    static let largestText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
}

@MainActor
extension XCTestCase {
    func manualTitleViewport(_ title: XCUIElement, in app: XCUIApplication) throws -> CGRect {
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

    func recognitionOrientation(_ orientation: UIImage.Orientation) throws -> CGImagePropertyOrientation {
        switch orientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default:
            return try XCTUnwrap(
                nil as CGImagePropertyOrientation?,
                "The actual screenshot orientation must have an explicit recognition mapping.")
        }
    }

    func dismissOverviewSidebar(in app: XCUIApplication) {
        let root = shellTabButton(.overview, in: app)
        guard root.exists, root.elementType == .cell else { return }
        let toggle = app.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "ToggleSidebar")).firstMatch
        XCTAssertTrue(toggle.exists && toggle.isHittable)
        guard toggle.exists && toggle.isHittable else { return }
        toggle.tap()
        XCTAssertTrue(
            root.waitForNonExistence(timeout: shellTimeout),
            "The native sidebar must close before the single Overview content action.")
    }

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

    func waitForNativeKeyboard(in app: XCUIApplication) -> Bool {
        let keyboard = app.keyboards.firstMatch
        let window = app.windows.firstMatch
        let ready =
            pollUntil(holding: 3) {
                keyboard.exists && ShellFrameContainment.contains(keyboard.frame, in: window.frame)
            } == .completed
        XCTAssertTrue(
            ready,
            "The visible native keyboard must fit inside the application window before financial input; "
                + "keyboard: \(keyboard.exists ? String(describing: keyboard.frame) : "absent"); "
                + "window: \(window.frame)"
        )
        return ready
    }

    func waitForNativeAction(
        _ action: XCUIElement, in app: XCUIApplication, requiresVisibleKeyboard: Bool = false
    ) async -> Bool {
        let observation = NativeActionReadinessObservation()
        let result = pollUntil(holding: 3) {
            observation.evaluate(action, in: app, requiresVisibleKeyboard: requiresVisibleKeyboard)
        }
        let returned = observation.elapsed
        let geometry = XCTAttachment(
            string:
                "requires visible keyboard: \(requiresVisibleKeyboard); "
                + "waiter: \(result) (rawValue: \(result.rawValue)); returned: \(returned); "
                + "evaluations: \(observation.sampleCount); retained last: \(observation.samples.count)\n"
                + observation.samples.map(\.description).joined(separator: "\n"))
        geometry.name = "Native action keyboard readiness"
        geometry.lifetime = .keepAlways
        add(geometry)
        return result == .completed
    }
}

enum ShellRoot: Int, CaseIterable {
    case overview
    case transactions
    case planning
    case capital
    case analytics

    var titles: [String] {
        let english = ["Overview", "Transactions", "Planning", "Capital", "Analytics"]
        let russian = ["Обзор", "Операции", "Планирование", "Капитал", "Аналитика"]
        return [english[rawValue], russian[rawValue]]
    }

    var contextIdentifier: String {
        switch self {
        case .transactions: "shell.toolbar.search"
        case .analytics: "shell.toolbar.askAI"
        case .overview, .planning, .capital: "shell.toolbar.amounts"
        }
    }

    var acceptedContentIdentifier: String {
        switch self {
        case .overview, .capital: "native.accounts"
        case .transactions: "native.transactions.results"
        case .planning: "shell.root.planning"
        case .analytics: "native.analytics.range"
        }
    }

    var containerIdentifier: String {
        self == .analytics ? "native.analytics.results" : acceptedContentIdentifier
    }

    var emptyIdentifier: String { "shell.empty.\(self)" }
}

let shellTimeout: TimeInterval = 10

@MainActor
enum ShellMenuControls {
    static var beforeMenu: [CGRect] = []
}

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
    func shellElement(_ identifier: String) -> XCUIElement {
        descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    func shellText(_ identifier: String) -> XCUIElement {
        staticTexts.matching(identifier: identifier).firstMatch
    }

    func visibleNavigationBarBottom() -> CGFloat? {
        let bars = navigationBars.allElementsBoundByIndex
        guard !bars.isEmpty else { return windows.firstMatch.frame.minY }
        return bars.filter(\.isHittable).map(\.frame.maxY).max()
    }

    var navigationBarFacts: String {
        navigationBars.allElementsBoundByIndex
            .map { "'\($0.identifier)' \($0.frame) hittable: \($0.isHittable)" }.joined(separator: "; ")
    }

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
        if let control = identified.first(where: \.exists) { return control }
        return buttons.matching(title).firstMatch
    }

    func shellSidebarToggle() -> XCUIElement {
        buttons.matching(
            NSPredicate(
                format: "identifier ==[c] %@ OR label ==[c] %@ OR label ==[c] %@",
                "ToggleSidebar", "Toggle sidebar", "Включить или выключить боковое меню")
        ).firstMatch
    }
}

extension XCUIElementSnapshot {
    var allDescendants: [any XCUIElementSnapshot] {
        children.flatMap { [$0] + $0.allDescendants }
    }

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
    func waitForShellScreenOrientation(_ orientation: UIImage.Orientation) async -> Bool {
        let predicate = NSPredicate { _, _ in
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

    func waitForFullScreenWindow(of app: XCUIApplication) {
        let screen = XCUIApplication(bundleIdentifier: "com.apple.springboard").windows.firstMatch
        let window = app.windows.firstMatch
        let result = pollUntil(timeout: 60) {
            window.exists && screen.exists && !window.frame.isEmpty && window.frame == screen.frame
        }
        XCTAssertEqual(
            result, .completed,
            "The launch animation must end before geometry checks; window: "
                + "\(window.exists ? String(describing: window.frame) : "absent"); "
                + "screen: \(screen.exists ? String(describing: screen.frame) : "absent")")
    }

    func launchShell(_ arguments: [String]) -> XCUIApplication {
        continueAfterFailure = false
        ShellMenuControls.beforeMenu = []
        let bundleIdentifier = "dev.po4yka.veyrandi"
        let app = XCUIApplication(bundleIdentifier: bundleIdentifier)
        app.launchArguments = arguments + ["-native-test-no-animation"]
        app.launch()
        addTeardownBlock { app.terminate() }
        waitForFullScreenWindow(of: app)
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

    func launchSetUpShell(_ arguments: [String]) async -> XCUIApplication {
        let app = launchShell(arguments + ["-native-test-store", UUID().uuidString])
        guard await chooseSetupCurrency("EUR", in: app) else { return app }
        let account = app.textFields["native.setup.account"]
        account.tap()
        guard waitForNativeKeyboard(in: app) else { return app }
        account.typeText("Shell fixture account")
        XCTAssertTrue(waitForValue("Shell fixture account", of: account))
        guard await typeSetupOpening("0", in: app) else { return app }

        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeSetupAction("native.setup.save", in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready, "The native first-account save must be ready above the keyboard.")
        save.tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        return app
    }

    func revealNativeOverview(
        _ element: XCUIElement, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line
    ) {
        let scroll = app.scrollViews["native.accounts"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: shellTimeout), file: file, line: line)
        var positions: [String] = []
        for attempt in 0..<32 {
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
            let distance = min(viewport.height * 0.35, max(44, (moveUp ? below : above) + 4))
            let window = app.windows.firstMatch
            let origin = window.coordinate(withNormalizedOffset: .zero)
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

    func shellTabButton(_ root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        _ = pollUntil { app.shellRootControl(root).exists }
        return app.shellRootControl(root)
    }

    func shellContextItem(_ root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        app.shellElement(root.contextIdentifier)
    }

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
        revealShellSidebarCell(tab, in: app).tap()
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

    func openShellSheet(from identifier: String, in app: XCUIApplication) {
        let control = identifier == "shell.toolbar.avatar" ? revealRootTop(in: app) : app.shellElement(identifier)
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout), "\(identifier) must exist.")
        control.tap()
        let close = app.shellElement("shell.sheet.close")
        let command = app.buttons["shell.space.settings"]
        if identifier == "shell.toolbar.avatar", !close.waitForExistence(timeout: 2), command.exists {
            command.tap()
        }
        let appeared = close.waitForExistence(timeout: shellTimeout)
        if !appeared {
            let facts = XCTAttachment(string: app.debugDescription)
            facts.name = "Actual state after original sheet-opening timeout"
            facts.lifetime = .keepAlways; add(facts)
            let screen = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screen.name = "Actual screen after original sheet-opening timeout"
            screen.lifetime = .keepAlways; add(screen)
        }
        XCTAssertTrue(appeared, "\(identifier) must open a sheet.")
    }

    func closeShellSheet(in app: XCUIApplication) {
        let close = app.shellElement("shell.sheet.close")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: shellTimeout), "The sheet must close.")
    }

    func openShellMoreMenu(root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        let more = app.shellElement("shell.toolbar.more")
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout), "More must exist on \(root).")
        ShellMenuControls.beforeMenu = tappableFrames(outside: .null, in: app)
        more.tap()
        let item = app.shellElement("shell.more.amounts")
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout), "The More menu must open on \(root).")
        return item
    }

    func dismissShellMenu(_ item: XCUIElement, root: ShellRoot, in app: XCUIApplication) {
        guard let popup = nativeMenuPopup(containing: item, root: root, in: app) else { return }
        let window = app.windows.firstMatch
        let bars = window.navigationBars.matching(NSPredicate(format: "identifier IN %@", root.titles))
        let controls = (tappableFrames(outside: popup.viewport, in: app) + ShellMenuControls.beforeMenu)
            .filter { !popup.viewport.contains($0) }
        ShellMenuControls.beforeMenu = []
        let bar = bars.firstMatch.frame
        guard bars.count == 1,
            let target = ShellMenuGeometry.outsideTarget(
                window: bar, navigation: bar, popup: popup.viewport, avoiding: controls)
                ?? ShellMenuGeometry.outsideTarget(
                    window: window.frame, navigation: bar, popup: popup.viewport, avoiding: controls)
        else {
            XCTFail(
                "One native root bar in the window and an outside dismissal region without a control below its top "
                    + "must exist. window: \(window.frame); viewport: \(popup.viewport); "
                    + "bars: \(app.navigationBarFacts); controls: \(controls)")
            return
        }
        let sheetIDs = ["shell.sheet.close", "native.settings.form"]
        let before = sheetIDs.map { app.descendants(matching: .any).matching(identifier: $0).count }
        let geometry = XCTAttachment(
            string:
                "root: \(root); window: \(window.frame); root bar: \(bars.firstMatch.frame); "
                + "popup content: \(popup.element.frame); "
                + "viewport: \(popup.viewport); item: \(item.frame); "
                + "outside target: \(target); avoided controls: \(controls); "
                + "sheet IDs: \(sheetIDs); original counts: \(before)\n"
                + popup.element.debugDescription)
        geometry.name = "Measured native menu outside dismissal geometry"
        geometry.lifetime = .keepAlways; add(geometry)
        let original = XCTAttachment(screenshot: app.screenshot())
        original.name = "Native popup before one measured outside dismissal"
        original.lifetime = .keepAlways; add(original)
        window.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: target.midX - window.frame.minX, dy: target.midY - window.frame.minY)
        ).tap()
        let observation = ShellMenuClosureObservation()
        let closed = observation.waitForClosure(item: item, popup: popup.element, timeout: shellTimeout)
        let trace = XCTAttachment(string: "closed: \(closed)\n" + observation.report)
        trace.name = "Original native menu closure observations"
        trace.lifetime = .keepAlways; add(trace)
        if !closed {
            let hierarchy = XCTAttachment(string: "Post-wait diagnostic only\n" + app.debugDescription)
            hierarchy.name = "Native menu state after original closure timeout"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            pixels.name = "Native menu screen after original closure timeout"
            pixels.lifetime = .keepAlways; add(pixels)
        }
        XCTAssertTrue(closed, "The original popup and item must close on \(root).")
        let after = sheetIDs.map { app.descendants(matching: .any).matching(identifier: $0).count }
        let outcome = XCTAttachment(
            string: "sheet IDs: \(sheetIDs); before: \(before); after: \(after)\n" + app.debugDescription)
        outcome.name = "Native menu dismissal preserves the original sheet state"
        outcome.lifetime = .keepAlways; add(outcome)
        XCTAssertEqual(after, before, "Outside dismissal must not choose Settings or open another sheet.")
        XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Dismissal must keep the selected root.")
        XCTAssertTrue(app.shellElement(root.containerIdentifier).exists)
    }

    func tappableFrames(outside popup: CGRect, in app: XCUIApplication) -> [CGRect] {
        let types: Set<XCUIElement.ElementType> = [
            .button, .cell, .link, .textField, .secureTextField, .searchField, .textView, .switch, .toggle, .slider,
            .stepper, .segmentedControl, .picker, .menuItem, .tab,
        ]
        guard let tree = try? app.snapshot() else { return [] }
        return tree.allDescendants.filter { types.contains($0.elementType) }.map(\.frame)
            .filter { !$0.isEmpty && (popup.isNull || !popup.contains($0)) }
    }

    private func nativeMenuPopup(
        containing item: XCUIElement, root: ShellRoot, in app: XCUIApplication
    ) -> (element: XCUIElement, viewport: CGRect)? {
        guard let actual = try? item.snapshot(), let tree = try? app.snapshot(), !actual.identifier.isEmpty else {
            XCTFail("The original menu item needs an actual identified native snapshot.")
            return nil
        }
        let matches: (any XCUIElementSnapshot) -> Bool = {
            $0.identifier == actual.identifier && $0.elementType == actual.elementType && $0.frame == actual.frame
        }
        let chain = tree.chain(toFirst: matches)
        guard tree.allDescendants.filter(matches).count == 1,
            let ownerIndex = chain.lastIndex(where: { $0.elementType == .collectionView })
        else {
            XCTFail("The original item needs one unambiguous native popup collection.")
            return nil
        }
        let owner = chain[ownerIndex]
        guard owner.identifier != root.containerIdentifier,
            let viewport = chain[..<ownerIndex].last(where: { $0.elementType == .other })?.frame,
            !viewport.isNull, !viewport.isInfinite, !viewport.isEmpty,
            owner.frame.contains(viewport), viewport.contains(actual.frame)
        else {
            XCTFail("The original item needs one unambiguous native popup owner distinct from the root List.")
            return nil
        }
        var evaluated: [(identifier: String, frame: CGRect?, matched: Bool)] = []
        let candidates = app.collectionViews.containing(.any, identifier: actual.identifier)
            .allElementsBoundByAccessibilityElement
            .filter { candidate in
                let identifier = candidate.identifier
                guard identifier == owner.identifier else {
                    evaluated.append((identifier, nil, false))
                    return false
                }
                let frame = candidate.frame
                let matched = ShellFrameContainment.equivalentFrame(frame, owner.frame)
                evaluated.append((identifier, frame, matched))
                return matched
            }
        guard candidates.count == 1 else {
            let originalChain = chain.enumerated().map { index, snapshot in
                "\(index): type=\(snapshot.elementType.rawValue); identifier=\(snapshot.identifier); "
                    + "frame=\(snapshot.frame)"
            }.joined(separator: "\n")
            let liveValues = evaluated.enumerated().map { index, value in
                let frame = value.frame.map(String.init(describing:)) ?? "not read: identifier mismatch"
                return "\(index): identifier=\(value.identifier); frame=\(frame); matched=\(value.matched)"
            }.joined(separator: "\n")
            let facts = XCTAttachment(
                string:
                    "Original item snapshot: type=\(actual.elementType.rawValue); identifier=\(actual.identifier); "
                    + "frame=\(actual.frame)\n"
                    + "Original app-snapshot owner index: \(ownerIndex); closest Other viewport: \(viewport)\n"
                    + "Original app-snapshot chain:\n\(originalChain)\n"
                    + "Original live filter: evaluated=\(evaluated.count); matched=\(candidates.count)\n\(liveValues)")
            facts.name = "Original native menu owner binding scalar observations"
            facts.lifetime = .keepAlways; add(facts)
            let hierarchy = XCTAttachment(
                string: "After original owner-binding failure decision only\n" + app.debugDescription)
            hierarchy.name = "Native menu AX after original owner-binding failure"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            pixels.name = "Native menu screen after original owner-binding failure"
            pixels.lifetime = .keepAlways; add(pixels)
            XCTFail("The observed closest popup owner must resolve to one actual native collection.")
            return nil
        }
        return (candidates[0], viewport)
    }

    func chooseShellMenuItem(_ item: XCUIElement, root: ShellRoot) {
        item.tap()
        XCTAssertTrue(
            item.waitForNonExistence(timeout: shellTimeout), "Choosing the item must close the menu on \(root).")
    }

    func waitForShell(_ element: XCUIElement, property: String, equals text: String) -> Bool {
        let predicate = NSPredicate(format: "%K == %@", property, text)
        return pollUntil { predicate.evaluate(with: element) } == .completed
    }

    func waitForShellWindow(in app: XCUIApplication, landscape: Bool) -> Bool {
        let window = app.windows.firstMatch
        return pollUntil { (window.frame.width > window.frame.height) == landscape } == .completed
    }

    func setShellSwitch(_ toggle: XCUIElement, to value: String) {
        let row = toggle.frame
        let switches = XCUIApplication().switches.allElementsBoundByIndex
        let control = switches.first { $0.identifier.isEmpty && $0.frame.width < row.width && row.contains($0.frame) }
        guard let control else {
            let candidates = switches.map { "'\($0.identifier)' \($0.frame)" }.joined(separator: "; ")
            XCTFail("The Settings row must own one switch control: row \(row); candidate switches: \(candidates)")
            return
        }
        control.tap()
        XCTAssertTrue(
            waitForShell(toggle, property: "value", equals: value),
            "The switch must read \(value) after the tap: control \(control.frame), row \(row).")
    }

    func dismissKeyboardTip(in app: XCUIApplication) {
        let next = app.buttons["Continue"]
        if next.waitForExistence(timeout: 2) {
            next.tap()
        }
    }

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

@MainActor
extension XCTestCase {
    func chooseSetupCurrency(_ code: String, in app: XCUIApplication) async -> Bool {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        let currency = app.buttons[code].firstMatch
        guard await prepareNativeSetupControl(currency, before: "native.setup.continue", in: app) else { return false }
        currency.tap()
        let nextReady = await waitForNativeSetupAction("native.setup.continue", in: app)
        XCTAssertTrue(nextReady)
        guard nextReady else { return false }
        app.buttons["native.setup.continue"].tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        return account.exists
    }

    func typeSetupOpening(_ text: String, in app: XCUIApplication) async -> Bool {
        let opening = app.textFields["native.setup.opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: shellTimeout))
        guard await prepareNativeSetupControl(opening, before: "native.setup.save", in: app) else { return false }
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return false }
        opening.typeText(text)
        let typed = waitForValue(text, of: opening)
        XCTAssertTrue(typed)
        return typed
    }
}
