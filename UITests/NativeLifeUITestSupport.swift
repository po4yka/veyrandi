import XCTest

/// Shared steps of the life tools, plans, and trade reversal UI tests. They drive the example store, which has
/// a reference day of 24 September 2026 and EUR accounts with September expenses.
@MainActor
extension XCTestCase {
    /// Launches the shell on a new example store and waits for the example Overview.
    func launchLifeExample() -> XCUIApplication {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        return app
    }

    /// Opens a Planning row, such as Life tools or Plans, and waits for the page.
    func openPlanningLink(_ link: String, page: String, in app: XCUIApplication) {
        selectShellRoot(.planning, in: app)
        let open = app.buttons[link]
        lifeReveal(open, in: app)
        XCTAssertTrue(open.waitForExistence(timeout: shellTimeout), "Planning must offer \(link).")
        open.tap()
        XCTAssertTrue(app.shellElement(page).waitForExistence(timeout: shellTimeout), "\(page) must open.")
    }

    /// Scrolls the visible list until the element is hittable. A sheet scrolls only up, so that a swipe down
    /// cannot close it.
    func lifeReveal(_ element: XCUIElement, in app: XCUIApplication, inSheet: Bool = false) {
        for step in 0..<16 {
            if element.exists, element.isHittable {
                // XCUITest reports a row under the docked action above the keyboard as hittable, but a tap there
                // reaches the action. Drag slowly until the row is clear of that bar.
                let keyboard = app.keyboards.firstMatch
                let limit = keyboard.exists ? keyboard.frame.minY - 88 : .infinity
                if !inSheet || element.frame.maxY <= limit { return }
                let window = app.windows.firstMatch
                // The drag starts inside the form, above the bar background, and stays below the navigation bar.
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
            // Down the list first, then back up: the element can sit above or below the visible rows.
            if step < 8 { app.swipeUp() } else { app.swipeDown() }
        }
    }

    /// Types into a text field or a text view after it has keyboard focus.
    func lifeType(_ text: String, into element: XCUIElement, in app: XCUIApplication, inSheet: Bool = true) {
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), "\(element) must exist.")
        lifeReveal(element, in: app, inSheet: inSheet)
        element.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout), "The keyboard must open.")
        element.typeText(text)
    }

    /// Opens a menu picker and taps the first option whose label matches.
    func lifeChoose(_ picker: XCUIElement, option: NSPredicate, in app: XCUIApplication) {
        XCTAssertTrue(picker.waitForExistence(timeout: shellTimeout), "\(picker) must exist.")
        lifeReveal(picker, in: app, inSheet: true)
        let identifier = picker.identifier
        let label = picker.label
        picker.tap()
        // The picker label shows the chosen value, so the option query leaves the picker itself out.
        let options = app.buttons.matching(option).matching(
            identifier.isEmpty
                ? NSPredicate(format: "label != %@", label) : NSPredicate(format: "identifier != %@", identifier))
        let choice = options.firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: shellTimeout), "The menu must offer \(option).")
        choice.tap()
        XCTAssertTrue(choice.waitForNonExistence(timeout: shellTimeout), "The menu must close.")
    }

    /// Taps an enabled button after it is ready.
    func lifeTap(_ button: XCUIElement, in app: XCUIApplication, inSheet: Bool = false) {
        XCTAssertTrue(button.waitForExistence(timeout: shellTimeout), "\(button) must exist.")
        lifeReveal(button, in: app, inSheet: inSheet)
        let enabled = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "enabled == true AND hittable == true"), object: button)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: shellTimeout), .completed, "\(button) must be ready.")
        button.tap()
    }

    /// Waits until the label of the element contains the text.
    func lifeWaitLabel(_ element: XCUIElement, contains text: String, _ message: String) {
        let match = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", text), object: element)
        let result = XCTWaiter.wait(for: [match], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, message + " Label: \(element.exists ? element.label : "missing").")
    }

    /// Waits until the value of the element equals the text.
    func lifeWaitValue(_ element: XCUIElement, equals text: String, _ message: String) {
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text), object: element)
        let result = XCTWaiter.wait(for: [match], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, message + " Value: \(String(describing: element.value)).")
    }

    /// The row button whose identifier starts with the prefix and whose label contains the text.
    func lifeRow(_ prefix: String, containing text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", prefix, text)
        ).firstMatch
    }

    /// Goes back one page in the navigation stack.
    func lifeBack(in app: XCUIApplication) {
        let back = app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: shellTimeout)); back.tap()
    }

    /// Chooses a day of the compact date picker at `index` in the open form, then closes the calendar.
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

    /// Keeps the hierarchy and a screenshot of the current state with the test result.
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
