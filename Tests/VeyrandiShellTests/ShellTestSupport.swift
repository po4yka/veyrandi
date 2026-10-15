import Foundation
import VeyrandiUI

/// The English locale that the shell tests use.
let englishLocale = Locale(identifier: "en_US")

/// The Russian locale that the shell tests use.
let russianLocale = Locale(identifier: "ru_RU")

/// A fresh shell state with a synthetic space. Each test makes its own state.
@MainActor
func makeShellState() -> ShellState {
    ShellState(space: ShellSpace.personal(locale: .init(identifier: "en_US")))
}
