import XCTest

@MainActor
final class ShellToolbarTests: XCTestCase {
    private static let englishEmptyTitles = [
        "Overview is not available yet",
        "Transactions are not available yet",
        "Planning is not available yet",
        "Capital is not available yet",
        "Analytics is not available yet",
    ]

    private static let russianEmptyTitles = [
        "Обзор пока недоступен",
        "Операции пока недоступны",
        "Планирование пока недоступно",
        "Капитал пока недоступен",
        "Аналитика пока недоступна",
    ]

    /// The label of the context item of each root: Hide amounts, Search, Hide amounts, Hide amounts, and Ask AI.
    private static let englishContextLabels = ["Hide amounts", "Search", "Hide amounts", "Hide amounts", "Ask AI"]

    /// A digit (`Nd`) or a currency symbol (`Sc`) anywhere in the label, across line breaks.
    private static let figure = NSPredicate(format: "label MATCHES %@", #"(?s).*[\p{Nd}\p{Sc}].*"#)

    func testEveryRootShowsItsEmptyState() {
        let app = launchShell(ShellLaunch.english)

        for (root, title) in zip(ShellRoot.allCases, Self.englishEmptyTitles) {
            showRoot(root, expecting: title, in: app)
            assertNoFigure(in: app)
        }
    }

    func testRootsShowRussianEmptyStates() {
        let app = launchShell(ShellLaunch.russian)

        for (root, title) in zip(ShellRoot.allCases, Self.russianEmptyTitles) {
            showRoot(root, expecting: title, in: app)
        }
    }

    func testEveryRootShowsItsToolbar() {
        let app = launchShell(ShellLaunch.english)

        for (root, label) in zip(ShellRoot.allCases, Self.englishContextLabels) {
            selectShellRoot(root, in: app)
            assertToolbar(of: root, contextLabel: label, in: app)
        }
    }

    func testControlsReachableAtLargestTextSize() {
        let app = launchShell(ShellLaunch.english + ShellLaunch.largestText)

        assertControlsReachable(in: app)
    }

    func testRussianControlsReachableAtLargestTextSize() {
        let app = launchShell(ShellLaunch.russian + ShellLaunch.largestText)

        assertControlsReachable(in: app)
    }

    /// Selects the tab of the root and asserts the title of its empty state. The text is read from `staticTexts`,
    /// because on iOS 26.5 the first element with the identifier of a `ContentUnavailableView` is its image.
    private func showRoot(_ root: ShellRoot, expecting title: String, in app: XCUIApplication) {
        selectShellRoot(root, in: app)

        let text = app.shellText(root.emptyIdentifier)
        XCTAssertTrue(text.waitForExistence(timeout: shellTimeout), "\(root.emptyIdentifier) must exist.")
        XCTAssertEqual(text.label, title, "\(root.emptyIdentifier) must name its section as not available yet.")
    }

    /// Asserts that no static text of the app holds a digit or a currency symbol. One query finds a match. Only a
    /// failure reads the labels, to name them.
    private func assertNoFigure(in app: XCUIApplication) {
        let figures = app.staticTexts.matching(Self.figure)
        if figures.firstMatch.exists {
            let labels = figures.allElementsBoundByIndex.map(\.label)
            XCTFail("No text may hold a digit or a currency symbol: \(labels)")
        }
    }

    /// Asserts the toolbar of the selected root: the avatar, the context item, More, Add, and the space menu.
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

        let more = app.shellElement("shell.toolbar.more")
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout), "More must exist on \(root).")
        XCTAssertEqual(more.label, "More")

        let spaceMenu = app.shellElement("shell.space.menu")
        XCTAssertTrue(spaceMenu.waitForExistence(timeout: shellTimeout), "The space menu must exist on \(root).")
        XCTAssertEqual(spaceMenu.label, "Space: Personal")
        let name = app.staticTexts.matching(NSPredicate(format: "label == %@", "Personal"))
        XCTAssertEqual(name.count, 1, "Exactly one element carries the space name at the large title.")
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
