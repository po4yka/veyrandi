import Foundation

/// One atomic review moves held money to another envelope or period. Cash and spending do not change.
public struct ReviewedFundingMove: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let currency: Currency
    public let sourceBudget: ScopedReference<Budget>
    public let sourcePeriod: ScopedReference<BudgetPeriod>
    public let destinationBudget: ScopedReference<Budget>
    public let destinationPeriod: ScopedReference<BudgetPeriod>
    public let use: FundingUse
    public let destination: FundingAllocation
    public let timeZoneIdentifier: String

    public init(
        basis: CalculationReadBasis, cutoff: FinancialDate, currency: Currency,
        sourceBudget: ScopedReference<Budget>, sourcePeriod: ScopedReference<BudgetPeriod>,
        destinationBudget: ScopedReference<Budget>, destinationPeriod: ScopedReference<BudgetPeriod>,
        use: FundingUse, destination: FundingAllocation, timeZoneIdentifier: String
    ) throws {
        for reference in [sourceBudget, destinationBudget] { try reference.require(spaceID: basis.spaceID) }
        for reference in [sourcePeriod, destinationPeriod] { try reference.require(spaceID: basis.spaceID) }
        try use.metadata.require(spaceID: basis.spaceID); try destination.metadata.require(spaceID: basis.spaceID)
        try use.money.require(currency: currency)
        guard case .reassigned(let target, _) = use.kind, target == destination.target,
            destination.assignment.money == use.money, sourcePeriod != destinationPeriod
        else { throw DomainValidationError.invalidValue("funding move destination") }
        guard let zone = DomainTimeZone.zone(for: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        self.basis = basis; self.cutoff = cutoff; self.currency = currency
        self.sourceBudget = sourceBudget; self.sourcePeriod = sourcePeriod
        self.destinationBudget = destinationBudget; self.destinationPeriod = destinationPeriod
        self.use = use; self.destination = destination; self.timeZoneIdentifier = zone.identifier
    }
}
