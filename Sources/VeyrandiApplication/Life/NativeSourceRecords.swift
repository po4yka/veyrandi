public import VeyrandiCore

/// Actual records that a job, a habit, or an owned item can link as its source.
public enum NativeSourceRecords {
    /// One component of an active actual record.
    public struct Source: Hashable, Sendable, Identifiable {
        public let event: LedgerEvent
        public let component: EventComponent
        public var id: EntityID<EventComponent> { component.id }
    }

    /// The direction of the money that a source record must show.
    public enum Purpose: Hashable, Sendable { case income, expense }

    /// The component purposes that match a purpose.
    public static func purposes(for purpose: Purpose) -> Set<ComponentPurpose> {
        switch purpose {
        case .income: [.income]
        case .expense: [.expense, .fee]
        }
    }

    /// The most recent eligible components in `currency` first, at most `limit`.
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

    /// The payee name of the record, else its note, else an empty text.
    public static func title(of event: LedgerEvent, in book: LedgerBook) -> String {
        let payee = event.components.lazy.compactMap(\.counterparty).first.flatMap { reference in
            book.catalog.counterparties.first { $0.id == reference.id }?.name
        }
        return payee ?? event.content.annotations.note ?? ""
    }
}
