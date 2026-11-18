#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The spaces on this device. A tap opens a space; New space adds one next to the others.
    struct SettingsSpacesSection: View {
        let session: NativeLocalBooksSession
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var creating = false

        var body: some View {
            Section {
                if let value = session.value {
                    let labels = try? NativeLocalBookLabels(fullRegistryBooks: value.books)
                    ForEach(value.books, id: \.spaceID) { book in
                        let selected = value.selectedSpaceID == book.spaceID
                        Button {
                            Task { _ = await session.open(spaceID: book.spaceID) }
                        } label: {
                            HStack {
                                Text(
                                    verbatim: NativeLocalBookLabels.spaceName(
                                        book, labels: labels, hidden: hidden, locale: locale)
                                )
                                .foregroundStyle(Color.primary)
                                Spacer()
                                if selected { Image(systemName: "checkmark").foregroundStyle(.tint) }
                            }
                        }
                        .disabled(session.isBusy)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("native.settings.space.\(book.spaceID.rawValue.uuidString)")
                    }
                }
                Button {
                    creating = true
                } label: {
                    Label {
                        Text.shell("New space")
                    } icon: {
                        Image(systemName: "plus")
                    }
                }
                .disabled(session.isBusy || hidden)
                .accessibilityIdentifier("native.settings.space.new")
                .sheet(isPresented: $creating) { NativeSpaceNameSheet(kind: .create, session: session) }
            } footer: {
                if session.failed { Text.shell("The spaces could not be changed. Your records are kept.") }
            }
        }

    }

    /// The Rename row of the open space. Personal keeps its built-in name.
    struct SettingsRenameSpaceRow: View {
        let session: NativeLocalBooksSession
        @Environment(\.amountsHidden) private var hidden
        @State private var renaming = false

        var body: some View {
            if let value = session.value, let book = value.books.first(where: { $0.spaceID == value.selectedSpaceID }),
                case .restored = book.location
            {
                Button {
                    renaming = true
                } label: {
                    Text.shell("Rename space")
                }
                .disabled(session.isBusy || hidden)
                .nativeWriteControl()
                .accessibilityIdentifier("native.settings.space.rename")
                .sheet(isPresented: $renaming) {
                    NativeSpaceNameSheet(kind: .rename(book), session: session)
                }
            }
        }
    }

    /// One name field with a docked button. The button turns off at the first tap.
    struct NativeSpaceNameSheet: View {
        enum Kind {
            case create
            case rename(NativeLocalBook)
        }

        let kind: Kind
        let session: NativeLocalBooksSession
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var submitted = false
        @FocusState private var focused: Bool

        private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
        private var title: LocalizedStringKey {
            if case .create = kind { "New space" } else { "Rename space" }
        }
        private var action: LocalizedStringKey {
            if case .create = kind { "Create" } else { "Rename" }
        }

        var body: some View {
            NavigationStack {
                Form {
                    nameSection
                }
                .navigationTitle(Text.shell(title)).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
                .safeAreaInset(edge: .bottom) {
                    VStack(spacing: 8) {
                        if trimmed.isEmpty {
                            Text.shell("Enter a name.").font(.footnote).foregroundStyle(.secondary)
                        }
                        Button {
                            Task { await submit() }
                        } label: {
                            Text.shell(action).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent).controlSize(.large)
                        .disabled(trimmed.isEmpty || session.isBusy)
                        .accessibilityIdentifier("native.space.save")
                    }
                    .padding()
                }
            }
            .onAppear {
                if case .rename(let book) = kind { name = book.name }
                focused = true
            }
        }

        @ViewBuilder private var nameSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Name") }
                    .focused($focused)
                    .submitLabel(.done)
                    .accessibilityIdentifier("native.space.name")
            } footer: {
                if session.failed && submitted {
                    Text.shell("The space was not saved. Your entry is kept.")
                        .accessibilityIdentifier("native.space.failed")
                } else if case .create = kind {
                    Text.shell("A new space starts empty. Your other spaces stay as they are.")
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
            // A space that was made under an earlier name and could not take this one stays reported here.
            if saved, !session.failed { dismiss() }
        }
    }
#endif
