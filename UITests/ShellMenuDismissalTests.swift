import XCTest

@MainActor
final class ShellMenuDismissalTests: XCTestCase {
    func testMoreMenuClosesWithoutOpeningAnythingOnEveryRoot() async {
        await assertDismissalOnEveryRoot(ShellLaunch.english)
    }

    func testMoreMenuClosesWithoutOpeningAnythingOnEveryRootAtTheLargestTextSize() async {
        await assertDismissalOnEveryRoot(ShellLaunch.english + ShellLaunch.largestText)
    }

    func testAbsentMoreItemEndsAtTheMenuEndWithoutChoosingARow() async {
        for (arguments, root) in [
            (ShellLaunch.english, ShellRoot.analytics), (ShellLaunch.english + ShellLaunch.largestText, .planning),
        ] {
            let app = await launchAcceptedShell(arguments)
            selectShellRoot(root, in: app)
            XCTAssertFalse(
                rootMoreItemExists("native.absent", root: root, in: app),
                "An absent More item must not be found on \(root).")
            XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Looking for an absent item must keep \(root).")
            let amounts = openShellMoreMenu(root: root, in: app)
            XCTAssertEqual(
                amounts.label, "Hide amounts", "Looking for an absent item must choose no row on \(root).")
            dismissShellMenu(amounts, root: root, in: app)
            app.terminate()
        }
    }

    private func assertDismissalOnEveryRoot(_ arguments: [String]) async {
        let app = await launchAcceptedShell(arguments)
        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            let item = openShellMoreMenu(root: root, in: app)
            dismissShellMenu(item, root: root, in: app)
            XCTAssertTrue(
                rootMoreItemExists("shell.more.amounts", root: root, in: app),
                "The root More menu must open and close again on \(root).")
        }
    }
}
