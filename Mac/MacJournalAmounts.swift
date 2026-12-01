import VeyrandiCore

enum MacJournalAmounts {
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
