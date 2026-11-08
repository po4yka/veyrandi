import XCTest

/// A holding and a goal take one optional photo. It stays after a relaunch and can be removed.
@MainActor
final class NativeOwnerImageUITests: XCTestCase {
    func testHoldingAndGoalImagesSurviveRelaunchAndCanBeRemoved() {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(args)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openHolding(in: app)
        addPhoto(in: app)
        lifeRetain("Holding image", in: app)
        openGoal(in: app)
        addPhoto(in: app)
        lifeRetain("Goal image", in: app)

        app.terminate(); app.launchArguments = args; app.launch()
        openHolding(in: app)
        let image = app.images["native.owner.image"]
        lifeReveal(image, in: app)
        XCTAssertTrue(image.waitForExistence(timeout: shellTimeout), "The holding image survives relaunch.")
        let remove = app.buttons["native.owner.image.remove"]
        lifeReveal(remove, in: app); remove.tap()
        XCTAssertTrue(
            app.buttons["native.owner.image.add"].waitForExistence(timeout: shellTimeout)
                && !app.images["native.owner.image"].exists, "The image is removed.")
        openGoal(in: app)
        lifeReveal(image, in: app)
        XCTAssertTrue(image.waitForExistence(timeout: shellTimeout), "The goal image survives relaunch.")
    }

    private func openHolding(in app: XCUIApplication) {
        selectShellRoot(.capital, in: app)
        let holding = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(holding, in: app); holding.tap()
        XCTAssertTrue(app.shellElement("native.investment.currentQuantity").waitForExistence(timeout: shellTimeout))
    }

    private func openGoal(in app: XCUIApplication) {
        selectShellRoot(.planning, in: app)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row.")).firstMatch
        lifeReveal(row, in: app); lifeTap(row, in: app)
        XCTAssertTrue(app.descendants(matching: .any)["native.goal.detail"].waitForExistence(timeout: shellTimeout))
    }

    private func addPhoto(in app: XCUIApplication) {
        let add = app.buttons["native.owner.image.add"]
        lifeReveal(add, in: app); add.tap()
        let photo = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: shellTimeout), "The photo picker opens.")
        XCTAssertFalse(photo.waitForNonExistence(timeout: 2), "The photo picker stays open.")
        lifeRetain("Photo picker", in: app)
        // The picker runs out of process, so the photo is tapped at its frame.
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let image = app.images["native.owner.image"]
        lifeReveal(image, in: app)
        XCTAssertTrue(image.waitForExistence(timeout: shellTimeout), "The chosen photo shows.")
    }
}
