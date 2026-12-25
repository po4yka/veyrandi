#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct SettingsSpaceHead: View {
        let session: NativeLocalBooksSession
        let isExample: Bool
        @Binding var naming: NativeSpaceNameSheet.Kind?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var chosen: SpaceID?
        @State private var refused = false
        @State private var change: Task<Void, Never>?
        @State private var continues = [false, false]

        private var current: SpaceID? { chosen ?? session.value?.selectedSpaceID }

        var body: some View {
            Section {
                spaces
                    .buttonStyle(.plain)
                    .lumenOpenRows()
                    .listRowInsets(EdgeInsets())
            } footer: {
                if session.failed || refused { Text.shell("The spaces could not be changed. Your records are kept.") }
            }
        }

        @ViewBuilder private var spaces: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 16) { items }
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal) {
                        HStack(alignment: .top, spacing: 4) { items }
                    }
                    .defaultScrollAnchor(.center, for: .alignment)
                    .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                    .scrollIndicators(.hidden)
                    .onScrollGeometryChange(for: [Bool].self) { geometry in
                        let visible = geometry.visibleRect
                        return [visible.minX > 1, visible.maxX < geometry.contentSize.width - 1]
                    } action: { _, more in
                        continues = more
                    }
                    .mask {
                        LinearGradient(
                            stops: [
                                .init(color: .black.opacity(continues[0] ? 0 : 1), location: 0),
                                .init(color: .black, location: 0.03), .init(color: .black, location: 0.97),
                                .init(color: .black.opacity(continues[1] ? 0 : 1), location: 1),
                            ], startPoint: .leading, endPoint: .trailing)
                    }
                    .onAppear { show(current, in: proxy) }
                    .onChange(of: current) { _, space in
                        withAnimation(motion) { show(space, in: proxy) }
                    }
                }
            }
        }

        @ViewBuilder private var items: some View {
            if let value = session.value {
                let labels = NativeLocalBookLabels(validating: value.books)
                ForEach(value.books, id: \.spaceID) { book in
                    let name = name(book, labels: labels)
                    let monogram = monogram(book, name: name, in: value.books)
                    let selected = current == book.spaceID
                    Button {
                        choose(book.spaceID)
                    } label: {
                        SettingsSpaceItem(name: name, selected: selected) {
                            SettingsSpaceMark(
                                weave: .init(spaceID: book.spaceID), monogram: monogram, selected: selected)
                        }
                    }
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("native.settings.space.\(book.spaceID.rawValue.uuidString)")
                }
            }
            Button {
                if chosen == nil, !session.isBusy { naming = .create }
            } label: {
                SettingsSpaceItem(name: Localizer(locale: locale)("New space"), selected: false) {
                    SettingsNewSpaceMark()
                }
            }
            .disabled(hidden)
            .accessibilityIdentifier("native.settings.space.new")
        }

        private var motion: Animation? { reduceMotion ? nil : Motion.settle(Motion.medium) }

        private func name(_ book: NativeLocalBook, labels: NativeLocalBookLabels?) -> String {
            if isExample, case .current = book.location { return Localizer(locale: locale)("Example book") }
            return NativeLocalBookLabels.spaceName(book, labels: labels, hidden: hidden, locale: locale)
        }

        private func monogram(_ book: NativeLocalBook, name: String, in books: [NativeLocalBook]) -> String {
            guard hidden, case .restored = book.location, let index = books.firstIndex(of: book) else {
                return String(name.prefix(1))
            }
            return (index + 1).formatted(.number.locale(locale))
        }

        private func choose(_ space: SpaceID) {
            guard space != current, !session.isBusy else { return }
            refused = false
            change?.cancel()
            withAnimation(motion) { chosen = space }
            change = Task {
                do { try await Task.sleep(for: reduceMotion ? Motion.reduced : Motion.medium) } catch { return }
                refused = await !session.open(spaceID: space)
                withAnimation(motion) { chosen = nil }
            }
        }

        private func show(_ space: SpaceID?, in proxy: ScrollViewProxy) {
            if let space { proxy.scrollTo(space, anchor: .center) }
        }
    }

    private struct SettingsSpaceItem<Mark: View>: View {
        let name: String
        let selected: Bool
        @ViewBuilder let mark: Mark
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .footnote) private var width: CGFloat = 97

        private static var small: CGFloat { 0.76 }
        private static var wide: CGFloat { 1.34 }

        var body: some View {
            content
                .id(reduceMotion && selected)
                .transition(.opacity.animation(Motion.settle(Motion.reduced)))
        }

        @ViewBuilder private var content: some View {
            if textSize.isAccessibilitySize {
                HStack(spacing: 16) {
                    mark.frame(width: SettingsSpaceMark.beside)
                    LumenWords(verbatim: name).font(Font.allo(.body, weight: selected ? .medium : .regular))
                    Spacer(minLength: 0)
                    if selected { Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true) }
                }
                .contentShape(.rect)
            } else {
                VStack(spacing: 8) {
                    mark.frame(height: SettingsSpaceMark.open)
                    LumenWords(verbatim: name, smallest: .xSmall)
                        .font(Font.allo(.body, weight: selected ? .medium : .regular))
                        .foregroundStyle(selected ? Color.primary : Lumen.secondaryInk)
                        .lineLimit(3)
                        .multilineTextAlignment(.center)
                        .frame(width: width * Self.wide)
                        .scaleEffect(selected ? 1 : Self.small, anchor: .top)
                }
                .frame(width: selected ? width * Self.wide : width)
                .contentShape(.rect)
            }
        }
    }

    struct SettingsRenameSpaceRow: View {
        let session: NativeLocalBooksSession
        @Binding var naming: NativeSpaceNameSheet.Kind?
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if let value = session.value, let book = value.books.first(where: { $0.spaceID == value.selectedSpaceID }),
                case .restored = book.location
            {
                Button {
                    naming = .rename(book)
                } label: {
                    SettingsActionLabel("Rename space")
                }
                .disabled(session.isBusy || hidden)
                .nativeWriteControl()
                .accessibilityIdentifier("native.settings.space.rename")
            }
        }
    }

    struct NativeSpaceNameSheet: View {
        enum Kind: Identifiable {
            case create
            case rename(NativeLocalBook)
            var id: SpaceID? {
                if case .rename(let book) = self { book.spaceID } else { nil }
            }
        }

        let kind: Kind
        let session: NativeLocalBooksSession
        @Environment(\.dismiss) private var dismiss
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var height
        @State private var name = ""
        @State private var submitted = false
        @FocusState private var focused: Bool

        private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
        private var title: String.LocalizationValue {
            if case .create = kind { "New space" } else { "Rename space" }
        }
        private var action: LocalizedStringKey {
            if case .create = kind { "Create" } else { "Rename" }
        }
        private var pinned: Bool { !textSize.isAccessibilitySize && height != .compact }

        var body: some View {
            NavigationStack {
                LumenForm {
                    nameSection
                }
                .lumenSheetTitle(title)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    if !pinned {
                        ToolbarItem(placement: .confirmationAction) { save }
                    }
                }
                .safeAreaBar(edge: .bottom) {
                    if pinned {
                        VStack(spacing: 8) {
                            hint
                            save
                        }
                        .padding()
                    }
                }
            }
            .onAppear {
                if case .rename(let book) = kind { name = book.name }
                focused = true
            }
        }

        @ViewBuilder private var hint: some View {
            if trimmed.isEmpty {
                Text.shell("Enter a name.").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var save: some View {
            Group {
                if pinned {
                    Button(action: send) {
                        Text.shell(action).shellTintInk().frame(maxWidth: .infinity)
                    }
                    .lumenPrimaryAction().controlSize(.large)
                } else {
                    Button(action: send) { Text.shell(action) }
                }
            }
            .disabled(trimmed.isEmpty || session.isBusy)
            .accessibilityIdentifier("native.space.save")
        }

        private func send() { Task { await submit() } }

        @ViewBuilder private var nameSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .focused($focused)
                    .submitLabel(.done)
                    .accessibilityIdentifier("native.space.name")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if !pinned { hint }
                    if session.failed && submitted {
                        Text.shell("The space was not saved. Your entry is kept.")
                            .accessibilityIdentifier("native.space.failed")
                    } else if case .create = kind {
                        Text.shell("A new space starts empty. Your other spaces stay as they are.")
                    }
                }
            }
        }

        private func submit() async {
            submitted = true
            let saved: Bool
            switch kind {
            case .create: saved = await session.create(name: trimmed)
            case .rename(let book): saved = await session.rename(spaceID: book.spaceID, to: trimmed)
            }
            if saved, !session.failed { dismiss() }
        }
    }
#endif
