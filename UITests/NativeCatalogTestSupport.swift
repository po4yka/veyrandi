import XCTest

@MainActor
extension XCTestCase {
    func openSettingsPage(_ identifier: String, in app: XCUIApplication) {
        let link = app.buttons["native.settings.\(identifier)"]
        let order = [
            "space.new", "reviews", "members", "catalog", "payees", "commitments", "templates", "data", "trash",
            "space.rename", "customizeOverview", "account", "sync", "backup", "localBooks", "connections",
            "aiAnalysis", "privacy", "access", "appearance", "entryMode", "currency", "interface", "notifications",
            "whatsNew", "guides", "diagnostics", "about",
        ]
        let tree = app.accessibilityTree
        let window = tree?.all(.window).first?.frame ?? app.windows.firstMatch.frame
        let visible = order.indices.filter { index in
            tree?.all(.button, "native.settings.\(order[index])").contains {
                window.intersects($0.frame) && !$0.frame.isEmpty
            } ?? false
        }
        let upward =
            order.firstIndex(of: identifier).map { target in
                visible.min().map { target < $0 } ?? false
            } ?? false
        showCoreControl(link, in: app, searchUpward: upward)
        guard link.exists && link.isHittable else { return }
        link.tap()
    }

    func assertNoUnfinishedChanges(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        XCTAssertTrue(
            app.buttons["native.settings.trash"].waitForExistence(timeout: shellTimeout),
            "Settings must show the rows of the loaded book.")
        XCTAssertFalse(
            app.buttons["native.settings.reviews"].waitForExistence(timeout: 3),
            "A discarded change must leave nothing unfinished.")
    }

    func waitForAppliedSettingsChoice(_ identifier: String, in app: XCUIApplication) {
        let control = app.shellElement(identifier)
        let applied = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: control)
        XCTAssertEqual(XCTWaiter.wait(for: [applied], timeout: shellTimeout), .completed, identifier)
        XCTAssertFalse(app.activityIndicators.firstMatch.exists, "The choice is saved at once.")
    }

    func returnToSettingsRoot(in app: XCUIApplication) {
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.settings.form").waitForExistence(timeout: shellTimeout))
    }

    func createCoreCatalogItem(_ name: String, button: String, in app: XCUIApplication) async {
        let add = app.buttons[button]
        showCoreControl(add, in: app); add.tap()
        let field = app.textFields["native.catalog.name"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout)); field.tap(); field.typeText(name)
        await saveCoreCatalogEditor(app, rule: false)
    }

    func finishCoreInput(in app: XCUIApplication, rule: Bool = false) async {
        let keyboard = app.keyboards.firstMatch
        guard keyboard.exists else { return }
        let done = app.buttons[rule ? "native.rules.inputDone" : "native.catalog.inputDone"]
        let ready = await waitForNativeAction(done, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        captureCore(app, "Before catalog input Done")
        done.tap()
        let ended = keyboard.waitForNonExistence(timeout: shellTimeout)
        if !ended { captureCore(app, "Input remains after Done") }
        XCTAssertTrue(ended)
    }

    func saveCoreCatalogEditor(
        _ app: XCUIApplication, rule: Bool, captureName: String = "EN", reviewCapture: String? = nil,
        expectedAccountWords: [String] = []
    ) async {
        await finishCoreInput(in: app, rule: rule)
        guard rule else {
            let save = app.buttons["native.catalog.save"]
            let ready = await waitForNativeAction(save, in: app)
            XCTAssertTrue(ready); guard ready else { return }
            if let reviewCapture { captureCore(app, reviewCapture) }
            save.tap()
            let unsaved = app.buttons["native.catalog.cancel"]
            XCTAssertTrue(unsaved.waitForNonExistence(timeout: shellTimeout), "The form must finish the save.")
            return
        }
        let review = app.buttons["native.rules.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        review.tap()
        XCTAssertTrue(review.waitForNonExistence(timeout: shellTimeout))
        if rule {
            let conditions = app.staticTexts["native.rules.review.conditions"]
            showCoreControl(conditions, in: app, searchUpward: true)
            captureCore(app, "Rule review conditions \(captureName)")
        }
        if !expectedAccountWords.isEmpty {
            let value = app.staticTexts["native.rules.review.accountName"]
            showCoreControl(value, in: app, completeFrame: true)
            captureCore(app, "Rule full account in complete review \(captureName)")
            do {
                let image = try XCTUnwrap(value.screenshot().image.cgImage)
                for word in expectedAccountWords { _ = try NativeExactValuePixels.exactValue(word, in: image) }
            } catch { XCTFail("The complete reviewed account must remain readable: \(error)") }
        }
        let save = app.buttons["native.catalog.save"]
        showCoreControl(save, in: app)
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        if rule { captureCore(app, "Rule review \(captureName)") }
        if let reviewCapture { captureCore(app, reviewCapture) }
        save.tap()
        XCTAssertTrue(app.shellElement("native.rules.saved").waitForExistence(timeout: shellTimeout))
        let done = app.buttons["native.rules.done"]
        showCoreControl(done, in: app); done.tap()
    }

    func assertEntryFailureFeedback(in app: XCUIApplication, retryLabel: String) async throws {
        let element = app.shellElement("native.entry.failure")
        let visible = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated {
                    guard element.exists else { return false }
                    let frame = element.frame
                    return !frame.isEmpty && self.entryFailureViewport(in: app).contains(frame)
                }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [visible], timeout: shellTimeout)
        captureCore(app, "Core control visibility: \(element.exists ? element.identifier : "absent")")
        let frame = element.exists ? String(describing: element.frame) : "absent"
        let facts = XCTAttachment(
            string: "frame: \(frame); viewport: \(entryFailureViewport(in: app))\n" + app.debugDescription)
        facts.name = "Core control visibility geometry and AX"; facts.lifetime = .keepAlways; add(facts)
        guard element.exists else { XCTFail("The failure feedback must be available."); return }
        let screenshot = element.screenshot()
        let pixels = XCTAttachment(screenshot: screenshot)
        pixels.name = "Native entry failure text pixels"; pixels.lifetime = .keepAlways; add(pixels)
        let ratio = try NativeExactValuePixels.veilContrast(XCTUnwrap(screenshot.image.cgImage))
        let reading = XCTAttachment(string: "Actual failure text contrast: \(ratio); floor: 4.5")
        reading.name = "Native entry failure text contrast"; reading.lifetime = .keepAlways; add(reading)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Meaningful entry feedback must meet DESIGN.md.")
        XCTAssertEqual(app.buttons["native.entry.save"].label, retryLabel)
        XCTAssertEqual(result, .completed, "The complete control must be visible above native bars and actions.")
    }

    private func entryFailureViewport(in app: XCUIApplication) -> CGRect {
        let form = app.collectionViews["native.entry.form"]
        let bars = app.navigationBars.containing(.button, identifier: "native.entry.cancel")
        let save = app.buttons["native.entry.save"]
        guard form.exists, bars.count == 1, save.exists else { return .null }
        let content = form.frame.intersection(app.windows.firstMatch.frame)
        guard !content.isEmpty, !content.isNull else { return .null }
        let top = max(content.minY, bars.firstMatch.frame.maxY)
        var bottom = min(content.maxY, save.frame.minY)
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists, content.intersects(keyboard.frame) { bottom = min(bottom, keyboard.frame.minY) }
        guard bottom > top else { return .null }
        return CGRect(x: content.minX, y: top, width: content.width, height: bottom - top)
    }

    func showCoreControl(
        _ element: XCUIElement, in app: XCUIApplication, searchUpward: Bool = false, completeFrame: Bool = false
    ) {
        var pressFailure = ""
        for _ in 0..<12 {
            let tree = app.accessibilityTree
            let viewport = coreControlViewport(in: app, for: element, tree: tree)
            let frame = element.exists ? element.frame : .zero
            let rendered = !frame.isEmpty && frame.minY.isFinite && frame.maxY.isFinite
            let activation = completeFrame ? frame : (rendered ? coreActivationFrame(frame) : .zero)
            if rendered && element.isHittable && viewport.contains(activation) {
                print("Core target \(element.identifier): frame \(frame); viewport \(viewport)")
                return
            }
            let distance: CGFloat
            if rendered, activation.minY < viewport.minY {
                distance = min(viewport.height * 0.4, viewport.minY - activation.minY + 16)
            } else if rendered {
                distance = -min(viewport.height * 0.4, max(44, activation.maxY - viewport.maxY + 16))
            } else {
                distance = (searchUpward ? 1 : -1) * viewport.height * 0.4
            }
            let window = tree?.all(.window).first?.frame ?? app.windows.firstMatch.frame
            guard let blocked = corePressBlockers(in: app, viewport: viewport) else {
                pressFailure = "no scroll container under viewport \(viewport) takes touches"
                break
            }
            let pressBlocked = blocked + (rendered ? [frame] : [])
            let full = ShellRootPanGeometry.startTarget(
                viewport: viewport, upward: distance < 0, blocked: pressBlocked, distance: distance)
            let pan =
                full.map { ($0, distance) }
                ?? ShellRootPanGeometry.shortenedStart(
                    viewport: viewport, upward: distance < 0, blocked: pressBlocked, distance: distance)
            let tiled = pan == nil
            let rowStart = ShellRootPanGeometry.startTarget(
                viewport: viewport, upward: distance < 0, blocked: rendered ? [frame] : [], distance: distance)
            guard let (startTarget, panDistance) = pan ?? rowStart.map({ ($0, distance) }),
                window.contains(startTarget)
            else {
                pressFailure = "no start box: viewport \(viewport); distance \(distance); blocked \(blocked)"
                break
            }
            let endPoint = CGPoint(x: startTarget.midX, y: startTarget.midY + panDistance)
            guard window.contains(endPoint) else { break }
            if let keyboard = app.accessibilityTree?.all(.keyboard).first, keyboard.frame.minY < viewport.maxY - 1 {
                continue
            }
            let origin = app.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: startTarget.midX, dy: startTarget.midY))
            let end = start.withOffset(CGVector(dx: 0, dy: panDistance))
            if tiled {
                start.press(forDuration: 0.1, thenDragTo: end)
            } else {
                start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
            }
        }
        captureCore(app, "Control visibility failure")
        let viewport = coreControlViewport(in: app, for: element)
        let hierarchy = XCTAttachment(
            string: "viewport: \(viewport); navigation bars: \(app.navigationBarFacts)\n" + app.debugDescription)
        hierarchy.name = "Control visibility AX"; hierarchy.lifetime = .keepAlways; add(hierarchy)
        let identity = element.exists ? element.identifier : "unmaterialized"
        let frame = element.exists ? String(describing: element.frame) : "absent"
        XCTFail(
            "Control is not visible: \(identity), frame \(frame), viewport \(viewport); "
                + "navigation bars: \(app.navigationBarFacts); \(pressFailure)")
    }

    private func corePressBlockers(in app: XCUIApplication, viewport: CGRect) -> [CGRect]? {
        let containers = app.collectionViews.allElementsBoundByIndex + app.scrollViews.allElementsBoundByIndex
        let ranked = containers.enumerated().map { (index: $0.offset, element: $0.element, frame: $0.element.frame) }
            .filter { $0.frame.intersects(viewport) }
            .sorted {
                let left = $0.frame.intersection(viewport).height, right = $1.frame.intersection(viewport).height
                return left != right ? left > right : $0.index > $1.index
            }
        func takesTouches(_ container: XCUIElement) -> Bool {
            container.isHittable
                || (container.buttons.allElementsBoundByIndex + container.switches.allElementsBoundByIndex
                    + container.cells.allElementsBoundByIndex)
                    .contains { $0.frame.intersects(viewport) && $0.isHittable }
        }
        guard let container = ranked.first(where: { takesTouches($0.element) })?.element,
            let snapshot = try? container.snapshot()
        else { return nil }
        let interactive: Set<XCUIElement.ElementType> = [
            .button, .switch, .toggle, .textField, .secureTextField, .textView, .picker, .pickerWheel, .slider,
            .menu, .menuButton, .link, .segmentedControl, .stepper, .datePicker, .scrollBar,
        ]
        var frames: [CGRect] = []
        func visit(_ node: any XCUIElementSnapshot) {
            let indicator = node.elementType == .other && (node.value as? String)?.hasSuffix("%") == true
            if interactive.contains(node.elementType) || indicator { frames.append(node.frame) }
            node.children.forEach(visit)
        }
        visit(snapshot)
        return frames
    }

    private func coreActivationFrame(_ frame: CGRect) -> CGRect {
        frame.insetBy(dx: max(0, (frame.width - 44) / 2), dy: max(0, (frame.height - 44) / 2))
    }

    private func coreControlViewport(
        in app: XCUIApplication, for element: XCUIElement, tree: NativeAXNode? = nil
    ) -> CGRect {
        guard let tree = tree ?? app.accessibilityTree else { return .null }
        let window = tree.all(.window).first?.frame ?? app.windows.firstMatch.frame
        let bars = tree.all(.navigationBar)
        let navigation = app.visibleNavigationBarBottom()
        let barBottoms = navigation.map { [$0] } ?? bars.map(\.frame.maxY)
        let titleRow = tree.all(.staticText)
            .filter { text in
                bars.contains { $0.identifier == text.label }
                    && barBottoms.contains { abs(text.frame.minY - $0) < 1 }
            }
            .map(\.frame.maxY).max()
        guard let chrome = titleRow ?? navigation else { return .null }
        let top = max(window.minY, chrome)
        var bottom = window.maxY
        let targetIdentifier = element.exists ? element.identifier : ""
        let footers = [
            "native.entry.save", "native.rules.review", "native.catalog.save", "native.budget.save",
            "native.goal.save",
        ]
        for identifier in footers
        where identifier != targetIdentifier {
            if let footer = tree.all(.button, identifier).first, footer.frame.intersects(window),
                footer.frame.minY > top
            {
                bottom = min(bottom, footer.frame.minY)
            }
        }
        if let reason = tree.all(.staticText, "native.entry.saveReason").first, reason.frame.minY > top {
            bottom = min(bottom, reason.frame.minY)
        }
        if let keyboard = tree.all(.keyboard).first { bottom = min(bottom, keyboard.frame.minY) }
        return CGRect(x: window.minX, y: top, width: window.width, height: max(0, bottom - top))
    }

    func captureCore(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }

}
