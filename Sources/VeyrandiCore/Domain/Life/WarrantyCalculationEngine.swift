extension LifeCalculationEngine {
    public static func warranty(
        context: FinancialCalculationContext, item: OwnedItem, terms: WarrantyTerms,
        currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<WarrantyDateSummary> {
        try context.requireCurrent(currentReadBasis)
        try item.metadata.require(spaceID: context.basis.spaceID)
        try terms.metadata.require(spaceID: context.basis.spaceID)
        guard terms.item.id == item.id else { throw DomainValidationError.missingReference("warranty item") }
        let coverage = terms.coverage
        let status: WarrantyDateStatus
        let days: Int?
        if !item.metadata.state.hasFinancialEffect || !terms.metadata.state.hasFinancialEffect {
            status = .inactive; days = nil
        } else if context.cutoff < coverage.starts {
            status = .notStarted; days = nil
        } else if let expiry = coverage.expires {
            let covered = context.cutoff <= expiry
            status = covered ? .inDateRange : .expired
            days = covered ? context.cutoff.days(to: expiry) : nil
        } else {
            status = .openEnded; days = nil
        }
        let records = [
            try FinancialInputCapture.record(
                .init(spaceID: context.basis.spaceID, id: item.id), metadata: item.metadata),
            try FinancialInputCapture.record(
                .init(spaceID: context.basis.spaceID, id: terms.id), metadata: terms.metadata),
        ]
        return try .init(
            context: context.capturing(records), formula: "warranty-dates",
            value: .init(
                read: .init(context: context, item: item, terms: terms), status: status, daysRemaining: days,
                conditions: terms.coverage.conditions))
    }
}
