import Foundation
import XCTest

@MainActor
final class NativeExportScopeTests: XCTestCase {
    func testChooserNamesTheImportBookBeforePickingAFile() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.add", in: app)
        let entry = app.buttons["native.entry.import"]
        showCoreControl(entry, in: app)
        XCTAssertTrue(entry.isHittable)
        let label = entry.label
        XCTAssertTrue(label.contains("Import into Example book"), label)
        entry.tap()
        let destination = app.staticTexts["native.import.destination"]
        XCTAssertTrue(destination.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(destination.label, "Import into Example book")
        XCTAssertTrue(label.contains(destination.label))
        XCTAssertTrue(app.buttons["native.import.choose"].isEnabled)
        app.buttons["native.import.close"].tap()
        XCTAssertTrue(destination.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(entry.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(entry.label, label)
    }

    func testDeselectingAllBooksKeepsScopeSelectionAvailableWithoutDelivery() async {
        let store = UUID().uuidString, args = ShellLaunch.english + ["-native-test-store", store]
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Export scope account", opening: "500"), store: store,
            ShellLaunch.english)
        assertAcceptedOpening(in: app, phase: "After accepted setup")
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let data = app.buttons["native.settings.data"]
        for _ in 0..<8 { guard !data.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(data.isHittable)
        data.tap()
        XCTAssertTrue(app.buttons["native.settings.import"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.data.restore.open"].exists)
        let scope = app.switches.firstMatch
        XCTAssertTrue(scope.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(scope.label, "Personal")
        XCTAssertTrue(app.buttons["native.settings.import"].label.contains("Import into Personal"))
        XCTAssertEqual(scope.value as? String, "1")
        XCTAssertFalse(app.shellElement("native.data.export.pending").exists)
        setShellSwitch(scope, to: "0")
        XCTAssertTrue(waitForShell(scope, property: "value", equals: "0"))
        XCTAssertTrue(scope.isEnabled, "An empty export scope must allow another selection.")
        for identifier in ["native.data.backup.new", "native.data.json.new", "native.data.csv.new"] {
            XCTAssertFalse(app.buttons[identifier].isEnabled)
        }
        let empty = XCTAttachment(screenshot: app.screenshot())
        empty.name = "Empty original export scope remains selectable"
        empty.lifetime = .keepAlways; add(empty)
        guard scope.isEnabled else { return }
        setShellSwitch(scope, to: "1")
        XCTAssertTrue(waitForShell(scope, property: "value", equals: "1"))
        XCTAssertTrue(app.buttons["native.data.backup.new"].isEnabled)
        XCTAssertEqual(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.data.export.resume.")).count,
            0, "Selection changes must not create a pending original file.")
        app.terminate(); app.launchArguments = args; app.launch()
        assertAcceptedOpening(in: app, phase: "After original store relaunch")
    }

    private func assertAcceptedOpening(in app: XCUIApplication, phase: String) {
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        let row = rows.firstMatch
        revealNativeOverview(row, in: app)
        let identity = XCTAttachment(string: row.debugDescription)
        identity.name = "Export original account identity · " + phase
        identity.lifetime = .keepAlways; add(identity)
        let pixels = XCTAttachment(screenshot: app.screenshot())
        pixels.name = "Export original account and opening · " + phase
        pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue(row.label.contains("Export scope account"))
        XCTAssertTrue(row.label.contains("EUR"))
        let amount = #"(?<![\p{L}\p{N}\p{Sc}.,+−-])€500\.00(?![\p{L}\p{N}\p{Sc}.,+−-])"#
        XCTAssertNotNil(
            row.label.range(of: amount, options: .regularExpression),
            "The accepted positive EUR500 opening balance must survive export selection.")
        XCTAssertTrue(row.staticTexts["€500.00"].waitForExistence(timeout: shellTimeout))
    }
}
