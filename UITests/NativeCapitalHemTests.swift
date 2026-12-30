import XCTest

@MainActor
final class NativeCapitalHemTests: XCTestCase {
    private var book: NativeTestBook {
        NativeTestBook(currency: "EUR")
            .account("Everyday", opening: "5000", openedDaysAgo: 220)
            .category("Groceries")
            .expense("400", account: "Everyday", category: "Groceries", daysAgo: 150)
            .income("900", account: "Everyday", daysAgo: 90)
            .expense("250", account: "Everyday", category: "Groceries", daysAgo: 40)
            .debt("Car loan", principal: "1200")
    }

    func testHistoryReversesFromTheDisplayedFrame() throws {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-motion"])
        selectShellRoot(.capital, in: app)
        let range = app.segmentedControls["native.chart.netWorthHistory.range"]
        lifeReveal(range, in: app)
        XCTAssertTrue(range.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(range.buttons["All"].isSelected)
        let readout = app.shellElement("native.chart.netWorthHistory.readout")
        let initial = readout.label
        range.buttons["3 months"].tap()
        let trace = app.shellElement("native.test.hem")
        XCTAssertTrue(trace.waitForExistence(timeout: shellTimeout))
        let frames = try XCTUnwrap(trace.value as? String).split(separator: "|").map { sample in
            sample.split(separator: ",").compactMap { Double($0) }
        }
        guard frames.count >= 4, frames.allSatisfy({ $0.count == 3 }) else {
            return XCTFail("Incomplete range trace: \(frames)")
        }
        let start = frames[0], turn = frames[1]
        XCTAssertEqual(start[0], 0)
        XCTAssertGreaterThan(turn[0], 0)
        XCTAssertLessThan(turn[0], 1)
        XCTAssertLessThan(turn[1], start[1])
        XCTAssertEqual(frames[2][0], turn[0], accuracy: 0.000001)
        XCTAssertTrue(frames.dropFirst(2).contains { $0[0] > 0 && $0[0] < turn[0] })
        XCTAssertEqual(frames.last?.first, 0)
        var previous = turn[0]
        var returning = false
        for frame in frames.dropFirst(2) {
            if frame[0] < previous { returning = true }
            if returning { XCTAssertLessThanOrEqual(frame[0], previous) }
            XCTAssertGreaterThanOrEqual(frame[0], 0)
            XCTAssertLessThan(frame[0], 1)
            for axis in 1...2 {
                let expected = start[axis] + (turn[axis] - start[axis]) * frame[0] / turn[0]
                XCTAssertEqual(frame[axis], expected, accuracy: 0.5)
            }
            previous = frame[0]
        }
        XCTAssertTrue(returning)
        XCTAssertEqual(readout.label, initial)
        XCTAssertTrue(range.buttons["All"].isSelected)
    }

    func testTheHistoryShowsItsChangeWhenOneExists() {
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.capital, in: app)
        let readout = app.shellElement("native.chart.netWorthHistory.readout")
        lifeReveal(readout, in: app)
        XCTAssertTrue(readout.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(readout.label.contains("Change"), "A history with a change shows it: \(readout.label)")
        XCTAssertFalse(readout.label.contains("Unavailable"), "The change has a value: \(readout.label)")
    }

    func testASwipeThatStartsOnTheHemScrollsThePage() {
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.capital, in: app)
        assertASwipeOnTheHemScrolls(in: app, place: "the Capital root")
        selectShellRoot(.overview, in: app)
        let tile = app.buttons["native.overview.tile.netWorth"]
        revealNativeOverview(tile, in: app)
        tile.tap()
        assertASwipeOnTheHemScrolls(in: app, place: "the net worth page of Overview")
        let plot = app.shellElement("native.chart.netWorthHistory.plot")
        plot.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.7))
            .press(forDuration: 0.5, thenDragTo: plot.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7)))
        XCTAssertTrue(
            app.buttons["native.chart.netWorthHistory.detail"].waitForExistence(timeout: shellTimeout),
            "A hold and a drag select a snapshot and do not close the pushed page.")
    }

    private func assertASwipeOnTheHemScrolls(in app: XCUIApplication, place: String) {
        let plot = app.shellElement("native.chart.netWorthHistory.plot")
        lifeReveal(plot, in: app)
        XCTAssertTrue(plot.waitForExistence(timeout: shellTimeout), "The hem shows on \(place).")
        centerChart(plot, in: app)
        let screen = app.windows.firstMatch.frame
        let before = plot.frame
        XCTAssertTrue(
            (screen.height * 0.3...screen.height * 0.6).contains(before.midY - screen.minY),
            "The hem is in the middle of the screen before the swipe on \(place). Frame: \(before)")
        let start = plot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -160)), withVelocity: .slow,
            thenHoldForDuration: 0.3)
        lifeRetain("After a swipe that starts on the hem, \(place)", in: app)
        XCTAssertEqual(app.state, .runningForeground, "The app stays in front after the swipe on \(place).")
        XCTAssertTrue(plot.exists, "The hem stays on screen after a swipe of 160 points on \(place).")
        XCTAssertLessThan(
            plot.frame.minY, before.minY - 60,
            "A swipe that starts on the hem scrolls \(place). The mark was at \(before) and is at \(plot.frame).")
        XCTAssertFalse(
            app.buttons["native.chart.netWorthHistory.detail"].exists,
            "A swipe on the hem selects no snapshot on \(place).")
    }

    func testTheHemSelectsASnapshotAndSpeaksItsThreeAmounts() {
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
        XCTAssertFalse(detail.exists, "On the Capital root a lifted finger returns the page to today.")
        XCTAssertEqual(plot.value as? String, rest, "After the finger lifts, the newest snapshot is spoken.")
        XCTAssertFalse(app.shellElement("native.capital.pastDate").exists, "The lead shows today again.")
        lifeRetain("Capital hem after a scrub", in: app)
    }

    func testAStepOnTheHemShowsThePageOfThatMonth() {
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.capital, in: app)
        let plot = app.shellElement("native.chart.netWorthHistory.plot")
        lifeReveal(plot, in: app)
        XCTAssertTrue(plot.waitForExistence(timeout: shellTimeout), "The hem shows.")
        let today = app.shellElement("native.capital.netWorth").label
        let past = app.shellElement("native.capital.pastDate")
        XCTAssertFalse(past.exists, "The page shows today at rest.")

        plot.decrement()
        XCTAssertTrue(past.waitForExistence(timeout: shellTimeout), "A step back shows the date of that month.")
        XCTAssertNotEqual(
            app.shellElement("native.capital.netWorth").label, today, "The net worth of that month shows.")
        XCTAssertFalse(
            app.buttons["native.portfolio.open"].exists, "No action of today shows on a past page.")
        lifeRetain("Capital page of an earlier month", in: app)

        plot.increment()
        XCTAssertTrue(becomesAbsent(past), "A step to the newest snapshot shows today.")
        XCTAssertEqual(app.shellElement("native.capital.netWorth").label, today, "Today's net worth shows again.")
    }

    private func becomesAbsent(_ element: XCUIElement) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter.wait(for: [gone], timeout: shellTimeout) == .completed
    }
}
