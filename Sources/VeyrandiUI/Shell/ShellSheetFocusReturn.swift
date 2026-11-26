import Foundation

struct ShellSheetFocusReturn: Hashable, Sendable {
    let id = UUID()
    let destination: RootDestination
    let sheet: ShellSheet
    let route: ShellRoute?
    let origin: String
}
