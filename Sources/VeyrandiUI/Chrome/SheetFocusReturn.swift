#if os(iOS)
    import SwiftUI

    /// Gives each root control a separate accessibility focus binding, so hidden stacks cannot compete.
    private struct SheetFocusReturnModifier: ViewModifier {
        let destination: RootDestination
        let sheet: ShellSheet
        @Environment(ShellState.self) private var state
        @AccessibilityFocusState private var isFocused: Bool

        func body(content: Content) -> some View {
            content
                .accessibilityFocused($isFocused)
                .onChange(of: state.sheetFocusReturn) { _, target in
                    isFocused =
                        target == ShellSheetFocusReturn(destination: destination, sheet: sheet)
                        && state.selection == destination && state.sheet == nil
                        && state.path(for: destination).isEmpty
                }
                .onChange(of: state.selection) { _, selection in
                    if selection != destination { isFocused = false }
                }
                .onChange(of: state.path(for: destination)) { _, path in
                    if !path.isEmpty { isFocused = false }
                }
        }
    }

    extension View {
        /// Restores focus to the matching control after its sheet has closed.
        func returnSheetFocus(destination: RootDestination, sheet: ShellSheet) -> some View {
            modifier(SheetFocusReturnModifier(destination: destination, sheet: sheet))
        }
    }
#endif
