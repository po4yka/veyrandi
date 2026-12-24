import XCTest

@MainActor
final class NativeHiddenBookTests: XCTestCase {
    private let names = [
        "Everyday", "Savings", "Central Market", "Corner Cafe", "Old Town", "Station Square", "Groceries",
        "Eating out", "Housing", "Music streaming",
    ]

    func testHiddenReportsAndPortfolioShowNoNameAddressCategoryOrTarget() async {
        let app = await launchHiddenBook()
        selectShellRoot(.analytics, in: app)
        open("native.analytics.report.categories", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.categories").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Amounts are hidden"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.analytics.filters"].exists)
        assertNoPrivateText(in: app, page: "Categories")
        app.navigationBars.buttons.firstMatch.tap()

        open("native.analytics.report.places", in: app)
        XCTAssertTrue(app.shellElement("native.places").waitForExistence(timeout: shellTimeout))
        assertNoPrivateText(in: app, page: "Places map")
        XCTAssertFalse(app.buttons["native.places.filters"].exists)
        let pin = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.places.pin.")
        ).firstMatch
        XCTAssertTrue(pin.waitForExistence(timeout: shellTimeout))
        pin.tap()
        XCTAssertTrue(app.shellElement("native.places.card.name").waitForExistence(timeout: shellTimeout))
        assertNoPrivateText(in: app, page: "Place card")
        app.buttons["native.places.toggle"].tap()
        XCTAssertTrue(app.staticTexts["Place"].firstMatch.waitForExistence(timeout: shellTimeout))
        assertNoPrivateText(in: app, page: "Places list")

        selectShellRoot(.planning, in: app)
        open("native.subscription.costs", in: app)
        XCTAssertTrue(app.staticTexts["Planned by subscription"].firstMatch.waitForExistence(timeout: shellTimeout))
        for _ in 0..<6 {
            assertNoPrivateText(in: app, page: "Subscription costs")
            app.swipeUp()
        }

        selectShellRoot(.capital, in: app)
        open("native.portfolio.open", in: app)
        XCTAssertTrue(app.staticTexts["Portfolio value"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.debugDescription.contains("Targets total"), "A target share shows while hidden.")
        XCTAssertFalse(app.buttons["native.portfolio.targets"].exists)
    }

    func testVoiceOverSpeaksNoAmountOrPercentOnTheRoots() async throws {
        let app = await launchHiddenBook()
        let voiceOver = XCUIDevice.shared.voiceOverService
        var spoken: [String] = []
        for root in [ShellRoot.overview, .transactions, .planning, .capital, .analytics] {
            selectShellRoot(root, in: app)
            try voiceOver.enable()
            defer { try? voiceOver.disable() }
            for _ in 0..<30 { spoken.append(try voiceOver.moveForward().utterance) }
            try voiceOver.disable()
        }
        let attachment = XCTAttachment(string: spoken.joined(separator: "\n"))
        attachment.name = "Hidden roots VoiceOver speech"
        attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertTrue(spoken.contains { $0.contains("Amounts are hidden") })
        XCTAssertFalse(spoken.contains { $0.contains("••••") }, "VoiceOver reads the hidden dots.")
        for line in spoken {
            XCTAssertNil(line.range(of: #"[€$£]\s?\d|\d\s?(euro|dollar)|\d\s?%"#, options: .regularExpression), line)
        }
    }

    func testVoiceOverSpeaksNamesWithoutTheirDigits() throws {
        let book = NativeTestBook(currency: "EUR").account("Everyday 407", opening: "500")
            .category("Groceries 518").expense("12.50", category: "Groceries 518")
            .holding("Index fund 629")
        let app = launchPreparedShell(book, ShellLaunch.english)
        hideAmounts(in: app)
        selectShellRoot(.capital, in: app)
        let missing = app.staticTexts["No price: Index fund •••"].firstMatch
        XCTAssertTrue(missing.waitForExistence(timeout: shellTimeout), "Capital names the asset without its digits.")
        selectShellRoot(.transactions, in: app)
        let voiceOver = XCUIDevice.shared.voiceOverService
        try voiceOver.enable()
        defer { try? voiceOver.disable() }
        var line = ""
        for _ in 0..<30 where !line.contains("Groceries") { line = try voiceOver.moveForward().utterance }
        XCTAssertTrue(line.contains("Groceries") && line.contains("Everyday"), "The words of a name stay: \(line)")
        XCTAssertFalse(line.contains("518") || line.contains("407"), "The digits of a name stay private: \(line)")
    }

    private func launchHiddenBook() async -> XCUIApplication {
        let app = launchLifeExample()
        shellTabButton(.overview, in: app).tap()
        hideAmounts(in: app)
        return app
    }

    private func hideAmounts(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: "1")
        app.buttons["shell.sheet.close"].tap()
    }

    private func open(_ identifier: String, in app: XCUIApplication) {
        let link = app.shellElement(identifier)
        lifeReveal(link, in: app)
        XCTAssertTrue(link.exists, identifier)
        link.tap()
    }

    private func assertNoPrivateText(in app: XCUIApplication, page: String) {
        let tree = app.debugDescription
        for name in names {
            XCTAssertFalse(tree.contains(name), "\(page) shows or speaks \(name) while hidden.")
        }
    }
}
