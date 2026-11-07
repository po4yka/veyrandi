import XCTest

/// Hidden mode on the populated example book: what the screen shows and what VoiceOver reads. Each page keeps its
/// neutral labels: a typed name can hold an amount, and a place or a category tells where the money went.
@MainActor
final class NativeHiddenBookTests: XCTestCase {
    /// The example book holds these names. No hidden page below may show or speak them.
    private let names = [
        "Everyday", "Savings", "Central Market", "Corner Cafe", "Old Town", "Station Square", "Groceries",
        "Eating out", "Housing", "Music streaming",
    ]

    func testCategoriesReportHidesTheAccountName() async {
        let app = await launchHiddenBook()
        selectShellRoot(.analytics, in: app)
        open("native.analytics.report.categories", in: app)
        XCTAssertTrue(app.shellElement("native.analytics.categories").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Amounts are hidden"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.analytics.filters"].exists)
        assertNoPrivateText(in: app, page: "Categories")
    }

    func testPlacesShowNoNameAddressOrCategory() async {
        let app = await launchHiddenBook()
        selectShellRoot(.analytics, in: app)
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
    }

    func testSubscriptionCostsHideTheSubscriptionName() async {
        let app = await launchHiddenBook()
        selectShellRoot(.planning, in: app)
        open("native.subscription.costs", in: app)
        XCTAssertTrue(app.staticTexts["Planned by subscription"].firstMatch.waitForExistence(timeout: shellTimeout))
        for _ in 0..<6 {
            assertNoPrivateText(in: app, page: "Subscription costs")
            app.swipeUp()
        }
    }

    func testPortfolioReviewHidesTheTargetShare() async {
        let app = await launchHiddenBook()
        selectShellRoot(.capital, in: app)
        open("native.portfolio.open", in: app)
        XCTAssertTrue(app.staticTexts["Portfolio value"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.debugDescription.contains("Targets total"), "A target share shows while hidden.")
        XCTAssertFalse(app.buttons["native.portfolio.targets"].exists)
    }

    func testVoiceOverSpeaksNoAmountOrNameOnTheRoots() async throws {
        guard #available(iOS 27, *) else { return }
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
            for name in names { XCTAssertFalse(line.contains(name), line) }
        }
    }

    private func launchHiddenBook() async -> XCUIApplication {
        let app = launchLifeExample()
        shellTabButton(.overview, in: app).tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: "1")
        app.buttons["shell.sheet.close"].tap()
        return app
    }

    private func open(_ identifier: String, in app: XCUIApplication) {
        let link = app.shellElement(identifier)
        lifeReveal(link, in: app)
        XCTAssertTrue(link.exists, identifier)
        link.tap()
    }

    /// Reads the labels and values of the whole accessibility tree, which is also what VoiceOver reads.
    private func assertNoPrivateText(in app: XCUIApplication, page: String) {
        let tree = app.debugDescription
        for name in names {
            XCTAssertFalse(tree.contains(name), "\(page) shows or speaks \(name) while hidden.")
        }
    }
}
