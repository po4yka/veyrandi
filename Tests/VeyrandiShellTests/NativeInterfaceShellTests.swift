import Foundation
import Testing
import VeyrandiUI

@MainActor
struct NativeInterfaceShellTests {
    @Test func languageRefreshPreservesNavigationAndPrivacy() {
        let shell = ShellState(space: .personal(locale: Locale(identifier: "en_US")), now: Date())
        let route = ShellRoute.accountUnit(root: .transactions, spaceID: UUID(), unitID: UUID())
        shell.open(route)
        shell.present(.settings, from: "shell.toolbar.avatar")
        shell.setAmountsHidden(true)
        shell.refreshSpace(locale: Locale(identifier: "ru_RU"))
        #expect(shell.space == .personal(locale: Locale(identifier: "ru_RU")))
        #expect(shell.selection == .transactions)
        #expect(shell.path(for: .transactions) == [route])
        #expect(shell.sheet == .settings)
        #expect(shell.amountsHidden)
    }
}
