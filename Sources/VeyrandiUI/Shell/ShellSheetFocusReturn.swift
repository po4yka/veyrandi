import Foundation

/// The control that receives accessibility focus after a sheet closes: the destination and the top route at the
/// time of presentation, the sheet, and the accessibility identifier of the presenting control.
struct ShellSheetFocusReturn: Hashable, Sendable {
    let id = UUID()
    let destination: RootDestination
    let sheet: ShellSheet
    let route: ShellRoute?
    let origin: String
}
