import ImageIO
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
    /// The native Label combines its leading keyboard image with the complete title in one AX crop.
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

    /// Keyboard reflow must update the native action's activation frame before the one standard tap.
    func waitForNativeAction(_ action: XCUIElement, in app: XCUIApplication) async -> Bool {
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                guard action.exists, action.isEnabled, action.isHittable else { return false }
                let frame = action.frame
                guard !frame.isNull, !frame.isEmpty, frame.minX >= 0, frame.minY >= 0 else { return false }
                let keyboard = app.keyboards.firstMatch
                return !keyboard.exists || action.frame.maxY <= keyboard.frame.minY
            }
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        let keyboard = app.keyboards.firstMatch
        let keyboardFrame = keyboard.exists ? String(describing: keyboard.frame) : "absent"
        let geometry = XCTAttachment(
            string: action.exists
                ? "action: \(action.frame); keyboard: \(keyboardFrame); "
                    + "enabled: \(action.isEnabled); hittable: \(action.isHittable)"
                : "action absent; keyboard: \(keyboardFrame)\n" + app.debugDescription)
        geometry.name = "Native action keyboard readiness"
        geometry.lifetime = .keepAlways
        add(geometry)
        return result == .completed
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
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        addTeardownBlock { app.terminate() }
        return app
    }

    /// Establishes the accepted shell through native setup in a fresh store retained by this app's launch arguments.
    func launchAcceptedShell(_ arguments: [String]) async -> XCUIApplication {
        let app = launchShell(arguments + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()

        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        account.typeText("Shell fixture account")
        let opening = app.textFields["native.setup.opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: shellTimeout))
        opening.tap()
        opening.typeText("0")

        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app)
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
        if !tab.isHittable || shellTabOverlapsPaging(tab, in: app) {
            let sidebar = app.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "ToggleSidebar")).firstMatch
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
        XCTAssertTrue(
            selectedControl.waitForExistence(timeout: shellTimeout),
            "The tab of \(root) must be selected after the tap.")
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
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.7)).tap()
        XCTAssertTrue(item.waitForNonExistence(timeout: shellTimeout), "The menu must close on \(root).")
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
                    let sidebar = app.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "ToggleSidebar"))
                        .firstMatch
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
