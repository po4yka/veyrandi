import ImageIO
import UIKit
import XCTest

enum ShellLaunch {
    static let english = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US_POSIX"]

    static let russian = ["-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]

    static let arabic = ["-AppleLanguages", "(ar)", "-AppleLocale", "ar_EG"]

    static let fullOverview = [
        "-native-test-overview-blocks",
        "cashFlow,week,topSpending,netWorth,liabilities,assets,goals,accounts,upcomingPayments,"
            + "categories,context,insights",
    ]

    static let largestText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    static let rightToLeftDoubleLength = [
        "-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES", "-NSDoubleLocalizedStrings", "YES",
    ]
}

@MainActor
extension XCTestCase {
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
        let method = app.buttons.matching(identifier: "native.entry.method").firstMatch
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
        let method = app.buttons.matching(identifier: "native.entry.method")
        let commands = cancel.allElementsBoundByIndex + method.allElementsBoundByIndex
        let observations = commands.map {
            "identifier: \($0.identifier); label: \($0.label); frame: \($0.frame); "
                + "enabled: \($0.isEnabled); hittable: \($0.isHittable)"
        }
        let window = app.windows.firstMatch.frame
        let geometry = XCTAttachment(
            string: "phase: \(phase); window: \(window); Cancel count: \(cancel.count); "
                + "Entry method count: \(method.count); raw Amount: \(String(describing: amount.value)); "
                + "navigation: \(app.navigationBars.allElementsBoundByIndex.map(\.frame)); "
                + "toolbars: \(app.toolbars.allElementsBoundByIndex.map(\.frame))\n"
                + observations.joined(separator: "\n") + "\n" + app.debugDescription)
        geometry.name = "Native Entry bar \(phase) AX"; geometry.lifetime = .keepAlways; add(geometry)
        let pixels = XCTAttachment(screenshot: app.screenshot())
        pixels.name = "Native Entry bar \(phase) pixels"; pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertEqual(cancel.count, 1, "Keep one native Cancel command.")
        XCTAssertEqual(method.count, 1, "Keep one native Entry method command.")
        if method.count == 1 { XCTAssertEqual(method.firstMatch.label, "Способ ввода") }
        if cancel.count == 1 { XCTAssertEqual(cancel.firstMatch.label, "Отменить") }
        for command in commands {
            XCTAssertTrue(command.isEnabled)
            XCTAssertTrue(command.isHittable)
            XCTAssertTrue(window.contains(command.frame))
            XCTAssertFalse(command.frame.isEmpty || command.frame.isNull || command.frame.isInfinite)
        }
    }

    func focusTextField(_ field: XCUIElement, in app: XCUIApplication) -> Bool {
        var focused = false
        for _ in 0..<3 {
            guard !focused else { break }
            field.tap()
            focused =
                pollUntil(timeout: 3) { (field.value(forKey: "hasKeyboardFocus") as? Bool) == true } == .completed
        }
        XCTAssertTrue(focused, "The tapped field must take keyboard focus: \(field.identifier).")
        return focused && waitForNativeKeyboard(in: app)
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
        let arabic = ["نظرة عامة", "المعاملات", "التخطيط", "الثروة", "التحليلات"]
        return [english[rawValue], russian[rawValue], arabic[rawValue]]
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
func waitForPreparedFileScope(in app: XCUIApplication) -> Bool {
    waitForFileStep("native.data.backup.scope", in: app)
}

@MainActor
func waitForFileStep(_ identifier: String, in app: XCUIApplication) -> Bool {
    app.shellElement(identifier).waitForExistence(timeout: shellTimeout * 4)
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

    var recordRows: XCUIElementQuery {
        buttons.matching(NSPredicate(format: "identifier MATCHES %@", #"native\.transaction\.[0-9A-Fa-f-]{36}"#))
    }

    var toolbarOverflow: XCUIElement {
        navigationBars.buttons.matching(NSPredicate(format: "identifier ENDSWITH %@", "OverflowBarButtonItem"))
            .firstMatch
    }

    func openEntryMethods() {
        let methods = buttons["native.entry.method"]
        guard methods.waitForExistence(timeout: 3) else { return }
        methods.tap()
        _ = buttons["native.entry.manual"].waitForExistence(timeout: shellTimeout)
    }

    func shellText(_ identifier: String) -> XCUIElement {
        staticTexts.matching(identifier: identifier).firstMatch
    }

    func visibleNavigationBarBottom() -> CGFloat? {
        let bars = navigationBars.allElementsBoundByIndex
        guard !bars.isEmpty else { return windows.firstMatch.frame.minY }
        return bars.filter(\.isHittable).map(\.frame.maxY).max()
    }

    func drag(in area: CGRect, by distance: CGFloat) {
        let start = windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: area.midX, dy: area.midY - distance / 2))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)))
    }

    func belowSheetTitle(_ frame: CGRect) -> CGRect {
        let title = shellElement("native.sheet.title")
        guard !frame.isNull, title.exists, title.frame.maxY > frame.minY else { return frame }
        let covered = min(frame.height, title.frame.maxY - frame.minY)
        return frame.divided(atDistance: covered, from: .minYEdge).remainder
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

    var shellSidebarCells: XCUIElementQuery {
        cells.matching(NSPredicate(format: "identifier BEGINSWITH %@", "shell.tab."))
    }

    var showsShellSidebar: Bool { shellSidebarCells.allElementsBoundByIndex.contains(where: \.isHittable) }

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

    func waitForFirstScreen(of app: XCUIApplication) {
        let result = pollUntil {
            guard let screen = try? app.snapshot().allDescendants,
                !screen.contains(where: { $0.identifier == "shell.loading" })
            else { return false }
            let avatars = screen.filter { $0.identifier == "shell.toolbar.avatar" }
            let shell = avatars.isEmpty ? screen.filter { $0.identifier.hasPrefix("shell.tab.") } : avatars
            let controls = shell.isEmpty ? screen.filter { $0.elementType == .button } : shell
            return controls.contains { !$0.frame.isEmpty }
        }
        if result != .completed { print("VEYRANDI_FIRST_SCREEN no layout after \(Int(shellTimeout)) s") }
    }

    func launchShell(_ arguments: [String]) -> XCUIApplication {
        continueAfterFailure = false
        ShellMenuControls.origin = nil
        ShellLazyRows.lastAbove = [:]
        let bundleIdentifier = "dev.po4yka.veyrandi"
        let app = XCUIApplication(bundleIdentifier: bundleIdentifier)
        let shown: [String] = ["-dev.po4yka.veyrandi.privacy.amountsHidden", "NO"]
        let shared: [String] = arguments.contains("-native-test-store") ? [] : shown
        let motion = arguments.contains("-native-test-motion") ? [] : ["-native-test-no-animation"]
        app.launchArguments = arguments + motion + shared
        app.launch()
        addTeardownBlock { app.terminate() }
        waitForFullScreenWindow(of: app)
        waitForFirstScreen(of: app)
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

    func restartShell(_ app: XCUIApplication, _ arguments: [String]? = nil) {
        app.terminate()
        if let arguments { app.launchArguments = arguments }
        app.launch()
        waitForFirstScreen(of: app)
    }

    func launchSetUpShell(_ arguments: [String]) async -> XCUIApplication {
        let app = launchShell(arguments + ["-native-test-store", UUID().uuidString])
        guard await chooseSetupCurrency("EUR", in: app) else { return app }
        nameSetupAccount("Shell fixture account", in: app)
        guard await typeSetupOpening("0", in: app) else { return app }

        let ready = await waitForNativeSetupAction("native.setup.save", in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready, "The native first-account save must be ready above the keyboard.")
        app.buttons["native.setup.save"].tap()
        finishSetup(in: app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        return app
    }

    func revealNativeOverview(
        _ element: XCUIElement, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line
    ) {
        let scroll = app.scrollViews["native.accounts"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: shellTimeout), file: file, line: line)
        var positions: [String] = []
        let window = app.windows.firstMatch
        let viewport = scroll.frame.intersection(window.frame.insetBy(dx: 0, dy: 100))
        let bounds = window.frame
        var previous: Data?
        var towardTop = false
        for attempt in 0..<32 {
            let target = (try? element.snapshot())?.frame
            let hittable = target.map { !$0.isEmpty && viewport.contains($0) && element.isHittable } ?? false
            positions.append(
                "attempt: \(attempt); viewport: \(viewport); target: \(target ?? .null); hittable: \(hittable)")
            if hittable { return }
            guard !viewport.isNull, !viewport.isEmpty else { break }
            let distance: CGFloat
            let moveUp: Bool
            if let target, !target.isEmpty, target.minY < viewport.maxY {
                guard target.height <= viewport.height else { break }
                let above = max(0, viewport.minY - target.minY)
                let below = max(0, target.maxY - viewport.maxY)
                guard above > 0 || below > 0 else { break }
                moveUp = below > 0
                distance = min(viewport.height * 0.35, max(44, (moveUp ? below : above) + 4))
            } else {
                let screen = window.screenshot().pngRepresentation
                if screen == previous {
                    if towardTop { break }
                    towardTop = true
                }
                previous = screen
                moveUp = !towardTop
                distance = viewport.height * 0.65
            }
            let fast = distance > viewport.height * 0.35
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let dragX = min(viewport.minX + 8, viewport.midX) - bounds.minX
            let startY = (fast ? viewport.maxY - 8 : viewport.midY) - bounds.minY
            let start = origin.withOffset(CGVector(dx: dragX, dy: startY))
            let end = origin.withOffset(CGVector(dx: dragX, dy: startY + (moveUp ? -distance : distance)))
            start.press(
                forDuration: fast ? 0.05 : 0.1, thenDragTo: end, withVelocity: fast ? .fast : .slow,
                thenHoldForDuration: 0.1)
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
        _ = pollUntil {
            let tab = app.shellRootControl(root)
            return tab.exists && (!app.tabBars.firstMatch.exists || !tab.frame.isEmpty)
        }
        return app.shellRootControl(root)
    }

    func shellContextItem(_ root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        app.shellElement(root.contextIdentifier)
    }

    func selectShellRoot(_ root: ShellRoot, in app: XCUIApplication) {
        var tab = shellTabButton(root, in: app)
        if app.showsShellSidebar {
            tab = revealShellSidebarCell(root, in: app)
        } else if !tab.exists || !tab.isHittable || shellTabOverlapsPaging(tab, in: app) {
            let sidebar = app.shellSidebarToggle()
            if sidebar.exists && sidebar.isHittable {
                sidebar.tap()
                tab = shellTabButton(root, in: app)
                if app.showsShellSidebar { tab = revealShellSidebarCell(root, in: app) }
            }
        }
        XCTAssertTrue(tab.waitForExistence(timeout: shellTimeout), "The tab of \(root) must exist.")
        if app.tabBars.firstMatch.exists {
            XCTAssertEqual(
                pollUntil { !tab.frame.isEmpty && tab.isHittable }, .completed,
                "The tab of \(root) must have a place on the screen before the tap. Frame: \(tab.frame).")
        }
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
        if identifier == "shell.toolbar.add" { app.openEntryMethods() }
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

    func waitForShell(_ element: XCUIElement, property: String, equals text: String) -> Bool {
        let predicate = NSPredicate(format: "%K == %@", property, text)
        return pollUntil { predicate.evaluate(with: element) } == .completed
    }

    func waitForShellWindow(in app: XCUIApplication, landscape: Bool) -> Bool {
        let window = app.windows.firstMatch
        guard pollUntil(holding: 3, { (window.frame.width > window.frame.height) == landscape }) == .completed
        else { return false }
        return waitForSettled([window, app.navigationBars.firstMatch])
    }

    func setShellSwitch(_ toggle: XCUIElement, to value: String) {
        XCTAssertTrue(waitForSettled([toggle]), "The Settings row must stop moving before its switch is read.")
        let row = toggle.frame
        let switches = XCUIApplication().switches.allElementsBoundByIndex
        let control = switches.first { $0.identifier.isEmpty && $0.frame.width < row.width && row.contains($0.frame) }
        guard let control else {
            let candidates = switches.map { "'\($0.identifier)' \($0.frame)" }.joined(separator: "; ")
            XCTFail("The Settings row must own one switch control: row \(row); candidate switches: \(candidates)")
            return
        }
        XCTAssertTrue(waitForSettled([control]), "The switch must stop moving before the tap.")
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
    func revealSetup(_ element: XCUIElement, in app: XCUIApplication) {
        guard app.scrollViews["native.setup.page"].exists, element.waitForExistence(timeout: shellTimeout) else {
            return
        }
        let window = app.windows.firstMatch
        for _ in 0..<12 {
            let keyboard = app.keyboards.firstMatch
            let bottom = keyboard.exists ? min(keyboard.frame.minY, window.frame.maxY) : window.frame.maxY
            let bar = app.shellElement("native.setup.progress").frame.maxY
            if element.isHittable, element.frame.maxY <= bottom, element.frame.midY > bar {
                let settled = SettledFrame()
                _ = pollUntil { settled.repeats(element.frame) }
                return
            }
            let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.4))
            let isBelow = element.frame.midY > window.frame.midY * 0.6
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: isBelow ? -160 : 160)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
    }

    func passSetupColor(in app: XCUIApplication) async -> Bool {
        let currency = app.shellElement("native.setup.currency")
        let color = app.buttons["native.setup.color.slate"]
        _ = pollUntil { currency.exists || color.exists }
        if color.exists {
            revealSetup(app.buttons["native.setup.continue"], in: app)
            let ready = await waitForNativeSetupAction("native.setup.continue", in: app)
            XCTAssertTrue(ready, "The first page needs no answer.")
            guard ready else { return false }
            app.buttons["native.setup.continue"].tap()
        }
        XCTAssertTrue(currency.waitForExistence(timeout: shellTimeout))
        return currency.exists
    }

    func chooseSetupCurrency(_ code: String, in app: XCUIApplication) async -> Bool {
        guard await passSetupColor(in: app) else { return false }
        let currency = app.buttons[code].firstMatch
        guard await prepareNativeSetupControl(currency, before: "native.setup.continue", in: app) else { return false }
        currency.tap()
        revealSetup(app.buttons["native.setup.continue"], in: app)
        let nextReady = await waitForNativeSetupAction("native.setup.continue", in: app)
        XCTAssertTrue(nextReady)
        guard nextReady else { return false }
        app.buttons["native.setup.continue"].tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        return account.exists
    }

    func waitForSetupPage(in app: XCUIApplication) {
        let title = app.shellElement("native.setup.title")
        var last: Data?
        _ = pollUntil(holding: 3) {
            guard title.exists, title.isHittable else { return true }
            let image = title.screenshot().pngRepresentation
            defer { last = image }
            return last == image
        }
    }

    func nameSetupAccount(_ name: String, in app: XCUIApplication) {
        let field = app.textFields["native.setup.account"]
        revealSetup(field, in: app)
        XCTAssertTrue(typeInSetup(name, into: field, in: app))
    }

    func typeInSetup(_ text: String, into field: XCUIElement, in app: XCUIApplication) -> Bool {
        guard focusTextField(field, in: app) else { return false }
        field.typeText(text)
        return waitForValue(text, of: field) && waitForNativeKeyboard(in: app)
    }

    func openSetupBalance(in app: XCUIApplication) async -> Bool {
        let opening = app.textFields["native.setup.opening"]
        guard app.scrollViews["native.setup.page"].exists, !opening.exists else { return true }
        let chosen = NSPredicate(format: "identifier BEGINSWITH %@ AND selected == YES", "native.setup.type.")
        if !app.buttons.matching(chosen).firstMatch.exists {
            let bank = app.buttons["native.setup.type.bank"]
            revealSetup(bank, in: app)
            bank.tap()
        }
        revealSetup(app.buttons["native.setup.continue"], in: app)
        let ready = await waitForNativeSetupAction("native.setup.continue", in: app)
        XCTAssertTrue(ready, "A type and a name must enable Continue.")
        guard ready else { return false }
        app.buttons["native.setup.continue"].tap()
        let opens = opening.waitForExistence(timeout: shellTimeout)
        waitForSetupPage(in: app)
        return opens
    }

    func finishSetup(in app: XCUIApplication) {
        let next = app.buttons["native.setup.continue"]
        let skip = app.buttons["native.setup.skip"]
        let title = app.shellElement("native.setup.title")
        let overview = app.shellElement("shell.toolbar.avatar")
        XCTAssertEqual(pollUntil { overview.exists || next.exists }, .completed, "The account must be saved.")
        for _ in 0..<6 {
            guard next.exists else { break }
            let page = title.label
            if !skip.exists { revealSetup(next, in: app) }
            (skip.exists ? skip : next).tap()
            _ = pollUntil { !title.exists || title.label != page }
            waitForSetupPage(in: app)
        }
        XCTAssertTrue(overview.waitForExistence(timeout: shellTimeout), "The setup must end on Overview.")
    }

    func typeSetupOpening(_ text: String, in app: XCUIApplication) async -> Bool {
        guard await openSetupBalance(in: app) else { return false }
        let opening = app.textFields["native.setup.opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: shellTimeout))
        guard await prepareNativeSetupControl(opening, before: "native.setup.save", in: app) else { return false }
        let typed = typeInSetup(text, into: opening, in: app)
        XCTAssertTrue(typed)
        return typed
    }
}
