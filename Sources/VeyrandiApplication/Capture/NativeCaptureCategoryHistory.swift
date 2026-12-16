import Foundation
import VeyrandiCore

struct NativeCaptureCategoryHistory {
    private struct Key: Hashable {
        let name: String
        let isIncome: Bool
    }

    private var latest: [Key: (date: FinancialDate, category: EntityID<VeyrandiCore.Category>)] = [:]

    init(book: LedgerBook) {
        let payees = Dictionary(
            book.catalog.counterparties.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        for event in book.events where event.metadata.state.hasFinancialEffect {
            guard event.components.count == 1, let component = event.components.first,
                component.purpose == .expense || component.purpose == .income,
                event.content.classifications.count == 1, let category = event.content.classifications[0].category
            else { continue }
            let date = event.dates.financialDate
            for name in [component.counterparty.flatMap { payees[$0.id] }, event.content.note].compactMap(\.self) {
                let key = Key(name: Self.normalized(name), isIncome: component.purpose == .income)
                guard !key.name.isEmpty, latest[key].map({ $0.date <= date }) ?? true else { continue }
                latest[key] = (date, category.id)
            }
        }
    }

    func category(named name: String, isIncome: Bool) -> EntityID<VeyrandiCore.Category>? {
        latest[.init(name: Self.normalized(name), isIncome: isIncome)]?.category
    }

    private static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
