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
        lifeReveal(open, in: app, reach: 28)
        XCTAssertTrue(open.waitForExistence(timeout: shellTimeout), "Planning must offer \(link).")
        open.tap()
        XCTAssertTrue(app.shellElement(page).waitForExistence(timeout: shellTimeout), "\(page) must open.")
    }

    func revealFromMargin(_ element: XCUIElement, in app: XCUIApplication, attempts: Int = 24) {
        let lower = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.6))
        let upper = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.35))
        for step in 0..<(2 * attempts) {
            if element.exists, element.isHittable { return }
            if step < attempts {
                lower.press(forDuration: 0.05, thenDragTo: upper)
            } else {
                upper.press(forDuration: 0.05, thenDragTo: lower)
            }
        }
    }

    func assertDecisionsStack(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let buy = app.buttons["native.purchases.check.buy"].frame
        let wait = app.buttons["native.purchases.check.wait"].frame
        let skip = app.buttons["native.purchases.check.skip"].frame
        XCTAssertFalse(
            buy.isEmpty || wait.isEmpty || skip.isEmpty, "The three decisions must show.", file: file, line: line)
        XCTAssertEqual(buy.width, wait.width, accuracy: 1, file: file, line: line)
        XCTAssertEqual(wait.width, skip.width, accuracy: 1, file: file, line: line)
        XCTAssertGreaterThanOrEqual(wait.minY, buy.maxY, "Wait must be below Buy now.", file: file, line: line)
        XCTAssertGreaterThanOrEqual(skip.minY, wait.maxY, "Skip must be below Wait.", file: file, line: line)
    }

    func revealInSheet(_ element: XCUIElement, in app: XCUIApplication, upward: Bool = false) {
        let form = app.collectionViews["native.purchases.inputForm"]
        let done = app.buttons["native.purchases.check.price.done"].firstMatch
        if done.exists {
            _ = pollUntil(timeout: 3, holding: 3) {
                let keyboard = app.keyboards.firstMatch
                return keyboard.exists && keyboard.frame.intersects(app.windows.firstMatch.frame)
            }
        }
        revealInForm(element, in: form, upward: upward, attempts: 20, horizontalPosition: 0.02) {
            var visible = app.windows.firstMatch.frame
            if let keyboard = try? app.keyboards.firstMatch.snapshot(), keyboard.frame.intersects(visible) {
                visible.size.height = keyboard.frame.minY - visible.minY
            }
            if let bar = try? done.snapshot(), bar.frame.intersects(visible) {
                visible.size.height = bar.frame.minY - visible.minY
            }
            if let top = app.visibleNavigationBarBottom() {
                visible = visible.intersection(
                    CGRect(x: visible.minX, y: top, width: visible.width, height: max(0, visible.maxY - top)))
            }
            return visible
        }
    }

    func revealInForm(
        _ element: XCUIElement, in form: XCUIElement, upward: Bool = false, attempts: Int,
        horizontalPosition: CGFloat = 0.5, viewport: () -> CGRect
    ) {
        guard form.waitForExistence(timeout: shellTimeout) else { return XCTFail("The form must be open.") }
        var previous: Data?
        var backwards = upward
        var turned = false
        for step in 0...attempts {
            let bounds = form.frame
            let visible = bounds.intersection(viewport())
            guard visible.height > 44 else { return XCTFail("The form is covered.") }
            let target = try? element.snapshot().frame
            if let target, !target.isEmpty, visible.contains(target), element.isHittable { return }
            guard step < attempts else { break }
            let screen = form.screenshot().pngRepresentation
            if previous == screen {
                if turned { break }
                backwards.toggle()
                turned = true
            } else if let target, !target.isEmpty {
                backwards = target.midY < visible.midY
            }
            previous = screen
            let reach = visible.height * 0.45
            let distance = target.map { min(reach, max(44, abs($0.midY - visible.midY))) } ?? reach
            let delta = backwards ? distance : -distance
            let start = form.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(
                    dx: visible.minX + visible.width * horizontalPosition - bounds.minX,
                    dy: visible.midY - bounds.minY - delta / 2))
            start.press(
                forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: delta)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTFail("The control is not reachable inside the form: \(element)")
    }

    func centerChart(_ plot: XCUIElement, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let screen = window.frame
        let gutter = window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 8, dy: screen.height / 2))
        for _ in 0..<6 {
            let excess = plot.frame.midY - screen.minY - screen.height * 0.45
            guard abs(excess) > 24 else { break }
            gutter.press(
                forDuration: 0.1, thenDragTo: gutter.withOffset(CGVector(dx: 0, dy: -max(min(excess, 300), -300))),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
    }

    private func lifeKeyboardLimit(in app: XCUIApplication) -> CGFloat {
        let keyboard = app.keyboards.firstMatch
        return keyboard.exists ? keyboard.frame.minY - 88 : .infinity
    }

    private func lifeTabBarLimit(in app: XCUIApplication) -> CGFloat {
        let tabs = app.tabBars.firstMatch
        guard tabs.exists, tabs.frame.minY > app.windows.firstMatch.frame.midY else { return .infinity }
        return tabs.frame.minY - 8
    }

    func lifeReveal(_ element: XCUIElement, in app: XCUIApplication, inSheet: Bool = false, reach: Int = 16) {
        var barDrag = inSheet
        for step in 0..<(2 * reach) {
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
                let limit = inSheet ? lifeKeyboardLimit(in: app) : lifeTabBarLimit(in: app)
                let before = element.frame.maxY
                if before <= limit { return }
                let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                    CGVector(dx: window.frame.midX, dy: max(limit - 140, window.frame.minY + 200)))
                let travel = min(element.frame.maxY - limit + 16, max(limit - 140 - window.frame.minY - 120, 0))
                guard travel > 0 else { return }
                start.press(
                    forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -travel)),
                    withVelocity: .slow, thenHoldForDuration: 0.1)
                if !inSheet, element.frame.maxY >= before { return }
                continue
            }
            if inSheet && step >= reach { return }
            let middle = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: window.frame.midX, dy: window.frame.midY))
            let travel = (step < reach ? -1 : 1) * window.frame.height / 3
            middle.press(
                forDuration: 0.05, thenDragTo: middle.withOffset(CGVector(dx: 0, dy: travel)),
                withVelocity: .fast, thenHoldForDuration: 0.1)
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

    func lifeCountry(_ code: String, in app: XCUIApplication) {
        let country = app.buttons["native.longevity.country"]
        lifeReveal(country, in: app, inSheet: true)
        country.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout), "The country list must have a search.")
        search.tap()
        search.typeText(Locale(identifier: "en_US").localizedString(forRegionCode: code) ?? code)
        let row = app.buttons["native.longevity.country.\(code)"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "The country list must offer \(code).")
        row.tap()
        XCTAssertTrue(country.waitForExistence(timeout: shellTimeout), "A selection must return to the form.")
    }

    func lifeType(_ text: String, into element: XCUIElement, in app: XCUIApplication, inSheet: Bool = true) {
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), "\(element) must exist.")
        lifeReveal(element, in: app, inSheet: inSheet)
        element.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout), "The keyboard must open.")
        element.typeText(text)
    }

    func checkPurchase(_ price: String, in app: XCUIApplication) {
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let check = app.buttons["native.purchases.check"]
        lifeReveal(check, in: app)
        check.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        lifeType("Synthetic purchase", into: app.textFields["native.purchases.check.name"], in: app)
        lifeType(price, into: app.textFields["native.purchases.check.price"], in: app)
        app.buttons["native.purchases.check.price.done"].tap()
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
