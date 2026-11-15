import XCTest

/// Capital saves the last month end by itself, and the person can save a snapshot at any time. Both stay after a
/// relaunch.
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
        XCTAssertEqual(
            app.descendants(matching: .any).matching(identifier: "native.capital.snapshot.monthEnd").count, 6,
            "Each of the six month ends of the example book, March to August, has one automatic snapshot.")
    }
}
