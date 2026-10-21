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
        let observation = NativeActionReadinessObservation()
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated { observation.evaluate(action, in: app) }
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        let returned = observation.elapsed
        let geometry = XCTAttachment(
            string: "waiter: \(result) (rawValue: \(result.rawValue)); returned: \(returned); "
                + "evaluations: \(observation.sampleCount); retained last: \(observation.samples.count)\n"
                + observation.samples.map(\.description).joined(separator: "\n"))
        geometry.name = "Native action keyboard readiness"
        geometry.lifetime = .keepAlways
        add(geometry)
        return result == .completed
    }
}

private struct NativeActionReadinessSample {
    let ordinal: Int
    let started: Double
    var snapshotCompleted: Double?
    var hittableCompleted: Double?
    var keyboardExistenceCompleted: Double?
    var keyboardFrameCompleted: Double?
    var completed = 0.0
    var exists = false
    var snapshotFailed = false
    var enabled: Bool?
    var hittable: Bool?
    var frame: CGRect?
    var keyboardExists: Bool?
    var keyboardFrame: CGRect?
    var ready = false

    var description: String {
        "sample: \(ordinal); started: \(started); completed: \(completed); ready: \(ready); "
            + "exists: \(exists); snapshotFailed: \(snapshotFailed); enabled: \(String(describing: enabled)); "
            + "hittable: \(String(describing: hittable)); action: \(String(describing: frame)); "
            + "keyboardExists: \(String(describing: keyboardExists)); keyboard: \(String(describing: keyboardFrame)); "
            + "query completions: snapshot=\(String(describing: snapshotCompleted)), "
            + "hittable=\(String(describing: hittableCompleted)), "
            + "keyboardExists=\(String(describing: keyboardExistenceCompleted)), "
            + "keyboardFrame=\(String(describing: keyboardFrameCompleted))"
    }
}

@MainActor
private final class NativeActionReadinessObservation {
    private let started = ContinuousClock.now
    private(set) var sampleCount = 0
    private(set) var samples: [NativeActionReadinessSample] = []

    var elapsed: Double {
        let parts = started.duration(to: .now).components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }

    func evaluate(_ action: XCUIElement, in app: XCUIApplication) -> Bool {
        sampleCount += 1
        var sample = NativeActionReadinessSample(ordinal: sampleCount, started: elapsed)
        defer {
            sample.completed = elapsed
            if samples.count == 16 { samples.removeFirst() }
            samples.append(sample)
        }
        do {
            let snapshot = try action.snapshot()
            sample.snapshotCompleted = elapsed
            sample.exists = true
            sample.enabled = snapshot.isEnabled
            let frame = snapshot.frame
            sample.frame = frame
            guard sample.enabled == true else { return false }
            sample.hittable = action.isHittable
            sample.hittableCompleted = elapsed
            guard sample.hittable == true else { return false }
            guard !frame.isNull, !frame.isEmpty, frame.minX >= 0, frame.minY >= 0 else { return false }
            let keyboard = app.keyboards.firstMatch
            let keyboardExists = keyboard.exists
            sample.keyboardExistenceCompleted = elapsed
            sample.keyboardExists = keyboardExists
            if keyboardExists {
                let keyboardFrame = keyboard.frame
                sample.keyboardFrameCompleted = elapsed
                sample.keyboardFrame = keyboardFrame
                sample.ready = frame.maxY <= keyboardFrame.minY
            } else {
                sample.ready = true
            }
            return sample.ready
        } catch {
            sample.snapshotCompleted = elapsed
            sample.snapshotFailed = true
            return false
        }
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

    /// The current content identity shared by UI and e2e fixtures.
    var acceptedContentIdentifier: String {
        switch self {
        case .overview, .capital: "native.accounts"
        case .transactions: "native.transactions.results"
        case .planning: "shell.root.planning"
        case .analytics: "native.report.difference"
        }
    }

    /// The scroll owner exists independently of lazily mounted accepted content.
    var containerIdentifier: String {
        self == .analytics ? "native.analytics.results" : acceptedContentIdentifier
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

    /// Cancels the actual native popup with one measured outside tap, without choosing a command.
    func dismissShellMenu(_ item: XCUIElement, root: ShellRoot, in app: XCUIApplication) {
        guard let popup = nativeMenuPopup(containing: item, root: root, in: app) else { return }
        let window = app.windows.firstMatch
        guard let target = ShellMenuGeometry.outsideTarget(window: window.frame, popup: popup.viewport) else {
            XCTFail("The actual native popup must leave a complete44pt outside dismissal region.")
            return
        }
        let sheetIDs = ["shell.sheet.close", "native.settings.form"]
        let before = sheetIDs.map { app.descendants(matching: .any).matching(identifier: $0).count }
        let geometry = XCTAttachment(
            string:
                "root: \(root); window: \(window.frame); popup content: \(popup.element.frame); "
                + "viewport: \(popup.viewport); item: \(item.frame); "
                + "outside target: \(target); sheet IDs: \(sheetIDs); original counts: \(before)\n"
                + popup.element.debugDescription)
        geometry.name = "Measured native menu outside dismissal geometry"
        geometry.lifetime = .keepAlways; add(geometry)
        let original = XCTAttachment(screenshot: app.screenshot())
        original.name = "Native popup before one measured outside dismissal"
        original.lifetime = .keepAlways; add(original)
        window.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: target.midX - window.frame.minX, dy: target.midY - window.frame.minY)
        ).tap()
        let gone = [item, popup.element].map {
            XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: $0)
        }
        let result = XCTWaiter.wait(for: gone, timeout: shellTimeout)
        XCTAssertEqual(result, .completed, "The original popup and item must close on \(root).")
        let after = sheetIDs.map { app.descendants(matching: .any).matching(identifier: $0).count }
        let outcome = XCTAttachment(
            string: "sheet IDs: \(sheetIDs); before: \(before); after: \(after)\n" + app.debugDescription)
        outcome.name = "Native menu dismissal preserves the original sheet state"
        outcome.lifetime = .keepAlways; add(outcome)
        XCTAssertEqual(after, before, "Outside dismissal must not choose Settings or open another sheet.")
        XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Dismissal must keep the selected root.")
        XCTAssertTrue(app.shellElement(root.containerIdentifier).exists)
    }

    /// The native collection owns the item; its closest container defines the visible menu viewport.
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
        let candidates = app.collectionViews.containing(.any, identifier: actual.identifier).allElementsBoundByIndex
            .filter { $0.identifier == owner.identifier && $0.frame == owner.frame }
        guard candidates.count == 1 else {
            XCTFail("The observed closest popup owner must resolve to one actual native collection.")
            return nil
        }
        return (candidates[0], viewport)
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
