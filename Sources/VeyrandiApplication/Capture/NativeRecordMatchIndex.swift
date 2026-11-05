import Foundation
public import VeyrandiCore

/// A record with the same date, amount, kind, and name as a candidate. A match is a question, never a merge.
public struct NativeRecordMatch: Hashable, Sendable {
    public let name: String
    public let date: FinancialDate
    public let amount: Money
}

/// The expense and income records of a book by date, amount, kind, and name. Built once for one evaluation.
struct NativeRecordMatchIndex {
    struct Key: Hashable {
        let date: FinancialDate
        let amount: Money
        let isIncome: Bool
        let name: String

        /// Nil when the candidate has no name, because a date and an amount alone do not identify a purchase.
        init?(date: FinancialDate, amount: Money, isIncome: Bool, name: String) {
            let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty else { return nil }
            self.date = date; self.amount = amount; self.isIncome = isIncome; self.name = key
        }
    }

    private var matches: [Key: NativeRecordMatch] = [:]

    init(book: LedgerBook) {
        let payees = Dictionary(
            book.catalog.counterparties.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        for event in book.events where event.metadata.state.hasFinancialEffect {
            // A transfer, a split, or a refund is not one purchase, so it is not a candidate.
            guard event.components.count == 1, let component = event.components.first,
                component.purpose == .expense || component.purpose == .income
            else { continue }
            let names = [component.counterparty.flatMap { payees[$0.id] }, event.content.note].compactMap(\.self)
            for name in names {
                guard
                    let key = Key(
                        date: event.dates.financialDate, amount: component.amount,
                        isIncome: component.purpose == .income, name: name),
                    matches[key] == nil
                else { continue }
                matches[key] = .init(name: name, date: key.date, amount: key.amount)
            }
        }
    }

    func match(_ key: Key) -> NativeRecordMatch? { matches[key] }
}
