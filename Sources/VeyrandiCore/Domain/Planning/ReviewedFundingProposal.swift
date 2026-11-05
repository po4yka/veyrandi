import Foundation

/// One reviewed confirmation writes every selected amount of a funding proposal.
public struct ReviewedFundingProposal: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let currency: Currency
    public let allocations: [FundingAllocation]
    public let timeZoneIdentifier: String

    public init(
        basis: CalculationReadBasis, cutoff: FinancialDate, currency: Currency, allocations: [FundingAllocation],
        timeZoneIdentifier: String
    ) throws {
        guard !allocations.isEmpty else { throw DomainValidationError.missingReference("funding proposal amount") }
        try PlanningValidation.unique(allocations.map(\.id))
        for allocation in allocations {
            try allocation.metadata.require(spaceID: basis.spaceID)
            try allocation.assignment.money.require(currency: currency)
        }
        guard let zone = DomainTimeZone.zone(for: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        self.basis = basis; self.cutoff = cutoff; self.currency = currency; self.allocations = allocations
        self.timeZoneIdentifier = zone.identifier
    }
}
