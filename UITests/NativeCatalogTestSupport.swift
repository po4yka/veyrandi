import XCTest

@MainActor
extension XCTestCase {
    func openSettingsPage(_ identifier: String, in app: XCUIApplication) {
        let link = app.buttons["native.settings.\(identifier)"]
        let order = [
            "catalog", "payees", "templates", "trash", "reviews", "account", "appearance", "entryMode",
            "currency", "privacy", "interface", "notifications", "data", "localBooks",
        ]
        let window = app.windows.firstMatch.frame
        let visible = order.indices.filter { index in
            let row = app.buttons["native.settings.\(order[index])"]
            return row.exists && row.isHittable && window.intersects(row.frame)
        }
        let upward =
            order.firstIndex(of: identifier).map { target in
                visible.min().map { target < $0 } ?? false
            } ?? false
        showCoreControl(link, in: app, searchUpward: upward)
        guard link.exists && link.isHittable else { return }
        link.tap()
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

    func finishCoreInput(in app: XCUIApplication) {
        let keyboard = app.keyboards.firstMatch
        guard keyboard.exists else { return }
        let done = app.toolbars.buttons.matching(NSPredicate(format: "label IN %@", ["Done", "Готово"]))
            .firstMatch
        XCTAssertTrue(done.exists && done.isHittable)
        guard done.exists && done.isHittable else { return }
        done.tap()
        XCTAssertTrue(keyboard.waitForNonExistence(timeout: shellTimeout))
    }

    func saveCoreCatalogEditor(
        _ app: XCUIApplication, rule: Bool, captureName: String = "EN", reviewCapture: String? = nil
    ) async {
        finishCoreInput(in: app)
        let review = app.buttons[rule ? "native.rules.review" : "native.catalog.review"]
        let ready = await waitForNativeAction(review, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        review.tap()
        let save = app.buttons["native.catalog.save"]
        showCoreControl(save, in: app)
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        if rule { captureCore(app, "Rule review \(captureName)") }
        if let reviewCapture { captureCore(app, reviewCapture) }
        save.tap()
        XCTAssertTrue(
            app.shellElement(rule ? "native.rules.saved" : "native.catalog.saved").waitForExistence(
                timeout: shellTimeout))
        let done = app.buttons[rule ? "native.rules.done" : "native.catalog.done"]
        showCoreControl(done, in: app); done.tap()
    }

    func showCoreControl(_ element: XCUIElement, in app: XCUIApplication, searchUpward: Bool = false) {
        for _ in 0..<12 {
            let viewport = coreControlViewport(in: app, for: element)
            let frame = element.exists ? element.frame : .zero
            let rendered = !frame.isEmpty && frame.minY.isFinite && frame.maxY.isFinite
            if rendered && element.isHittable && viewport.contains(coreActivationFrame(element)) {
                print("Core target \(element.identifier): frame \(frame); viewport \(viewport)")
                return
            }
            let distance: CGFloat
            if rendered, coreActivationFrame(element).minY < viewport.minY {
                distance = min(viewport.height * 0.4, viewport.minY - coreActivationFrame(element).minY + 16)
            } else if rendered {
                distance = -min(viewport.height * 0.4, max(44, coreActivationFrame(element).maxY - viewport.maxY + 16))
            } else {
                distance = (searchUpward ? 1 : -1) * viewport.height * 0.4
            }
            let origin = app.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: viewport.midX, dy: viewport.midY))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)))
        }
        captureCore(app, "Control visibility failure")
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Control visibility AX"; hierarchy.lifetime = .keepAlways; add(hierarchy)
        let viewport = coreControlViewport(in: app, for: element)
        let identity = element.exists ? element.identifier : "unmaterialized"
        let frame = element.exists ? String(describing: element.frame) : "absent"
        XCTFail("Control is not visible: \(identity), frame \(frame), viewport \(viewport)")
    }

    private func coreActivationFrame(_ element: XCUIElement) -> CGRect {
        let frame = element.frame
        let width = min(44, frame.width), height = min(44, frame.height)
        return CGRect(x: frame.midX - width / 2, y: frame.midY - height / 2, width: width, height: height)
    }

    private func coreControlViewport(in app: XCUIApplication, for element: XCUIElement) -> CGRect {
        let window = app.windows.firstMatch.frame
        let top = max(window.minY, app.navigationBars.allElementsBoundByIndex.last?.frame.maxY ?? window.minY)
        var bottom = window.maxY
        let targetIdentifier = element.exists ? element.identifier : ""
        for identifier in ["native.entry.save", "native.rules.review", "native.catalog.review"]
        where identifier != targetIdentifier {
            let footer = app.buttons[identifier].firstMatch
            if footer.exists, footer.frame.intersects(window) { bottom = min(bottom, footer.frame.minY) }
        }
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists { bottom = min(bottom, keyboard.frame.minY) }
        return CGRect(x: window.minX, y: top, width: window.width, height: max(0, bottom - top))
    }

    func captureCore(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }

}
