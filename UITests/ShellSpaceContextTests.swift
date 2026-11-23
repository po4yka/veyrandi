import UIKit
import XCTest

/// Exercises the real example ledger through the native root scroll containers: the period row below the large
/// title, the collapsed subtitle, and the avatar that leaves the bar and returns.
@MainActor
final class ShellSpaceContextTests: XCTestCase {
    func testOverviewCollapsedSubtitleIsThePeriodAndTheAvatarReturns() async {
        let app = launchExample()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        await assertContextRoundTrip(root: .overview, scroll: app.scrollViews["native.accounts"], in: app)
    }

    func testTransactionsCollapsedSubtitleIsThePeriodAndTheAvatarReturns() async {
        let app = launchExample()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.transactions, in: app)
        let records = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertTrue(records.firstMatch.waitForExistence(timeout: shellTimeout), "Use the accepted populated ledger.")
        await assertContextRoundTrip(
            root: .transactions, scroll: app.collectionViews["native.transactions.results"], in: app)
    }

    func testPlanningAndCapitalShowNoPeriodSubtitleWhenCollapsed() async {
        let app = launchExample()
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        for root in [ShellRoot.planning, .capital] {
            selectShellRoot(root, in: app)
            let container = app.shellElement(root.containerIdentifier)
            XCTAssertTrue(container.waitForExistence(timeout: shellTimeout), "\(root) must show its content.")
            let bar = app.navigationBars[root.titles[0]]
            XCTAssertTrue(bar.waitForExistence(timeout: shellTimeout))
            let prefixes = ["native.overview.period", "native.transactions.month", "native.analytics.period"]
            let format = prefixes.map { _ in "identifier BEGINSWITH %@" }.joined(separator: " OR ")
            let periodRows = app.buttons.matching(NSPredicate(format: format, argumentArray: prefixes))
            XCTAssertEqual(periodRows.count, 0, "\(root) has no period row.")
            for _ in 0..<4 { container.swipeUp(velocity: .slow) }
            let subtitle = bar.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "2026"))
            XCTAssertEqual(subtitle.count, 0, "The collapsed bar of \(root) must show no period subtitle.")
            XCTAssertEqual(periodRows.count, 0, "\(root) must show no period row after a scroll.")
            for _ in 0..<4 { container.swipeDown(velocity: .slow) }
            let avatar = app.shellElement("shell.toolbar.avatar")
            let returned = await waitForContext { avatar.exists && avatar.isHittable }
            XCTAssertTrue(returned, "The avatar must show at the top of \(root).")
        }
    }

    /// The collapsed bar of Transactions keeps its title, subtitle, context item, More, and Add, and drops the avatar.
    private func assertCollapsedTransactionsBarFits(_ bar: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(bar.staticTexts["Transactions"].exists, "The collapsed bar must keep the title.")
        XCTAssertTrue(bar.staticTexts["September 2026"].exists, "The collapsed bar must show the period subtitle.")
        for (name, identifier) in [
            ("context item", ShellRoot.transactions.contextIdentifier),
            ("More", "shell.toolbar.more"), ("Add", "shell.toolbar.add"),
        ] {
            let control = app.shellElement(identifier)
            XCTAssertTrue(control.exists && control.isHittable, "The \(name) must stay in the collapsed bar.")
        }
        XCTAssertFalse(app.shellElement("shell.toolbar.avatar").isHittable, "The avatar must leave the collapsed bar.")
    }

    private func launchExample() -> XCUIApplication {
        launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
    }

    private func assertContextRoundTrip(root: ShellRoot, scroll: XCUIElement, in app: XCUIApplication) async {
        XCTAssertTrue(scroll.waitForExistence(timeout: shellTimeout))
        let bar = app.navigationBars[root.titles[0]]
        XCTAssertTrue(bar.waitForExistence(timeout: shellTimeout))
        let avatar = app.shellElement("shell.toolbar.avatar")
        let period = app.buttons[root.periodIdentifier ?? ""]
        let ready = await waitForNativeAction(period, in: app)
        XCTAssertTrue(ready)
        XCTAssertFalse(app.shellElement("shell.space.menu").exists, "No space name shows below the large title.")
        let name = period.value as? String ?? ""
        XCTAssertFalse(name.isEmpty, "The selected period must carry its name as the value.")
        let subtitle = bar.staticTexts.matching(NSPredicate(format: "label == %@", name))
        XCTAssertEqual(subtitle.count, 0, "Expanded chrome must not duplicate the period in the bar.")
        XCTAssertTrue(avatar.exists && avatar.isHittable, "The avatar shows at the top of \(root).")
        XCTAssertEqual(bar.staticTexts.matching(NSPredicate(format: "label == %@", "Personal")).count, 0)

        for _ in 0..<8 where period.exists && period.isHittable { scroll.swipeUp(velocity: .slow) }
        XCTAssertFalse(period.exists && period.isHittable, "The period row must leave the viewport on \(root).")
        let collapsed = await waitForContext {
            subtitle.firstMatch.exists && bar.frame.contains(subtitle.firstMatch.frame)
                && !(avatar.exists && avatar.isHittable)
        }
        XCTAssertTrue(collapsed, "The collapsed bar must show the period as its subtitle and no avatar.")
        XCTAssertEqual(subtitle.count, 1)
        XCTAssertEqual(bar.staticTexts.matching(NSPredicate(format: "label == %@", "Personal")).count, 0)
        if root == .transactions { assertCollapsedTransactionsBarFits(bar, in: app) }

        for _ in 0..<12 where !(period.exists && period.isHittable) { scroll.swipeDown(velocity: .slow) }
        let expanded = await waitForContext {
            avatar.exists && avatar.isHittable && !subtitle.firstMatch.exists && period.exists && period.isHittable
        }
        XCTAssertTrue(expanded, "Back at the top, the avatar returns and the subtitle is gone on \(root).")
        await assertAvatarOpensSettings(avatar, in: app)
    }

    private func assertAvatarOpensSettings(_ avatar: XCUIElement, in app: XCUIApplication) async {
        let ready = await waitForNativeAction(avatar, in: app)
        XCTAssertTrue(ready)
        XCTAssertEqual(avatar.label, "Settings · Personal")
        avatar.tap()
        XCTAssertTrue(app.shellElement("native.settings.form").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("shell.settings.amounts").waitForExistence(timeout: shellTimeout))
        closeShellSheet(in: app)
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout), "Focus must return to the avatar.")
    }

    private func waitForContext(_ condition: @escaping @MainActor () -> Bool) async -> Bool {
        let predicate = NSPredicate { _, _ in MainActor.assumeIsolated { condition() } }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        return result == .completed
    }
}
