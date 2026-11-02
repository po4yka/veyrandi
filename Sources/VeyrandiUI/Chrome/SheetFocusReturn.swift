#if os(iOS)
    import SwiftUI

    /// Gives each presenting control a separate accessibility focus binding. Only the control whose identifier
    /// presented the sheet, on the page that is still on top, claims the focus request.
    private struct SheetFocusReturnModifier: ViewModifier {
        let destination: RootDestination
        let origin: String
        @Environment(ShellState.self) private var state
        @AccessibilityFocusState private var isFocused: Bool

        func body(content: Content) -> some View {
            content
                .accessibilityFocused($isFocused)
                .onChange(of: state.sheetFocusReturn, initial: true) { _, target in
                    guard let target else { return }
                    guard
                        state.claimSheetFocusReturn(
                            target, destination: destination, route: state.path(for: destination).last, origin: origin)
                    else { return }
                    isFocused = true
                }
                .onChange(of: state.sheet) { _, sheet in
                    if sheet != nil { clearFocus() }
                }
                .onChange(of: state.selection) { _, selection in
                    if selection != destination { clearFocus() }
                }
                .onChange(of: state.path(for: destination)) { _, _ in clearFocus() }
                .onDisappear { clearFocus() }
        }

        private func clearFocus() {
            if isFocused { isFocused = false }
        }
    }

    extension View {
        /// Restores focus to this control after the sheet that it presented with `origin` has closed.
        func returnSheetFocus(destination: RootDestination, origin: String) -> some View {
            modifier(SheetFocusReturnModifier(destination: destination, origin: origin))
        }
    }
#endif
