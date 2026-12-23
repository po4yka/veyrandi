import XCTest

@MainActor
final class NativeCapitalSnapshotUITests: XCTestCase {
    func testMonthEndAndSavedSnapshotsSurviveRelaunch() {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(args)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.capital, in: app)
        let monthEnd = app.shellElement("native.capital.snapshot.monthEnd")
        lifeReveal(monthEnd, in: app)
        XCTAssertTrue(monthEnd.waitForExistence(timeout: shellTimeout), "Capital saves the last month end.")
        let save = revealRootMoreItem("native.capital.snapshot.save", in: app)
        save.tap()
        let saved = app.shellElement("native.capital.snapshot.saved")
        lifeReveal(saved, in: app)
        XCTAssertTrue(saved.waitForExistence(timeout: shellTimeout), "The person saves a snapshot.")
        lifeRetain("Capital snapshots", in: app)

        app.terminate(); app.launchArguments = args; app.launch()
        selectShellRoot(.capital, in: app)
        lifeReveal(saved, in: app)
        XCTAssertTrue(saved.waitForExistence(timeout: shellTimeout), "The saved snapshot stays.")
        XCTAssertTrue(monthEnd.exists, "The month end snapshot stays.")
        let all = app.buttons["native.capital.snapshots.all"]
        lifeReveal(all, in: app)
        XCTAssertTrue(all.isHittable, "Capital shows three snapshots and a row that opens all of them.")
        all.tap()
        XCTAssertTrue(app.navigationBars["Snapshots"].waitForExistence(timeout: shellTimeout))
        let dates = ["Aug 31", "Jul 31", "Jun 30", "May 31", "Apr 30", "Mar 31"]
        let rows = app.descendants(matching: .any).matching(identifier: "native.capital.snapshot.monthEnd")
        let oldest = rows.matching(NSPredicate(format: "label CONTAINS %@", "Mar 31")).firstMatch
        lifeReveal(oldest, in: app)
        let labels = rows.allElementsBoundByIndex.map { $0.label }
        XCTAssertEqual(labels.count, dates.count, "One snapshot for each month from March to August.")
        for (label, date) in zip(labels, dates) {
            XCTAssertTrue(label.contains(date), "Expected \(date) in \(label)")
        }
    }
}
