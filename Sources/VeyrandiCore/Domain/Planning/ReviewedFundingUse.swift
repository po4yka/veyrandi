import Foundation

/// A standalone immutable review releases reserved money or links it to one accepted actual.
public struct ReviewedFundingUse: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let currency: Currency
    public let budget: ScopedReference<Budget>
    public let period: ScopedReference<BudgetPeriod>
    public let use: FundingUse
    public let timeZoneIdentifier: String

    public init(
        basis: CalculationReadBasis, cutoff: FinancialDate, currency: Currency, budget: ScopedReference<Budget>,
        period: ScopedReference<BudgetPeriod>, use: FundingUse,
        timeZoneIdentifier: String
    ) throws {
        try budget.require(spaceID: basis.spaceID); try period.require(spaceID: basis.spaceID)
        try use.metadata.require(spaceID: basis.spaceID)
        try use.money.require(currency: currency)
        if case .reassigned = use.kind {
            throw DomainValidationError.invalidValue("funding use requires destination review")
        }
        guard let zone = TimeZone(identifier: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        self.basis = basis; self.cutoff = cutoff; self.currency = currency; self.use = use
        self.budget = budget; self.period = period
        self.timeZoneIdentifier = zone.identifier
    }

    func requireCurrentDay(at instant: Date) throws {
        guard let zone = TimeZone(identifier: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day,
            try FinancialDate(year: year, month: month, day: day) == cutoff
        else { throw DomainValidationError.invalidState("funding use review date changed") }
    }
}
