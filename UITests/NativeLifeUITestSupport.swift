import XCTest

@MainActor
extension XCTestCase {
    func launchLifeExample() -> XCUIApplication {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        return app
    }

    func openPlanningLink(_ link: String, page: String, in app: XCUIApplication) {
        selectShellRoot(.planning, in: app)
        let open = app.buttons[link]
        lifeReveal(open, in: app)
        XCTAssertTrue(open.waitForExistence(timeout: shellTimeout), "Planning must offer \(link).")
        open.tap()
        XCTAssertTrue(app.shellElement(page).waitForExistence(timeout: shellTimeout), "\(page) must open.")
    }

    func revealInSheet(_ element: XCUIElement, in app: XCUIApplication, upward: Bool = false) {
        let lower = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let upper = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        for step in 0..<40 {
            if element.exists, element.isHittable {
                let keyboard = app.keyboards.firstMatch
                if !keyboard.exists || element.frame.maxY <= keyboard.frame.minY { return }
            }
            if (step < 14) != upward {
                lower.press(forDuration: 0.05, thenDragTo: upper)
            } else {
                upper.press(forDuration: 0.05, thenDragTo: lower)
            }
        }
    }

    func lifeReveal(_ element: XCUIElement, in app: XCUIApplication, inSheet: Bool = false) {
        var barDrag = inSheet
        for step in 0..<16 {
            let window = app.windows.firstMatch
            if barDrag, let hidden = lifeBarOverlap(element, in: app) {
                let before = element.frame.minY
                let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                    CGVector(dx: window.frame.midX, dy: window.frame.midY))
                start.press(
                    forDuration: 0.05,
                    thenDragTo: start.withOffset(CGVector(dx: 0, dy: min(hidden + 24, window.frame.height / 3))),
                    withVelocity: .slow, thenHoldForDuration: 0.1)
                barDrag = element.frame.minY > before
                continue
            }
            if element.exists, element.isHittable {
                guard inSheet else { return }
                let keyboard = app.keyboards.firstMatch
                let limit = keyboard.exists ? keyboard.frame.minY - 88 : .infinity
                if element.frame.maxY <= limit { return }
                let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                    CGVector(dx: window.frame.midX, dy: max(limit - 140, window.frame.minY + 200)))
                let travel = min(element.frame.maxY - limit + 16, max(limit - 140 - window.frame.minY - 120, 0))
                guard travel > 0 else { return }
                start.press(
                    forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -travel)),
                    withVelocity: .slow, thenHoldForDuration: 0.1)
                continue
            }
            if inSheet && step >= 8 { return }
            if step < 8 { app.swipeUp() } else { app.swipeDown() }
        }
    }

    private func lifeBarOverlap(_ element: XCUIElement, in app: XCUIApplication) -> CGFloat? {
        guard element.exists else { return nil }
        let bars = app.navigationBars.allElementsBoundByIndex.filter(\.isHittable)
        guard let bottom = bars.map(\.frame.maxY).max(), element.frame.minY < bottom else { return nil }
        let name = element.identifier.isEmpty ? element.label : element.identifier
        guard !name.isEmpty, !app.navigationBars.descendants(matching: .any)[name].exists else { return nil }
        return bottom - element.frame.minY
    }

    func lifeType(_ text: String, into element: XCUIElement, in app: XCUIApplication, inSheet: Bool = true) {
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), "\(element) must exist.")
        lifeReveal(element, in: app, inSheet: inSheet)
        element.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout), "The keyboard must open.")
        element.typeText(text)
    }

    func lifeChoose(_ picker: XCUIElement, option: NSPredicate, in app: XCUIApplication) {
        XCTAssertTrue(picker.waitForExistence(timeout: shellTimeout), "\(picker) must exist.")
        lifeReveal(picker, in: app, inSheet: true)
        let identifier = picker.identifier
        let label = picker.label
        picker.tap()
        let options = app.buttons.matching(option).matching(
            identifier.isEmpty
                ? NSPredicate(format: "label != %@", label) : NSPredicate(format: "identifier != %@", identifier))
        let choice = options.firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: shellTimeout), "The menu must offer \(option).")
        choice.tap()
        XCTAssertTrue(choice.waitForNonExistence(timeout: shellTimeout), "The menu must close.")
    }

    func lifeTap(_ button: XCUIElement, in app: XCUIApplication, inSheet: Bool = false) {
        XCTAssertTrue(button.waitForExistence(timeout: shellTimeout), "\(button) must exist.")
        lifeReveal(button, in: app, inSheet: inSheet)
        let enabled = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "enabled == true AND hittable == true"), object: button)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: shellTimeout), .completed, "\(button) must be ready.")
        button.tap()
    }

    func lifeWaitLabel(_ element: XCUIElement, contains text: String, _ message: String) {
        let match = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", text), object: element)
        let result = XCTWaiter.wait(for: [match], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, message + " Label: \(element.exists ? element.label : "missing").")
    }

    func lifeWaitValue(_ element: XCUIElement, equals text: String, _ message: String) {
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text), object: element)
        let result = XCTWaiter.wait(for: [match], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, message + " Value: \(String(describing: element.value)).")
    }

    func lifeRow(_ prefix: String, containing text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", prefix, text)
        ).firstMatch
    }

    func lifeBack(in app: XCUIApplication) {
        let back = app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: shellTimeout)); back.tap()
    }

    func lifeChooseDay(_ day: String, picker index: Int, title: String, in app: XCUIApplication) {
        let picker = app.datePickers.element(boundBy: index)
        XCTAssertTrue(picker.waitForExistence(timeout: shellTimeout), "The form must show date picker \(index).")
        let button = picker.buttons.firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: shellTimeout)); button.tap()
        let choice = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", day)).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: shellTimeout), "The calendar must offer \(day).")
        choice.tap()
        app.navigationBars[title].tap()
        XCTAssertTrue(choice.waitForNonExistence(timeout: shellTimeout), "The calendar must close.")
    }

    func lifeRetain(_ name: String, in app: XCUIApplication) {
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = name + " hierarchy"
        tree.lifetime = .keepAlways
        add(tree)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
