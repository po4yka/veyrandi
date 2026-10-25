#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeCatalogInputField: Hashable { case name, note, amount }

    struct NativeTemplateFields: View {
        @Binding var input: NativeTemplateEditorValues
        let book: LedgerBook
        var focused: FocusState<NativeCatalogInputField?>.Binding
        @Environment(\.locale) private var locale
        var body: some View {
            Section {
                Picker(selection: $input.kind) {
                    Text.shell("Expense").tag(NativeEntryKind.expense)
                    Text.shell("Income").tag(NativeEntryKind.income)
                } label: {
                    Text.shell("Record type")
                }
                .accessibilityIdentifier("native.templates.kind")
                accountPicker
                categoryPicker
            }
            if book.catalog.tags.contains(where: {
                $0.metadata.state.isActive || input.tags.contains(.init(spaceID: book.spaceID, id: $0.id))
            }) {
                Section {
                    NativeCatalogTagSelection(
                        book: book, selected: $input.tags, identifierPrefix: "native.templates.tag")
                } header: {
                    Text.shell("Tags").foregroundStyle(Color.primary)
                }
            }
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell("Note").accessibilityHidden(true)
                    TextField(text: $input.note, axis: .vertical) { Text.shell("Note") }
                        .focused(focused, equals: .note).accessibilityIdentifier("native.templates.note")
                }
                currencyPicker
                LabeledContent {
                    TextField(text: $input.amount) { Text.shell("Amount (optional)") }
                        .keyboardType(.numbersAndPunctuation).focused(focused, equals: .amount)
                        .multilineTextAlignment(.trailing).accessibilityIdentifier("native.templates.amount")
                } label: {
                    Text.shell("Amount (optional)")
                }
                .labeledContentStyle(NativeEntryCompactLabeledContentStyle())
                LabeledContent {
                    Text(verbatim: input.inputLocale.decimalSeparator ?? ".").foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Decimal separator")
                }
                Text.shell("Changing currency clears the amount.")
                Text.shell("Opens as a draft with today's date.")
            }
        }
        private var units: [AccountUnit] {
            book.units.filter { unit in
                (unit.metadata.state.isActive
                    && book.accounts.contains {
                        $0.id == unit.account.id && $0.metadata.state.isActive
                    }) || unit.id == input.account?.id
            }
        }
        private var accountPicker: some View {
            Picker(selection: Binding(get: { input.account }, set: { input.selectAccount($0, in: book) })) {
                Text.shell("Choose when used").tag(Optional<ScopedReference<AccountUnit>>.none)
                ForEach(units, id: \.id) { unit in
                    let reference = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)
                    Text(
                        verbatim: (try? NativeAccountUnitLabel.text(
                            for: reference, in: book, hidden: false, locale: locale))
                            ?? Localizer(locale: locale)("Unavailable")
                    )
                    .tag(Optional(reference))
                }
            } label: {
                Text.shell("Account")
            }
            .accessibilityIdentifier("native.templates.account")
        }
        private var categoryPicker: some View {
            Picker(selection: $input.category) {
                Text.shell("No category").tag(Optional<ScopedReference<VeyrandiCore.Category>>.none)
                ForEach(
                    book.catalog.categories.filter {
                        ($0.metadata.state.isActive
                            && $0.applicability.permits(
                                input.kind == .income ? .income : .expense,
                                direction: input.kind == .income ? .incoming : .outgoing))
                            || $0.id == input.category?.id
                    }, id: \.id
                ) { value in
                    Text(verbatim: value.name).tag(Optional(ScopedReference(spaceID: book.spaceID, id: value.id)))
                }
            } label: {
                Text.shell("Category")
            }
            .accessibilityIdentifier("native.templates.category")
        }
        private var currencyPicker: some View {
            Picker(
                selection: Binding(
                    get: { input.currency?.code },
                    set: { code in
                        let value = code.flatMap { try? Currency(code: $0) }
                        input.selectCurrency(value)
                        if let unit = units.first(where: { $0.id == input.account?.id }), unit.currency != value {
                            input.account = nil
                        }
                    })
            ) {
                Text.shell("Choose currency").tag(Optional<String>.none)
                NativeCurrencyOptions(identifier: "native.templates.currency")
            } label: {
                Text.shell("Currency")
            }
            .accessibilityIdentifier("native.templates.currency")
        }
    }
#endif
