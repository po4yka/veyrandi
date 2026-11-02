import Foundation

/// An immutable review of received cash. The trusted adapter checks the complete basis before execution.
public struct ReceivedCashAssignment: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let currency: Currency
    public let allocation: FundingAllocation
    public let timeZoneIdentifier: String
    public init(
        basis: CalculationReadBasis, cutoff: FinancialDate, currency: Currency, allocation: FundingAllocation,
        timeZoneIdentifier: String
    ) throws {
        try allocation.metadata.require(spaceID: basis.spaceID)
        try allocation.assignment.money.require(currency: currency)
        self.basis = basis; self.cutoff = cutoff; self.currency = currency; self.allocation = allocation
        guard let zone = DomainTimeZone.zone(for: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        self.timeZoneIdentifier = zone.identifier
    }
    func requireCurrentDay(at instant: Date) throws {
        guard let today = try DomainTimeZone.day(of: instant, in: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        guard today == cutoff else {
            throw DomainValidationError.invalidState("funding assignment review date changed")
        }
    }

}
