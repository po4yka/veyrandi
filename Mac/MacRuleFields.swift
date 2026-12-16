import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacRuleFields: View {
    @Environment(\.locale) private var locale
    @Binding var input: NativeRuleEditorValues
    let book: LedgerBook
    let existing: Bool

    var body: some View {
        Section("Rules") {
            TextField("Priority", text: $input.rank)
            if existing { Toggle("Archived", isOn: $input.archived) }
        }
        Section("Conditions") {
            ForEach($input.conditions) { $condition in
                Picker("Condition", selection: $condition.kind) {
                    ForEach(NativeRuleConditionInput.Kind.allCases, id: \.self) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                value($condition)
                if input.conditions.count > 1 {
                    Button("Remove condition") { input.conditions.removeAll { $0.id == condition.id } }
                }
            }
            Button("Add condition") { input.conditions.append(.init()) }
        }
        Section("Apply") {
            MacCatalogUnit(book: book, selection: $input.accountUnit)
            MacCatalogLinks(book: book, income: nil, category: $input.category, tags: $input.tags)
            Toggle("Exclude from reports", isOn: $input.excluded)
        }
    }

    @ViewBuilder private func value(_ condition: Binding<NativeRuleConditionInput>) -> some View {
        switch condition.wrappedValue.kind {
        case .payee:
            Picker("Payee", selection: condition.payee) {
                Text("None").tag(ScopedReference<Counterparty>?.none)
                ForEach(book.catalog.counterparties.filter { $0.metadata.state.isActive }, id: \.id) { payee in
                    Text(verbatim: payee.name).tag(Optional(ScopedReference(spaceID: book.spaceID, id: payee.id)))
                }
            }
        case .payeeContains:
            TextField("Payee name contains", text: condition.text)
        case .account:
            Picker("Account", selection: condition.account) {
                Text("None").tag(ScopedReference<Account>?.none)
                ForEach(book.accounts.filter { $0.metadata.state.isActive }, id: \.id) { account in
                    Text(verbatim: account.name).tag(Optional(ScopedReference(spaceID: book.spaceID, id: account.id)))
                }
            }
        case .currency:
            Picker("Currency", selection: condition.currency) {
                ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
            }
        case .purpose:
            Picker("Record type", selection: condition.purpose) {
                ForEach(NativeRulePreparation.supportedPurposes, id: \.self) { purpose in
                    Text(verbatim: MacTransaction.name(purpose, locale: locale)).tag(purpose)
                }
            }
        }
    }
}

struct MacCatalogUnit: View {
    let book: LedgerBook
    @Binding var selection: ScopedReference<AccountUnit>?

    var body: some View {
        let names = MacJournalNames(book)
        let active = Set(book.accounts.filter { $0.metadata.state.isActive }.map(\.id))
        let units = book.units.filter {
            ($0.metadata.state.isActive && active.contains($0.account.id)) || $0.id == selection?.id
        }
        Picker("Account", selection: $selection) {
            Text("None").tag(ScopedReference<AccountUnit>?.none)
            ForEach(units, id: \.id) { unit in
                Text(verbatim: (names.accounts[unit.id] ?? "") + " · " + unit.currency.code)
                    .tag(Optional(ScopedReference(spaceID: book.spaceID, id: unit.id)))
            }
        }
    }
}

struct MacCatalogLinks: View {
    let book: LedgerBook
    let income: Bool?
    @Binding var category: ScopedReference<VeyrandiCore.Category>?
    @Binding var tags: Set<ScopedReference<Tag>>

    private var categories: [VeyrandiCore.Category] {
        book.catalog.categories.filter { item in
            if item.id == category?.id { return true }
            guard item.metadata.state.isActive else { return false }
            guard let income else { return true }
            return item.applicability.permits(income ? .income : .expense, direction: income ? .incoming : .outgoing)
        }
    }

    var body: some View {
        Picker("Category", selection: $category) {
            Text("None").tag(ScopedReference<VeyrandiCore.Category>?.none)
            ForEach(categories, id: \.id) { value in
                Text(verbatim: value.name).tag(Optional(ScopedReference(spaceID: book.spaceID, id: value.id)))
            }
        }
        ForEach(book.catalog.tags, id: \.id) { tag in
            let link = ScopedReference<Tag>(spaceID: book.spaceID, id: tag.id)
            if tag.metadata.state.isActive || tags.contains(link) {
                Toggle(tag.name, isOn: $tags[includes: link])
            }
        }
    }
}
