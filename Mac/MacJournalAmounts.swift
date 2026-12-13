import VeyrandiCore

enum MacJournalAmounts {
    static func expenseEvents(in events: [LedgerEvent]) -> [LedgerEvent] {
        events.filter {
            $0.metadata.state.hasFinancialEffect && $0.components.contains { $0.purpose == .expense }
        }
        .sorted { ($0.dates.financialDate, $0.metadata.createdAt) > ($1.dates.financialDate, $1.metadata.createdAt) }
    }

    static func expenses(in components: [EventComponent]) -> [Money] {
        let amounts = components.filter { $0.purpose == .expense }.map { $0.amount.negated() }
        let groups = Dictionary(grouping: amounts, by: \.currency)
        return groups.keys.sorted { $0.code < $1.code }.flatMap { currency -> [Money] in
            let parts = groups[currency, default: []]
            do {
                return [try parts.reduce(Money(.zero, currency: currency)) { try $0.adding($1) }]
            } catch {
                return parts
            }
        }
    }
}

struct MacJournalNames {
    let accounts: [EntityID<AccountUnit>: String]
    let categories: [EntityID<VeyrandiCore.Category>: String]

    init(_ book: LedgerBook) {
        let names = Dictionary(uniqueKeysWithValues: book.accounts.map { ($0.id, $0.name) })
        accounts = Dictionary(
            uniqueKeysWithValues: book.units.map { ($0.id, names[$0.account.id] ?? $0.currency.code) })
        categories = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.name) })
    }

    func detail(_ event: LedgerEvent) -> String {
        let expenses = Set(event.components.filter { $0.purpose == .expense }.map(\.id))
        let sources = event.movements.filter { expenses.contains($0.component.id) }.compactMap {
            accounts[$0.accountUnit.id]
        }
        let labels = event.content.classifications.filter { expenses.contains($0.component.id) }
            .compactMap { $0.category.flatMap { categories[$0.id] } }
        return (Set(sources).sorted() + Set(labels).sorted()).joined(separator: " · ")
    }
}
