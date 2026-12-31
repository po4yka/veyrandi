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
                    SidebarWords(verbatim: state.space.name).foregroundStyle(.primary)
                    Image(systemName: "chevron.up.chevron.down").font(Font.allo(.footnote)).foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel(Text.shell("Space: \(state.space.name)"))
            .accessibilityIdentifier("shell.sidebar.space")
        }
    }

    struct SidebarSettingsButton: View {
        private static let wordInset: CGFloat = 30
        @Environment(ShellState.self) private var state
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            Button {
                state.present(.settings, from: "shell.sidebar.settings")
            } label: {
                Label {
                    SidebarWords(key: "Settings")
                } icon: {
                    if !textSize.isAccessibilitySize { Image(systemName: "gearshape") }
                }
            }
            .labelReservedIconWidth(textSize.isAccessibilitySize ? 0 : Lumen.SidebarRow.symbolWidth)
            .labelIconToTitleSpacing(textSize.isAccessibilitySize ? 0 : Lumen.SidebarRow.symbolGap)
            .padding(.leading, textSize.isAccessibilitySize ? Self.wordInset : Lumen.SidebarRow.inset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("shell.sidebar.settings")
            .returnSheetFocus(destination: state.selection, origin: "shell.sidebar.settings")
        }
    }

    struct SidebarWords: View {
        private let text: String
        @Environment(\.dynamicTypeSize) private var textSize

        init(key: String) { text = Bundle.veyrandiUI.localizedString(forKey: key, value: nil, table: nil) }
        init(verbatim: String) { text = verbatim }

        var body: some View {
            let shown = textSize.isAccessibilitySize ? Self.hyphenated(text) : text
            let breaks = shown.filter { $0 == "\u{00AD}" || $0.isWhitespace }.count
            Text(verbatim: shown)
                .multilineTextAlignment(.leading)
                .lineLimit(min(2, breaks + 1))
                .minimumScaleFactor(0.7)
                .accessibilityLabel(Text(verbatim: text))
        }

        static func hyphenated(_ text: String) -> String {
            let language = Bundle.main.preferredLocalizations.first ?? "en"
            let locale = Locale(identifier: language) as CFLocale
            guard CFStringIsHyphenationAvailableForLocale(locale) else { return text }
            let string = NSMutableString(string: text)
            let whole = CFRange(location: 0, length: string.length)
            var index = string.length
            while index > 0 {
                let point = CFStringGetHyphenationLocationBeforeIndex(string, index, whole, 0, locale, nil)
                guard point != kCFNotFound, point > 0, point < index else { break }
                string.insert("\u{00AD}", at: point)
                index = point
            }
            return string as String
        }
    }
#endif
