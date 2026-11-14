#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The native root header command. The system picker exposes the active space as selected.
    struct SpaceMenu: View {
        @Environment(ShellState.self) private var state
        @Environment(\.shellRootDestination) private var destination
        @Environment(\.nativeLocalBooksSession) private var localBooks
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            Menu {
                if let localBooks, let value = localBooks.value, value.books.count > 1 {
                    Picker(selection: selection(localBooks, value: value)) {
                        let labels = try? NativeLocalBookLabels(fullRegistryBooks: value.books)
                        ForEach(value.books, id: \.spaceID) { book in
                            Text(
                                verbatim: NativeLocalBookLabels.spaceName(
                                    book, labels: labels, hidden: hidden, locale: locale)
                            )
                            .tag(Optional(book.spaceID))
                        }
                    } label: {
                        EmptyView()
                    }
                    .pickerStyle(.inline)
                    .accessibilityIdentifier("shell.space.list")
                } else {
                    Picker(selection: .constant(state.space)) {
                        Text(verbatim: state.space.name).tag(state.space)
                    } label: {
                        EmptyView()
                    }
                    .pickerStyle(.inline)
                }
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

        private func selection(
            _ session: NativeLocalBooksSession, value: NativeLocalRegistryRead
        ) -> Binding<SpaceID?> {
            Binding(
                get: { value.selectedSpaceID },
                set: { spaceID in
                    guard let spaceID, spaceID != value.selectedSpaceID else { return }
                    Task { _ = await session.open(spaceID: spaceID) }
                })
        }

    }

    /// The sidebar header: the space button opens the same space menu (DESIGN.md section 11, iPad sidebar).
    struct SidebarSpaceButton: View {
        @Environment(ShellState.self) private var state
        @Environment(\.dynamicTypeSize) private var textSize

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
                    // At accessibility sizes the monogram took the narrow sidebar width, the name wrapped one letter
                    // per line, and the header pushed the tab rows out of the sidebar. The name alone states the space.
                    if !textSize.isAccessibilitySize {
                        SpaceMonogram(space: state.space, fill: .neutral)
                    }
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
