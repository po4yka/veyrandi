#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeEntryPreferenceSections: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @State private var session: NativeEntrySettingsSession?

        private var value: NativeEntryDefaults? { session?.value }

        var body: some View {
            Group {
                if let value, let session {
                    Section {
                        if let book = ledger.book { categoryPicker(value, session: session, book: book) }
                        entryPickers(value, session: session)
                    } footer: {
                        Text.shell("Amount arithmetic adds and subtracts, as in 12.50+3.")
                    }
                    Section {
                        fieldToggles(value, session: session)
                    } header: {
                        Text.shell("Optional fields")
                    } footer: {
                        if session.failed { Text.shell("Changes were not saved") }
                    }
                } else {
                    Section {
                        if session?.failed == true {
                            Text.shell("Entry defaults could not be opened. Manual entry remains available.")
                            Button {
                                Task { await load() }
                            } label: {
                                Text.shell("Retry")
                            }
                            .buttonStyle(.actionCapsule)
                        } else {
                            LumenWaitRows().onAppear { Task { if session == nil { await load() } } }
                        }
                    }
                }
            }
            .disabled(session?.busy == true)
        }

        private func load() async {
            let model = session ?? NativeEntrySettingsSession(store: ledger.entryDefaultsStore)
            session = model
            await model.load()
        }

        private func categoryPicker(
            _ value: NativeEntryDefaults, session: NativeEntrySettingsSession, book: LedgerBook
        ) -> some View {
            LumenPicker(
                selection: Binding(
                    get: { value.category(in: book) },
                    set: { reference in
                        Task { await session.apply { try $0.selectingCategory(reference, in: book) } }
                    })
            ) {
                Text.shell("No default category").tag(Optional<ScopedReference<VeyrandiCore.Category>>.none)
                ForEach(book.catalog.categories.filter(\.metadata.state.isActive), id: \.id) { category in
                    Text(verbatim: NativeNameMask.name(category.name, hidden: hidden))
                        .tag(Optional(ScopedReference<VeyrandiCore.Category>(spaceID: book.spaceID, id: category.id)))
                }
            } label: {
                Text.shell("Default category")
            }
            .accessibilityIdentifier("native.settings.defaultCategory")
        }

        @ViewBuilder private func entryPickers(_ value: NativeEntryDefaults, session: NativeEntrySettingsSession)
            -> some View
        {
            LumenPicker(
                selection: Binding(
                    get: { value.dateMode },
                    set: { mode in Task { await session.apply { try $0.with(dateMode: mode) } } })
            ) {
                Text.shell("Today").tag(NativeEntryDateMode.today)
                Text.shell("Last used").tag(NativeEntryDateMode.lastUsed)
            } label: {
                Text.shell("Date")
            }
            .accessibilityIdentifier("native.settings.entryDate")
            LumenPicker(
                selection: Binding(
                    get: { value.keypad },
                    set: { keypad in Task { await session.apply { try $0.with(keypad: keypad) } } })
            ) {
                Text.shell("Decimal pad").tag(NativeEntryKeypad.decimal)
                Text.shell("Calculator").tag(NativeEntryKeypad.calculator)
            } label: {
                Text.shell("Keypad")
            }
            .accessibilityIdentifier("native.settings.entryKeypad")
            Toggle(
                isOn: Binding(
                    get: { value.arithmetic },
                    set: { isOn in Task { await session.apply { try $0.with(arithmetic: isOn) } } })
            ) {
                Text.shell("Amount arithmetic")
            }
            .accessibilityIdentifier("native.settings.entryArithmetic")
        }

        private func fieldToggles(_ value: NativeEntryDefaults, session: NativeEntrySettingsSession) -> some View {
            ForEach(NativeEntryOptionalField.allCases, id: \.self) { field in
                Toggle(
                    isOn: Binding(
                        get: { !value.hiddenFields.contains(field) },
                        set: { shown in
                            Task {
                                await session.apply { current in
                                    var fields = current.hiddenFields
                                    if shown { fields.remove(field) } else { fields.insert(field) }
                                    return try current.with(hiddenFields: fields)
                                }
                            }
                        })
                ) {
                    Text.shell(field.title)
                }
                .accessibilityIdentifier("native.settings.entryField.\(field.rawValue)")
            }
        }
    }

    extension NativeEntryOptionalField {
        var title: LocalizedStringKey {
            switch self {
            case .payee: "Payee"
            case .tags: "Tags"
            case .location: "Location"
            case .note: "Note"
            }
        }
    }
#endif
