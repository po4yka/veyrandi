#if os(iOS)
    import SwiftUI

    /// The leading toolbar control. It shows the monogram of the active space and opens Settings.
    ///
    /// The system draws the glass capsule around the disc, so the control sets no frame and no shared background.
    struct SpaceAvatarButton: View {
        let destination: RootDestination
        @Environment(ShellState.self) private var state

        var body: some View {
            Button {
                state.present(.settings, from: "shell.toolbar.avatar")
            } label: {
                SpaceMonogram(space: state.space)
            }
            .accessibilityLabel(Text.shell("Settings · \(state.space.name)"))
            .accessibilityIdentifier("shell.toolbar.avatar")
            .returnSheetFocus(destination: destination, origin: "shell.toolbar.avatar")
        }
    }
#endif
