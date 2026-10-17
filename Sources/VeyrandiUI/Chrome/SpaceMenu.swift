#if os(iOS)
    import SwiftUI

    /// The native root header command. The system picker exposes the active space as selected.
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
                    .font(.subheadline)
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(.actionCapsule)
            .accessibilityLabel(Text.shell("Space: \(state.space.name)"))
            .accessibilityIdentifier("shell.space.menu")
        }
    }
#endif
