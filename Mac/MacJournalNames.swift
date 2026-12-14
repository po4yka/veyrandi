import VeyrandiCore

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
