import XCTest

@MainActor
final class NativeOwnedItemTests: XCTestCase {
    private func open(_ app: XCUIApplication) {
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
    }

    private func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        open(app)
    }

    private func tapListed(_ element: XCUIElement, in app: XCUIApplication) {
        lifeReveal(element, in: app)
        lifeTap(element, in: app)
    }

    private func coveredDay(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@", "Last covered day")
        ).firstMatch
    }

    func testOwnedItemWarrantyAndPhotoSurviveRelaunch() {
        let app = launchLifeExample()
        open(app)
        tapListed(app.buttons["native.life.new.item"], in: app)
        lifeType("Synthetic kettle", into: app.textFields["native.life.item.name"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.item.save"], in: app, inSheet: true)
        tapListed(lifeRow("native.life.item.row.", containing: "Synthetic kettle", in: app), in: app)

        tapListed(app.buttons["native.life.item.warranty.edit"], in: app)
        lifeType("Store terms", into: app.textFields["native.life.warranty.conditions"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.warranty.save"], in: app, inSheet: true)
        let status = app.shellElement("native.life.item.warranty.status")
        lifeReveal(status, in: app)
        lifeWaitLabel(status, contains: "days left", "A stated end must show the days left.")
        let end = coveredDay(in: app)
        lifeReveal(end, in: app)
        XCTAssertTrue(end.waitForExistence(timeout: shellTimeout), "The warranty must show its last covered day.")
        let endLabel = end.label

        tapListed(app.buttons["native.attachment.addPhoto"], in: app)
        let photo = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: shellTimeout), "The photo picker must offer a photo.")
        photo.tap()
        let row = app.buttons["native.attachment.row"]
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "The item must list the added photo.")
        lifeRetain("Owned item with a photo", in: app)

        relaunch(app)
        tapListed(lifeRow("native.life.item.row.", containing: "Synthetic kettle", in: app), in: app)
        let kept = coveredDay(in: app)
        lifeReveal(kept, in: app)
        XCTAssertTrue(kept.waitForExistence(timeout: shellTimeout), "The warranty date must stay.")
        XCTAssertEqual(kept.label, endLabel, "The warranty date must not change.")
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "The photo must stay with the item.")

        app.swipeUp()
        row.swipeLeft()
        app.buttons["Remove"].firstMatch.tap()
        let confirm = app.buttons["Remove attachment"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: shellTimeout), "The answer removes the photo.")
    }
}
