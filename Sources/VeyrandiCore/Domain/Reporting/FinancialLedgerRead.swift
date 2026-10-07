public struct FinancialLedgerRead: Hashable, Sendable {
    public let context: FinancialCalculationContext
    public let ledger: LedgerBook
    /// Index in `ledger.events` of the first event with financial effect that holds each component.
    private let eventIndexByComponent: [EntityID<EventComponent>: Int]

    public init(context: FinancialCalculationContext, ledger: LedgerBook) throws {
        guard context.basis.spaceID == ledger.spaceID,
            context.basis.storeGeneration == ledger.generation
        else { throw DomainValidationError.conflict }
        self.context = try context.capturing(FinancialLedgerCapture.records(ledger))
        self.ledger = ledger
        var indexes: [EntityID<EventComponent>: Int] = [:]
        for (index, event) in ledger.events.enumerated() where event.metadata.state.hasFinancialEffect {
            for component in event.components where indexes[component.id] == nil { indexes[component.id] = index }
        }
        self.eventIndexByComponent = indexes
    }

    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.context == rhs.context && lhs.ledger == rhs.ledger }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(context)
        hasher.combine(ledger)
    }

    public func component(
        _ reference: ScopedReference<EventComponent>, includeFuture: Bool = false
    ) throws -> ResolvedFinancialComponent {
        try reference.require(spaceID: ledger.spaceID)
        guard let index = eventIndexByComponent[reference.id],
            let component = ledger.events[index].components.first(where: { $0.id == reference.id })
        else { throw DomainValidationError.missingReference("effective actual component") }
        let event = ledger.events[index]
        guard includeFuture || event.dates.financialDate <= context.cutoff else {
            throw DomainValidationError.invalidState("future actual")
        }
        return ResolvedFinancialComponent(event: event, component: component)
    }
}

enum FinancialLedgerCapture {
    static func records(_ ledger: LedgerBook) -> [CalculationInputRevision] {
        ledger.accounts.map { record($0.id, $0.metadata) } + ledger.units.map { record($0.id, $0.metadata) }
            + ledger.catalog.categories.map { record($0.id, $0.metadata) }
            + ledger.catalog.counterparties.map { record($0.id, $0.metadata) }
            + ledger.openings.map {
                record(
                    $0.id, $0.metadata,
                    values: [.money(name: "amount", value: $0.amount), .date(name: "date", value: $0.date)])
            }
            + ledger.events.flatMap { event in
                let captured = record(
                    event.id, event.metadata,
                    values: [.date(name: "financialDate", value: event.dates.financialDate)])
                return [captured]
                    + event.components.map {
                        record($0.id, $0.metadata, values: [.money(name: "amount", value: $0.amount)])
                    }
                    + event.movements.map {
                        record($0.id, $0.metadata, values: [.money(name: "amount", value: $0.amount)])
                    }
                    + event.content.classifications.map {
                        record($0.id, $0.metadata, values: [.money(name: "amount", value: $0.amount)])
                    }
            }
    }

    private static func record<Record: DomainEntity>(
        _ id: EntityID<Record>, _ metadata: RecordMetadata, values: [CalculationInputValue] = []
    ) -> CalculationInputRevision {
        FinancialInputCapture.record(
            .init(spaceID: metadata.spaceID, id: id), metadata: metadata, values: values)
    }
}

public struct ResolvedFinancialComponent: Hashable, Sendable {
    public let event: LedgerEvent
    public let component: EventComponent
    public var movements: [AccountMovement] { event.movements.filter { $0.component.id == component.id } }
}
