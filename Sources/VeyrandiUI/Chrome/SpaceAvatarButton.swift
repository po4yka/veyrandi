#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct SpaceAvatarButton: View {
        let destination: RootDestination
        @Environment(ShellState.self) private var state
        @Environment(\.nativeLocalBooksSession) private var localBooks

        var body: some View {
            if let books = localBooks?.value?.books, books.count > 1 {
                SpaceMenu(destination: destination)
            } else {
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
    }
#endif
