import Foundation
import XCTest

/// Receipt or photo with the system photo picker and on-device text recognition. The Simulator has no document
/// camera, so the library route stands in for it. The test run adds a synthetic receipt to the photo library; the
/// picker lists it first, before the sample photos, which have no text.
extension NativeEntryTests {
    private func openReceipt() async -> XCUIApplication {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccountFixture(named: "Entry source", balance: "500", in: app)
        app.shellElement("shell.toolbar.add").tap()
        let method = app.shellElement("native.entry.capture.receipt")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        return app
    }

    /// The picker runs out of process, so a photo is tapped at its frame.
    private func choosePhoto(
        _ pick: (XCUIElementQuery) -> XCUIElement, in app: XCUIApplication, adjustCrop: Bool = false
    ) {
        let library = app.buttons["native.capture.image.library"]
        XCTAssertTrue(library.waitForExistence(timeout: shellTimeout))
        library.tap()
        let grid = app.images.matching(identifier: "PXGGridLayout-Info")
        XCTAssertTrue(grid.firstMatch.waitForExistence(timeout: shellTimeout), "The photo picker opens.")
        capture(app, name: "Native Receipt photo picker EN")
        pick(grid).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let use = app.buttons["native.capture.image.use"]
        XCTAssertTrue(use.waitForExistence(timeout: shellTimeout), "The chosen photo opens in the crop step.")
        if adjustCrop {
            let controls = app.buttons["Adjust crop"]
            showCoreControl(controls, in: app)
            controls.tap()
            let left = app.steppers["native.capture.image.crop.left"]
            XCTAssertTrue(left.waitForExistence(timeout: shellTimeout), app.debugDescription)
            XCTAssertTrue(left.label.contains("Left edge"))
            if !left.isHittable { showCoreControl(left, in: app) }
            let image = app.shellElement("native.capture.image.crop")
            let original = image.value as? String
            XCTAssertNotNil(original)
            left.buttons["native.capture.image.crop.left-Increment"].tap()
            XCTAssertNotEqual(image.value as? String, original)
            left.buttons["native.capture.image.crop.left-Decrement"].tap()
            XCTAssertEqual(image.value as? String, original)
        }
        capture(app, name: "Native Receipt crop EN")
        use.tap()
    }

    func testAPhotoWithoutTextSaysSoAndAnotherPhotoCanBeChosen() async {
        let app = await openReceipt()
        choosePhoto({ $0.element(boundBy: $0.count - 1) }, in: app)
        let failure = app.shellElement("native.capture.failure")
        XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(failure.label, "No text was found. Try another image or file, or use the form.")
        capture(app, name: "Native Receipt no text EN")
        app.buttons["native.capture.image.retake"].tap()
        XCTAssertTrue(app.buttons["native.capture.image.library"].waitForExistence(timeout: shellTimeout))
    }

    func testAReceiptPhotoIsReadOnThisIPhoneAndItsImageIsKeptWhenAsked() async {
        let app = await openReceipt()
        choosePhoto({ $0.firstMatch }, in: app, adjustCrop: true)
        let summary = app.shellElement("native.capture.summary")
        XCTAssertTrue(
            summary.waitForExistence(timeout: shellTimeout),
            "The receipt text becomes a draft. The run needs the synthetic receipt in the photo library first.")
        XCTAssertTrue(summary.label.contains("24.00"), summary.label)
        let keep = app.buttons["native.capture.keepImage"]
        XCTAssertTrue(keep.exists, "The image can be kept with the record.")
        XCTAssertEqual(keep.value as? String, "Off", "The image is not kept unless the person asks.")
        XCTAssertTrue(keep.isEnabled && keep.isHittable, "Keep image must be operable.")
        keep.tap()
        XCTAssertTrue(waitForShell(keep, property: "value", equals: "On"), "Keep image must turn on after one tap.")
        capture(app, name: "Native Receipt review EN")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 1 record"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.capture.imageNotKept").exists, "The image was kept.")
        app.buttons["native.capture.done"].tap()
        app.shellRootControl(.transactions).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        // The receipt has a fixed date, and Transactions shows one month. The period row ends at the month of the
        // earliest record, which is the receipt.
        XCTAssertTrue(app.buttons["native.transactions.month"].waitForExistence(timeout: shellTimeout))
        for index in 0..<24 where !row.exists {
            guard movePeriod("native.transactions.month", .earlier(fromIndex: index), in: app) else { break }
        }
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        let attachment = app.buttons["native.attachment.row"]
        XCTAssertTrue(attachment.waitForExistence(timeout: shellTimeout), "The record keeps the receipt image.")
        capture(app, name: "Native Receipt record with image EN")
    }
}
