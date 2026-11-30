import XCTest

@MainActor
final class NativeCapitalHemTests: XCTestCase {
    func testTheHemSelectsASnapshotAndSpeaksItsThreeAmounts() {
        let book = NativeTestBook(currency: "EUR")
            .account("Everyday", opening: "5000", openedDaysAgo: 220)
            .category("Groceries")
            .expense("400", account: "Everyday", category: "Groceries", daysAgo: 150)
            .income("900", account: "Everyday", daysAgo: 90)
            .expense("250", account: "Everyday", category: "Groceries", daysAgo: 40)
            .debt("Car loan", principal: "1200")
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.capital, in: app)
        let plot = app.shellElement("native.chart.netWorthHistory.plot")
        lifeReveal(plot, in: app)
        XCTAssertTrue(
            plot.waitForExistence(timeout: shellTimeout),
            "An account that is 220 days old gives six complete month ends, so the hem shows.")
        XCTAssertEqual(plot.label, "Net worth history")
        let rest = plot.value as? String ?? ""
        XCTAssertTrue(
            rest.contains("Assets") && rest.contains("Liabilities"), "The newest snapshot is spoken. Value: \(rest)")
        XCTAssertFalse(rest.contains("nan"), "The spoken value has real amounts. Value: \(rest)")
        XCTAssertFalse(app.buttons["native.chart.netWorthHistory.detail"].exists, "No snapshot is selected at rest.")
        lifeRetain("Capital hem at rest", in: app)

        plot.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.3)).tap()
        let detail = app.buttons["native.chart.netWorthHistory.detail"]
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout), "A tap on the hem selects a snapshot.")
        let selected = plot.value as? String ?? ""
        XCTAssertNotEqual(selected, rest, "The spoken value follows the selection.")
        XCTAssertTrue(selected.contains("Assets") && selected.contains("Liabilities"), "Value: \(selected)")
        let readout = app.shellElement("native.chart.netWorthHistory.readout")
        XCTAssertTrue(
            readout.label.contains("Assets") && readout.label.contains("Liabilities"), "Readout: \(readout.label)")
        lifeRetain("Capital hem with a selection", in: app)

        plot.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.3)).tap()
        XCTAssertTrue(becomesAbsent(detail), "A second tap on the selected snapshot clears the selection.")
        plot.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.3)).tap()
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout), "A tap selects the snapshot again.")

        let clear = app.buttons["native.chart.netWorthHistory.clear"]
        lifeReveal(clear, in: app)
        clear.tap()
        XCTAssertTrue(becomesAbsent(detail), "Clear selection removes the selection.")
        XCTAssertEqual(plot.value as? String, rest, "The spoken value returns to the newest snapshot.")

        let middle = plot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        middle.press(forDuration: 0.6, thenDragTo: plot.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5)))
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout), "A press and a drag select a snapshot.")
        let oldest = plot.value as? String ?? ""
        XCTAssertNotEqual(oldest, rest, "The drag ends on the oldest snapshot.")
        XCTAssertNotEqual(oldest, selected, "The scrub goes past the snapshot of the tap.")
        plot.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
            .press(forDuration: 0.6, thenDragTo: plot.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)))
        XCTAssertEqual(plot.value as? String, rest, "A drag to the trailing edge selects the newest snapshot.")
        XCTAssertTrue(detail.exists, "The newest snapshot is selected, not only spoken.")
        lifeRetain("Capital hem after a scrub", in: app)
    }

    private func becomesAbsent(_ element: XCUIElement) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter.wait(for: [gone], timeout: shellTimeout) == .completed
    }
}
