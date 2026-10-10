#if os(iOS)
    import SwiftUI

    /// The space name under the large title. It opens a menu with the active space and a Settings command.
    ///
    /// The menu holds a single-choice picker with the one space, so the system draws the checkmark and says
    /// "selected". The frame is on the menu and not on its label: the system centers a bare item of this placement.
    struct SpaceMenu: View {
        @Environment(ShellState.self) private var state

        var body: some View {
            Menu {
                Picker(selection: .constant(state.space)) {
                    Text(verbatim: state.space.name).tag(state.space)
                } label: {
                    EmptyView()
                }
                .pickerStyle(.inline)
                Button {
                    state.present(.settings)
                } label: {
                    Label {
                        Text.shell("Settings")
                    } icon: {
                        Image(systemName: "gearshape")
                    }
                }
                .accessibilityIdentifier("shell.space.settings")
            } label: {
                Text(verbatim: state.space.name)
            }
            .accessibilityLabel(Text.shell("Space: \(state.space.name)"))
            .accessibilityIdentifier("shell.space.menu")
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
#endif
