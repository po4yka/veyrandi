#if os(iOS)
    import SwiftUI

    /// The native root header command. The system picker exposes the active space as selected.
    struct SpaceMenu: View {
        @Environment(ShellState.self) private var state
        @Environment(\.shellRootDestination) private var destination

        var body: some View {
            Menu {
                Picker(selection: .constant(state.space)) {
                    Text(verbatim: state.space.name).tag(state.space)
                } label: {
                    EmptyView()
                }
                .pickerStyle(.inline)
                Button {
                    state.present(.settings, from: "shell.space.menu")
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
            .returnSheetFocus(destination: destination ?? state.selection, origin: "shell.space.menu")
        }
    }

    /// The sidebar header: the space button opens the same space menu (DESIGN.md section 11, iPad sidebar).
    struct SidebarSpaceButton: View {
        @Environment(ShellState.self) private var state

        var body: some View {
            Menu {
                Picker(selection: .constant(state.space)) {
                    Text(verbatim: state.space.name).tag(state.space)
                } label: {
                    EmptyView()
                }
                .pickerStyle(.inline)
            } label: {
                HStack {
                    SpaceMonogram(space: state.space, fill: .neutral)
                    Text(verbatim: state.space.name).foregroundStyle(.primary)
                    Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel(Text.shell("Space: \(state.space.name)"))
            .accessibilityIdentifier("shell.sidebar.space")
        }
    }

    /// Settings at the bottom of the sidebar.
    struct SidebarSettingsButton: View {
        @Environment(ShellState.self) private var state

        var body: some View {
            Button {
                state.present(.settings, from: "shell.sidebar.settings")
            } label: {
                Label {
                    Text.shell("Settings")
                } icon: {
                    Image(systemName: "gearshape")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("shell.sidebar.settings")
            .returnSheetFocus(destination: state.selection, origin: "shell.sidebar.settings")
        }
    }
#endif
