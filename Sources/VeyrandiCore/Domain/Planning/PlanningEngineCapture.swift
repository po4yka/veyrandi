enum PlanningEngineCapture {
    static func record<Record: DomainEntity>(
        _ id: EntityID<Record>, _ metadata: RecordMetadata
    ) -> CalculationInputRevision {
        FinancialInputCapture.record(ScopedReference(spaceID: metadata.spaceID, id: id), metadata: metadata)
    }
    static func ledger(_ book: LedgerBook) -> [CalculationInputRevision] {
        FinancialLedgerCapture.records(book)
    }
    static func merge(
        _ context: FinancialCalculationContext, _ other: FinancialCalculationContext
    ) throws -> FinancialCalculationContext {
        guard context.basis == other.basis, context.cutoff == other.cutoff,
            context.reportingCurrency == other.reportingCurrency, context.rates == other.rates,
            context.exchangePolicy == other.exchangePolicy
        else {
            throw DomainValidationError.conflict
        }
        return try context.capturing(other.inputs)
    }
}
