import XCTest

@MainActor
final class ShellMenuDismissalTests: XCTestCase {
    func testMoreMenuClosesWithoutOpeningAnythingOnEveryRoot() async {
        await assertDismissalOnEveryRoot(ShellLaunch.english)
    }

    func testMoreMenuClosesWithoutOpeningAnythingOnEveryRootAtTheLargestTextSize() async {
        await assertDismissalOnEveryRoot(ShellLaunch.english + ShellLaunch.largestText)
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
