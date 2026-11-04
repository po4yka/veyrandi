import XCTest

/// The sheets and dialogs that a Section in a trip or a transaction presents stay open until the person closes them.
/// An example book.
@MainActor
final class NativeSectionSheetTests: XCTestCase {
    func testTripConverterStaysOpen() async {
        let app = await trip()
        tap(app.buttons["native.overview.trip.converter"], in: app)
        stays(app.shellElement("native.converter"))
    }

    func testSettleUpStaysOpen() async {
        let app = await trip()
        tap(app.shellElement("native.overview.trip.people"), in: app)
        for name in ["Ana", "Ben"] {
            let field = app.textFields["native.overview.trip.memberName"]
            XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
            field.tap(); field.typeText(name)
            app.buttons["native.overview.trip.addMember"].tap()
        }
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        tap(app.buttons["native.overview.trip.settleUp"], in: app)
        stays(app.buttons["native.overview.trip.settleUp.confirm"])
    }

    func testAddDocumentStaysOpen() async {
        let app = await transaction()
        tap(app.buttons["native.attachment.addDocument"], in: app)
        let browser = app.descendants(matching: .any).matching(
            NSPredicate(format: "label IN %@", ["Browse", "Recents", "Cancel"])
        ).firstMatch
        stays(browser)
        retain("Document picker", in: app)
    }

    func testAttachmentViewerAndRemoveDialogStayOpen() async {
        let app = await transaction()
        tap(app.buttons["native.attachment.addPhoto"], in: app)
        let photo = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        stays(photo)
        retain("Photo picker", in: app)
        photo.tap()
        let row = app.buttons["native.attachment.row"]
        tap(row, in: app)
        let viewer = app.navigationBars["Photo"]
        stays(viewer)
        retain("Attachment viewer", in: app)
        viewer.buttons.firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.swipeLeft()
        app.buttons["Remove"].firstMatch.tap()
        let confirm = app.buttons["Remove attachment"]
        stays(confirm)
        retain("Remove dialog", in: app)
        confirm.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: shellTimeout), "The answer removes the attachment.")
    }

    private func trip() async -> XCUIApplication {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        let card = app.buttons["native.overview.trip.card"]
        revealNativeOverview(card, in: app)
        card.tap()
        XCTAssertTrue(app.shellElement("native.overview.trip.detail").waitForExistence(timeout: shellTimeout))
        return app
    }

    private func transaction() async -> XCUIApplication {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.transactions, in: app)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction.")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
        XCTAssertTrue(app.shellElement("native.transaction.detail").waitForExistence(timeout: shellTimeout))
        return app
    }

    private func tap(_ element: XCUIElement, in app: XCUIApplication) {
        reveal(element, in: app)
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), element.description)
        element.tap()
    }

    /// The element appears and is still there two seconds later: a sheet that closes itself does so at once.
    private func stays(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), file: file, line: line)
        XCTAssertFalse(element.waitForNonExistence(timeout: 2), "The sheet closed itself.", file: file, line: line)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        let lower = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.6))
        let upper = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.35))
        for step in 0..<48 {
            if element.exists, element.isHittable { return }
            if step < 24 {
                lower.press(forDuration: 0.05, thenDragTo: upper)
            } else {
                upper.press(forDuration: 0.05, thenDragTo: lower)
            }
        }
    }

    private func retain(_ name: String, in app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
