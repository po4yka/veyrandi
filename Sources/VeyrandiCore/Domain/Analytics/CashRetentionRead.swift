public struct CashRetentionRead: Hashable, Sendable {
    public let context: FinancialCalculationContext
    public let ledger: LedgerBook
    public init(context: FinancialCalculationContext, ledger: LedgerBook) throws {
        guard context.basis.spaceID == ledger.spaceID, context.basis.storeGeneration == ledger.generation else {
            throw DomainValidationError.conflict
        }
        var inputs: [CalculationInputRevision] = []
        for unit in ledger.units {
            inputs.append(
                try FinancialInputCapture.record(.init(spaceID: ledger.spaceID, id: unit.id), metadata: unit.metadata))
        }
        for opening in ledger.openings {
            inputs.append(
                try FinancialInputCapture.record(
                    .init(spaceID: ledger.spaceID, id: opening.id), metadata: opening.metadata,
                    values: [.money(name: "amount", value: opening.amount), .date(name: "date", value: opening.date)]))
        }
        for event in ledger.events {
            inputs.append(
                try FinancialInputCapture.record(
                    .init(spaceID: ledger.spaceID, id: event.id), metadata: event.metadata,
                    values: [.date(name: "financialDate", value: event.dates.financialDate)]))
            for movement in event.movements {
                inputs.append(
                    try FinancialInputCapture.record(
                        .init(spaceID: ledger.spaceID, id: movement.id), metadata: movement.metadata,
                        values: [.money(name: "amount", value: movement.amount)]))
            }
        }
        self.context = try context.capturing(inputs)
        self.ledger = ledger
    }
}
