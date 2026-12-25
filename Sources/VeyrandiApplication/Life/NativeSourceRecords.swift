public import VeyrandiCore

public enum NativeSourceRecords {
    public struct Source: Hashable, Sendable, Identifiable {
        public let event: LedgerEvent
        public let component: EventComponent
        public var id: EntityID<EventComponent> { component.id }
    }

    public enum Purpose: Hashable, Sendable { case income, expense }

    public static func purposes(for purpose: Purpose) -> Set<ComponentPurpose> {
        switch purpose {
        case .income: [.income]
        case .expense: [.expense, .fee]
        }
    }

    public static func sources(
        in book: LedgerBook, currency: Currency, purpose: Purpose, today: FinancialDate, limit: Int = 50
    ) -> [Source] {
        let allowed = purposes(for: purpose)
        let events = book.events.filter { $0.metadata.state.isActive && $0.dates.financialDate <= today }
            .sorted {
                ($0.dates.financialDate, $0.dates.recordedAt) > ($1.dates.financialDate, $1.dates.recordedAt)
            }
        var result: [Source] = []
        for event in events {
            for component in event.components
            where allowed.contains(component.purpose) && component.amount.currency == currency {
                result.append(.init(event: event, component: component))
                if result.count == limit { return result }
            }
        }
        return result
    }

    public static func payee(of event: LedgerEvent, in book: LedgerBook) -> String? {
        event.components.lazy.compactMap(\.counterparty).first.flatMap { reference in
            book.catalog.counterparties.first { $0.id == reference.id }?.name
        }
    }

    public static func title(of event: LedgerEvent, in book: LedgerBook) -> String {
        payee(of: event, in: book) ?? event.content.annotations.note ?? ""
    }
}
