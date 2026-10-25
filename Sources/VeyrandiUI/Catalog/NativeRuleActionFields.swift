#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRuleActionFields: View {
        @Binding var input: NativeRuleEditorValues
        let book: LedgerBook
        @Environment(\.locale) private var locale
        var body: some View {
            Section {
                Picker(selection: $input.category) {
                    Text.shell("Not set").tag(Optional<ScopedReference<VeyrandiCore.Category>>.none)
                    ForEach(
                        book.catalog.categories.filter { $0.metadata.state.isActive || $0.id == input.category?.id },
                        id: \.id
                    ) { value in
                        Text(verbatim: value.name).tag(Optional(ScopedReference(spaceID: book.spaceID, id: value.id)))
                    }
                } label: {
                    Text.shell("Category")
                }
                .accessibilityIdentifier("native.rules.category")
                accountPicker
                Toggle(isOn: $input.excluded) { Text.shell("Exclude from reports") }
            } header: {
                Text.shell("Then set").foregroundStyle(Color.primary)
            }
            Section {
                NativeCatalogTagSelection(book: book, selected: $input.tags, identifierPrefix: "native.rules.tag")
            } header: {
                Text.shell("Tags").foregroundStyle(Color.primary)
            }
        }
        private var units: [AccountUnit] {
            book.units.filter { unit in
                (unit.metadata.state.isActive
                    && book.accounts.contains { $0.id == unit.account.id && $0.metadata.state.isActive })
                    || unit.id == input.accountUnit?.id
            }
        }
        private var accountPicker: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell("Account").accessibilityHidden(true)
                Picker(selection: $input.accountUnit) {
                    Text.shell("Not set").tag(Optional<ScopedReference<AccountUnit>>.none)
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
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("native.rules.account")
            }
        }
    }
#endif
