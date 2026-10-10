/// The root and toolbar control that receive accessibility focus after a sheet closes.
struct ShellSheetFocusReturn: Equatable, Sendable {
    let destination: RootDestination
    let sheet: ShellSheet
}
