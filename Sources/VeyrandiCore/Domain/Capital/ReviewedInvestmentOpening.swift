public import Foundation

/// A noncash correction of initial facts. It is not a trade or broker instruction.
public struct ReviewedInvestmentOpening: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let source: InvestmentHoldingPlan
    public let opening: PositionBasis
    public let costCurrency: Currency
    public let account: ScopedReference<Account>?
    public let openingLotID: EntityID<CostLot>
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public init(
        basis: CalculationReadBasis, source: InvestmentHoldingPlan, opening: PositionBasis,
        costCurrency: Currency, account: ScopedReference<Account>?, openingLotID: EntityID<CostLot>,
        cutoff: FinancialDate, timeZoneIdentifier: String
    ) throws {
        try source.position.metadata.require(spaceID: basis.spaceID)
        try account?.require(spaceID: basis.spaceID)
        try opening.cost?.require(currency: costCurrency)
        guard opening.asOf <= cutoff, let zone = TimeZone(identifier: timeZoneIdentifier),
            opening.quantity.isPositive || opening.cost == nil || opening.cost?.amount.isZero == true
        else { throw DomainValidationError.invalidValue("investment opening review") }
        self.basis = basis; self.source = source; self.opening = opening; self.costCurrency = costCurrency
        self.account = account; self.openingLotID = openingLotID; self.cutoff = cutoff
        self.timeZoneIdentifier = zone.identifier
    }
    public func requireCurrentDay(at instant: Date) throws {
        guard let zone = TimeZone(identifier: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("investment financial timezone")
        }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day,
            try FinancialDate(year: year, month: month, day: day) == cutoff
        else { throw DomainValidationError.invalidState("investment opening review date changed") }
    }
}
