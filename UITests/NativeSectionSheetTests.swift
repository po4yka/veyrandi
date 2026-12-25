import XCTest

@MainActor
final class NativeSectionSheetTests: XCTestCase {
    func testSwappingCurrenciesClearsTheOneCalculationRate() async {
        let app = await trip()
        tap(app.buttons["native.overview.trip.converter"], in: app)
        let rate = app.textFields["native.converter.rate"]
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout))
        rate.tap()
        rate.typeText("2")
        let amount = app.textFields["native.converter.amount"]
        amount.tap()
        amount.typeText("8")
        let manual = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "Rate entered for this calculation")
        ).firstMatch
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        app.buttons["native.converter.swap"].tap()
        XCTAssertTrue(manual.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "8")
        XCTAssertTrue(
            app.staticTexts["Currency pair changed. The manual rate was cleared."].waitForExistence(
                timeout: shellTimeout))
    }

    func testHiddenConverterConcealsResultAndLifeTime() async {
        let app = await trip(unit: "money", hidden: true)
        tap(app.buttons["native.overview.trip.converter"], in: app)
        let rate = app.textFields["native.converter.rate"]
        XCTAssertTrue(rate.waitForExistence(timeout: shellTimeout))
        rate.tap()
        rate.typeText("2")
        let amount = app.textFields["native.converter.amount"]
        amount.tap()
        amount.typeText("120")
        let result = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "Rate entered for this calculation")
        ).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(result.label.contains("Amounts are hidden"))
        XCTAssertFalse(result.label.contains("240"))
        XCTAssertFalse(app.shellElement("native.converter.lifeTime").exists)
        XCTAssertFalse(app.shellElement("native.converter.result").exists)
    }

    func testTripConverterStaysOpen() async {
        let app = await trip()
        tap(app.buttons["native.overview.trip.converter"], in: app)
        stays(app.shellElement("native.converter"))
    }

    func testConverterStatesTheLifeTimeInTheMoneyUnit() async {
        let app = await trip(unit: "money")
        tap(app.buttons["native.overview.trip.converter"], in: app)
        let amount = app.textFields["native.converter.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        amount.typeText("120")
        let time = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "6 hours")).firstMatch
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout), "120 euros at 20 an hour is 6 hours.")
        retain("Converter, money unit", in: app)
    }

    func testSettleUpStaysOpen() async {
        let app = await trip()
        addMembers(in: app)
        tap(app.buttons["native.overview.trip.settleUp"], in: app)
        stays(app.buttons["native.overview.trip.settleUp.confirm"])
    }

    func testTripBalancesFollowTheDisplayUnitAndHide() async {
        let lifeTime = NSPredicate(format: "label MATCHES %@", ".*[0-9] (minutes?|hours?|work days?).*")
        var app = await trip(unit: "time")
        addMembers(in: app)
        var net = app.staticTexts["native.overview.trip.net.0"]
        reveal(net, in: app)
        XCTAssertTrue(net.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(lifeTime.evaluate(with: net), net.label)
        XCTAssertFalse(net.label.contains("€") || net.label.contains("euro"), net.label)
        retain("Trip balances, life time", in: app)

        app = await trip(unit: "money")
        addMembers(in: app)
        net = app.staticTexts["native.overview.trip.net.0"]
        reveal(net, in: app)
        XCTAssertTrue(net.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(net.label.contains("€") || net.label.contains("euro"), net.label)
        XCTAssertFalse(lifeTime.evaluate(with: net), net.label)

        app = await trip(unit: "time", hidden: true)
        addMembers(in: app)
        let hidden = app.staticTexts["Amounts are hidden"]
        reveal(hidden, in: app)
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.staticTexts["native.overview.trip.net.0"].exists)
        retain("Trip balances, hidden", in: app)
    }

    private func addMembers(in app: XCUIApplication) {
        tap(app.shellElement("native.overview.trip.people"), in: app)
        for name in ["Ana", "Ben"] {
            let field = app.textFields["native.overview.trip.memberName"]
            XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
            field.tap(); field.typeText(name)
            app.buttons["native.overview.trip.addMember"].tap()
        }
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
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

    private func trip(unit: String? = nil, hidden: Bool = false) async -> XCUIApplication {
        let rate = unit == nil ? [] : ["-native-test-pay-rate", "20", "EUR"]
        let app = launchShell(
            ShellLaunch.english + ShellLaunch.fullOverview
                + ["-native-test-store", UUID().uuidString, "-native-test-demo"] + rate)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        if let unit {
            let control = app.buttons["shell.unitSwitch.\(unit)"]
            XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
            control.tap()
            XCTAssertTrue(control.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        }
        if hidden {
            let amounts = revealRootMoreItem("shell.more.amounts", in: app)
            XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
            amounts.tap()
        }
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

    private func stays(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), file: file, line: line)
        XCTAssertFalse(element.waitForNonExistence(timeout: 2), "The sheet closed itself.", file: file, line: line)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        let lower = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.6))
        let upper = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.35))
        for step in 0..<48 {
            if isClearOfBars(element, in: app) { return }
            let isAbove = element.exists && element.frame.midY < app.windows.firstMatch.frame.midY
            if isAbove || (!element.exists && step >= 24) {
                upper.press(forDuration: 0.05, thenDragTo: lower)
            } else {
                lower.press(forDuration: 0.05, thenDragTo: upper)
            }
        }
    }

    private func isClearOfBars(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        guard element.exists, element.isHittable else { return false }
        let frame = element.frame
        return ![app.navigationBars.firstMatch, app.tabBars.firstMatch].contains {
            $0.exists && $0.frame.intersects(frame)
        }
    }

    private func retain(_ name: String, in app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
