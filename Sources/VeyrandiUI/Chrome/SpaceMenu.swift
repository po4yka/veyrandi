#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct SpaceMenu: View {
        let destination: RootDestination
        @Environment(ShellState.self) private var state
        @Environment(\.nativeLocalBooksSession) private var localBooks
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            Menu {
                if let localBooks, let value = localBooks.value, value.books.count > 1 {
                    Picker(selection: selection(localBooks, value: value)) {
                        let labels = NativeLocalBookLabels(validating: value.books)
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
                }
                Button {
                    state.present(.settings, from: "shell.toolbar.avatar")
                } label: {
                    Label {
                        Text.shell("Settings")
                    } icon: {
                        Image(systemName: "gearshape")
                    }
                }
                .accessibilityIdentifier("shell.space.settings")
            } label: {
                SpaceMonogram(space: state.space)
            }
            .accessibilityLabel(Text.shell("Space: \(state.space.name)"))
            .accessibilityIdentifier("shell.toolbar.avatar")
            .returnSheetFocus(destination: destination, origin: "shell.toolbar.avatar")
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
                    if !textSize.isAccessibilitySize {
                        SpaceMonogram(space: state.space, fill: .neutral)
                    }
                    Text(verbatim: state.space.name).foregroundStyle(.primary)
                    Image(systemName: "chevron.up.chevron.down").font(Font.allo(.footnote)).foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel(Text.shell("Space: \(state.space.name)"))
            .accessibilityIdentifier("shell.sidebar.space")
        }
    }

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
            .labelReservedIconWidth(Lumen.SidebarRow.symbolWidth)
            .labelIconToTitleSpacing(Lumen.SidebarRow.symbolGap)
            .padding(.leading, Lumen.SidebarRow.inset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("shell.sidebar.settings")
            .returnSheetFocus(destination: state.selection, origin: "shell.sidebar.settings")
        }
    }
#endif
