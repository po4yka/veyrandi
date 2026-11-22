import XCTest

/// The Overview customization menu and native drag, reached from the running app.
@MainActor
extension NativeOverviewTests {
    /// Adds native caller coverage to the existing Overview boundary red; no separate red is claimed.
    func testCustomizationMenuAndNativeDragPersistOrder() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        guard await expectOverviewCustomizationOrder(["cashFlow", "week", "topSpending"], in: app) else { return }
        let week = overviewCustomizationRow("week", in: app)
        let menu = week.buttons["Move block"]
        guard await waitForNativeAction(menu, in: app) else { XCTFail("Week must expose its Move block menu"); return }
        menu.tap()
        let moveToTop = app.buttons["Move to top"]
        XCTAssertTrue(moveToTop.waitForExistence(timeout: shellTimeout))
        guard moveToTop.exists else { return }; moveToTop.tap()
        guard await expectOverviewCustomizationOrder(["week", "cashFlow", "topSpending"], in: app) else { return }
        let source = overviewCustomizationRow("topSpending", in: app)
        let handles = source.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Reorder"))
        XCTAssertTrue(handles.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(handles.count, 1, "Drag must use the native List reorder control in the exact source row.")
        guard handles.count == 1 else { capture(app, name: "Missing native Overview reorder handle"); return }
        let handle = handles.firstMatch
        guard await waitForNativeAction(handle, in: app) else {
            XCTFail("Native reorder handle must be hittable"); return
        }
        let destination = overviewCustomizationRow("cashFlow", in: app)
        XCTAssertTrue(destination.isHittable)
        capture(app, name: "Overview order after Move to top before native drag")
        handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
            forDuration: 0.6,
            thenDragTo: destination.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.2)),
            withVelocity: .slow, thenHoldForDuration: 0.1)
        let acceptedOrder = ["week", "topSpending", "cashFlow"]
        guard await expectOverviewCustomizationOrder(acceptedOrder, in: app) else { return }
        capture(app, name: "Overview order after native List drag")
        app.buttons["native.overview.customize.done"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        app.buttons["shell.toolbar.more"].tap()
        app.buttons["native.overview.customize"].tap()
        guard await expectOverviewCustomizationOrder(acceptedOrder, in: app) else { return }
        capture(app, name: "Accepted Overview menu and drag order survives relaunch")
        app.buttons["native.overview.customize.cancel"].tap()
        XCTAssertTrue(app.shellElement("native.overview.customization").waitForNonExistence(timeout: shellTimeout))
    }

    private func overviewCustomizationRow(_ kind: String, in app: XCUIApplication) -> XCUIElement {
        app.shellElement("native.overview.customization").cells.containing(
            .button, identifier: "native.overview.hide." + kind
        ).firstMatch
    }

    private func expectOverviewCustomizationOrder(_ kinds: [String], in app: XCUIApplication) async -> Bool {
        let list = app.shellElement("native.overview.customization")
        XCTAssertTrue(list.waitForExistence(timeout: shellTimeout))
        let rows = kinds.map { overviewCustomizationRow($0, in: app) }
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated {
                    guard rows.allSatisfy({ $0.exists && $0.isHittable && !$0.frame.isEmpty }) else { return false }
                    return zip(rows, rows.dropFirst()).allSatisfy { $0.frame.maxY <= $1.frame.minY }
                }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        if result != .completed {
            let hierarchy = XCTAttachment(string: "Expected native row order: \(kinds)\n" + app.debugDescription)
            hierarchy.name = "Overview reorder hierarchy"; hierarchy.lifetime = .keepAlways; add(hierarchy)
            capture(app, name: "Overview native row order failure")
        }
        XCTAssertEqual(result, .completed, "Native cells must appear in the exact requested relative order: \(kinds)")
        return result == .completed
    }
}
