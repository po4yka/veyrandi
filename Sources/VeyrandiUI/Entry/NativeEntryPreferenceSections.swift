#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Settings › Entry: the default category of this book, the date, the keypad, amount arithmetic and the optional
    /// rows of the form. Each choice saves at once.
    struct NativeEntryPreferenceSections: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var session: NativeEntrySettingsSession?

        private var value: NativeEntryDefaults? { session?.value }

        var body: some View {
            Group {
                if let value, let session {
                    Section {
                        if let book = ledger.book {
                            Picker(
                                selection: Binding(
                                    get: { value.category(in: book) },
                                    set: { reference in
                                        Task { await session.apply { try $0.selectingCategory(reference, in: book) } }
                                    })
                            ) {
                                Text.shell("No default category").tag(Optional<ScopedReference<VeyrandiCore.Category>>.none)
                                ForEach(book.catalog.categories.filter { $0.metadata.state.isActive }, id: \.id) {
                                    category in
                                    Text(verbatim: category.name)
                                        .tag(Optional(ScopedReference<VeyrandiCore.Category>(spaceID: book.spaceID, id: category.id)))
                                }
                            } label: {
                                Text.shell("Default category")
                            }
                            .accessibilityIdentifier("native.settings.defaultCategory")
                        }
                        Picker(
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
                        Picker(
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
                                set: { on in Task { await session.apply { try $0.with(arithmetic: on) } } })
                        ) {
                            Text.shell("Amount arithmetic")
                        }
                        .accessibilityIdentifier("native.settings.entryArithmetic")
                    } footer: {
                        Text.shell("Amount arithmetic adds and subtracts, as in 12.50+3.")
                    }
                    Section {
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
                    } header: {
                        Text.shell("Optional fields")
                    } footer: {
                        if session.failed { Text.shell("Changes were not saved") }
                    }
                }
            }
            .disabled(session?.busy == true)
            .task {
                if session == nil { session = NativeEntrySettingsSession(store: ledger.entryDefaultsStore) }
                await session?.load()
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
