import XCTest

/// The Capital screens of noncash positions, holdings, corporate actions and the portfolio review pass the
/// enforced VoiceOver audit in Russian at the largest text size. The same test runs on iPad.
@MainActor
final class NativeCapitalAccessibilityTests: XCTestCase {
    private let russianLargest = ShellLaunch.russian + ShellLaunch.largestText

    func testNoncashScreensPassTheAuditInRussianAtTheLargestTextSize() async throws {
        let store = ["-native-test-store", UUID().uuidString]
        let app = launchShell(ShellLaunch.english + store)
        await createCashAndAsset(in: app)
        app.terminate(); app.launchArguments = russianLargest + store; app.launch()
        selectShellRoot(.capital, in: app)
        try audit("Capital", in: app)

        let noncash = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.noncash.row."))
            .firstMatch
        lifeReveal(noncash, in: app); noncash.tap()
        XCTAssertTrue(app.shellElement("native.noncash.value").waitForExistence(timeout: shellTimeout))
        try audit("Noncash detail", in: app)
        app.navigationBars.buttons.firstMatch.tap()

        let create = app.buttons["native.noncash.new.asset"]
        lifeReveal(create, in: app); create.tap()
        XCTAssertTrue(app.textFields["native.noncash.name"].waitForExistence(timeout: shellTimeout))
        try audit("Noncash form", in: app)
    }

    func testHoldingActionAndPortfolioScreensPassTheAuditInRussianAtTheLargestTextSize() async throws {
        let app = launchShell(russianLargest + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.capital, in: app)
        let holding = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
            .firstMatch
        lifeReveal(holding, in: app); holding.tap()
        XCTAssertTrue(app.shellElement("native.investment.currentQuantity").waitForExistence(timeout: shellTimeout))
        try audit("Holding detail", in: app)
        let split = app.buttons["native.investment.action.split"]
        lifeReveal(split, in: app); lifeTap(split, in: app)
        XCTAssertTrue(app.textFields["native.investment.action.numerator"].waitForExistence(timeout: shellTimeout))
        try audit("Split form", in: app)
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        let portfolio = app.buttons["native.portfolio.open"]
        lifeReveal(portfolio, in: app); portfolio.tap()
        XCTAssertTrue(
            app.descendants(matching: .any).matching(
                NSPredicate(format: "identifier BEGINSWITH %@", "native.portfolio.")
            )
            .firstMatch.waitForExistence(timeout: shellTimeout))
        try audit("Portfolio review", in: app)
    }

    private func createCashAndAsset(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); account.tap()
        let opening = app.textFields["native.setup.opening"]; account.typeText("Cash"); opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }; opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); guard ready else { return }; save.tap()
        shellTabButton(.capital, in: app).tap()
        let create = app.buttons["native.noncash.new.asset"]
        lifeReveal(create, in: app); create.tap()
        lifeType("Car", into: app.textFields["native.noncash.name"], in: app, inSheet: true)
        lifeType("1000", into: app.textFields["native.noncash.value.input"], in: app, inSheet: true)
        let currency = app.shellElement("native.noncash.currency")
        lifeReveal(currency, in: app, inSheet: true)
        currency.tap(); app.buttons["EUR"].firstMatch.tap()
        lifeType("Dealer quote", into: app.textFields["native.noncash.source"], in: app, inSheet: true)
        lifeTap(app.buttons["native.noncash.review"], in: app, inSheet: true)
        let confirm = app.buttons["native.noncash.save"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        lifeTap(confirm, in: app, inSheet: true)
        XCTAssertTrue(app.shellElement("native.noncash.saved").waitForExistence(timeout: shellTimeout))
        lifeTap(app.buttons["native.noncash.done"], in: app, inSheet: true)
    }

    /// Runs the enforced audit types and keeps each issue and the screen as evidence.
    private func audit(_ name: String, in app: XCUIApplication) throws {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name; screen.lifetime = .keepAlways; add(screen)
        try app.performAccessibilityAudit(for: ShellAccessibilityTests.enforced) { issue in
            let record = XCTAttachment(
                string: "\(name): \(issue.compactDescription) | \(issue.detailedDescription) | "
                    + "label=\(issue.element?.label ?? "nil") id=\(issue.element?.identifier ?? "nil") "
                    + "type=\(issue.element?.elementType.rawValue ?? 0) frame=\(issue.element?.frame ?? .zero)")
            record.name = name + " audit issue"; record.lifetime = .keepAlways; self.add(record)
            return false
        }
    }
}
