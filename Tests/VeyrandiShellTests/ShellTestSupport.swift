import Foundation
import VeyrandiUI

let englishLocale = Locale(identifier: "en_US")

let russianLocale = Locale(identifier: "ru_RU")

@MainActor
func makeShellState() -> ShellState {
    ShellState(space: ShellSpace.personal(locale: .init(identifier: "en_US")), now: Date())
}
