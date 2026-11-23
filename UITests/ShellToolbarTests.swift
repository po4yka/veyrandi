import XCTest

@MainActor
final class ShellToolbarTests: XCTestCase {
    /// The label of the context item of each root: Hide amounts, Search, Hide amounts, Hide amounts, and Ask AI.
    private static let englishContextLabels = ["Hide amounts", "Search", "Hide amounts", "Hide amounts", "Ask AI"]

    func testEveryRootShowsItsAcceptedContent() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        for root in ShellRoot.allCases { showRoot(root, language: 0, in: app) }
    }

    func testRootsShowRussianAcceptedContent() async {
        let app = await launchAcceptedShell(ShellLaunch.russian)
        for root in ShellRoot.allCases { showRoot(root, language: 1, in: app) }
    }

    func testEveryRootShowsItsToolbar() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        for (root, label) in zip(ShellRoot.allCases, Self.englishContextLabels) {
            selectShellRoot(root, in: app)
            assertToolbar(of: root, contextLabel: label, in: app)
        }
    }

    func testRussianAskAIKeepsAddLabeled() async {
        let app = await launchAcceptedShell(ShellLaunch.russian)
        selectShellRoot(.analytics, in: app)

        let context = shellContextItem(.analytics, in: app)
        XCTAssertTrue(context.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(context.label, "Спросить ИИ", "The orb must keep its name as its label.")
        XCTAssertFalse(context.staticTexts["Спросить ИИ"].exists, "The wide Russian name must not push Add out.")
        let add = app.shellElement("shell.toolbar.add")
        XCTAssertTrue(add.isHittable, "Add must stay in the toolbar.")
        XCTAssertTrue(add.staticTexts["Добавить"].exists, "Add must keep its text label.")
    }

    func testControlsReachableAtLargestTextSize() async {
        let app = await launchAcceptedShell(ShellLaunch.english + ShellLaunch.largestText)

        assertControlsReachable(in: app)
    }

    func testRussianControlsReachableAtLargestTextSize() async {
        let app = await launchAcceptedShell(ShellLaunch.russian + ShellLaunch.largestText)

        assertControlsReachable(in: app)
    }

    /// Checks the actual accepted source, with no invented records or amounts.
    private func showRoot(_ root: ShellRoot, language: Int, in app: XCUIApplication) {
        selectShellRoot(root, in: app)
        XCTAssertTrue(app.navigationBars[root.titles[language]].exists)
        XCTAssertTrue(app.shellElement(root.acceptedContentIdentifier).waitForExistence(timeout: shellTimeout))
        switch root {
        case .overview:
            let period = app.buttons["native.overview.period"]
            XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
            XCTAssertFalse((period.value as? String ?? "").isEmpty, "The selected month must carry its name.")
            XCTAssertFalse(app.buttons["native.overview.previous"].exists, "The period stepper no longer exists.")
            XCTAssertFalse(app.buttons["native.overview.next"].exists, "The period stepper no longer exists.")
        case .capital:
            let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            let account = rows.firstMatch
            if root == .overview { revealNativeOverview(account, in: app) }
            XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(rows.count, 1, "The accepted source has exactly one actual account row.")
            let label = account.label.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            XCTAssertTrue(label.contains("Shell fixture account"))
            XCTAssertTrue(label.contains("EUR"))
            let expected = language == 0 ? "€0.00" : "0,00 €"
            let pattern = #"(?<![\p{Nd}+\-−])"# + NSRegularExpression.escapedPattern(for: expected) + #"(?!\p{Nd})"#
            XCTAssertNotNil(
                label.range(of: pattern, options: .regularExpression),
                "The actual row must retain the full localized zero amount, without matching a larger amount suffix.")
            XCTAssertEqual(label.components(separatedBy: expected).count - 1, 1)
        case .transactions:
            // An empty month names itself, for example "No records in Nov 2026".
            let empty = NSPredicate(format: "label BEGINSWITH %@", language == 0 ? "No records in " : "Нет записей за ")
            XCTAssertTrue(app.staticTexts.matching(empty).firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(
                app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction.")).count, 0)
        case .planning:
            // A book with no budget leaves the Budgets block out, so Planning has no budget row and no empty text.
            XCTAssertTrue(app.shellElement("shell.root.planning").waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(
                app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.")).count, 0)
            XCTAssertFalse(app.shellText("shell.empty.planning").exists)
        case .analytics:
            XCTAssertTrue(
                app.staticTexts[language == 0 ? "No spending in this period" : "В этом периоде расходов нет"]
                    .waitForExistence(timeout: shellTimeout))
        }
    }

    /// Asserts the toolbar of the selected root: the avatar, the context item, More, Add, and, below the title, the
    /// period row.
    private func assertToolbar(of root: ShellRoot, contextLabel: String, in app: XCUIApplication) {
        let add = app.shellElement("shell.toolbar.add")
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout), "Add must exist on \(root).")
        XCTAssertEqual(add.label, "Add")
        XCTAssertTrue(add.staticTexts["Add"].exists, "Add must show its text label on \(root).")

        let avatar = app.shellElement("shell.toolbar.avatar")
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout), "The avatar must exist on \(root).")
        XCTAssertEqual(avatar.label, "Settings · Personal")
        XCTAssertGreaterThanOrEqual(avatar.frame.width, 44, "The avatar must be at least 44 points wide.")
        XCTAssertGreaterThanOrEqual(avatar.frame.height, add.frame.height, "The avatar must be as high as Add.")

        let context = shellContextItem(root, in: app)
        XCTAssertTrue(context.waitForExistence(timeout: shellTimeout), "The context item must exist on \(root).")
        XCTAssertEqual(context.label, contextLabel, "The context item of \(root) must state its action.")
        if root == .analytics {
            XCTAssertTrue(context.staticTexts["Ask AI"].exists, "Ask AI must show its name beside the orb.")
        }

        let more = app.shellElement("shell.toolbar.more")
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout), "More must exist on \(root).")
        XCTAssertEqual(more.label, "More")

        XCTAssertFalse(app.shellElement("shell.space.menu").exists, "No space menu shows on \(root).")
        let name = app.staticTexts.matching(NSPredicate(format: "label == %@", "Personal"))
        XCTAssertEqual(name.count, 0, "No element shows the space name at the large title of \(root).")
        if let periodIdentifier = root.periodIdentifier {
            let period = app.buttons[periodIdentifier]
            XCTAssertTrue(period.waitForExistence(timeout: shellTimeout), "The period row must exist on \(root).")
            XCTAssertEqual(period.label, root == .analytics ? "Period" : "Month")
        } else {
            XCTAssertFalse(app.buttons["native.overview.period"].exists, "\(root) has no period row.")
        }
    }

    /// Asserts that the five tabs, the avatar, the context item, More, and Add can be activated on every root.
    private func assertControlsReachable(in app: XCUIApplication) {
        for root in ShellRoot.allCases {
            let tab = shellTabButton(root, in: app)
            XCTAssertTrue(tab.waitForExistence(timeout: shellTimeout), "The tab of \(root) must exist.")
            XCTAssertTrue(tab.isHittable, "The tab of \(root) must be hittable.")
        }
        for root in ShellRoot.allCases {
            shellTabButton(root, in: app).tap()
            let controls = [
                ("avatar", app.shellElement("shell.toolbar.avatar")),
                ("context item", shellContextItem(root, in: app)),
                ("More", app.shellElement("shell.toolbar.more")),
                ("Add", app.shellElement("shell.toolbar.add")),
            ]
            for (name, control) in controls {
                XCTAssertTrue(control.waitForExistence(timeout: shellTimeout), "The \(name) must exist on \(root).")
                XCTAssertTrue(control.isHittable, "The \(name) must be hittable on \(root).")
            }
        }
    }
}
