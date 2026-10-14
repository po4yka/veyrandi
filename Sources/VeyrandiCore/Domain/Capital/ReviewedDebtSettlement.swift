public import Foundation

/// A local accounting review. It carries no lender or provider execution authority.
public struct ReviewedDebtSettlement: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let source: DebtPlan
    public let event: LedgerEvent
    public let settlement: DatedDebtSettlement
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public let confirmedOverpayment: Bool

    public init(
        basis: CalculationReadBasis, source: DebtPlan, event: LedgerEvent, settlement: DatedDebtSettlement,
        cutoff: FinancialDate, timeZoneIdentifier: String, confirmedOverpayment: Bool
    ) throws {
        try source.debt.metadata.require(spaceID: basis.spaceID)
        try event.metadata.require(spaceID: basis.spaceID)
        try settlement.settlement.metadata.require(spaceID: basis.spaceID)
        guard settlement.settlement.debt.id == source.debt.id,
            settlement.date == event.dates.financialDate,
            settlement.date >= source.opened, settlement.date <= cutoff,
            case .payment(let reference) = settlement.settlement.kind,
            event.components.contains(where: { $0.id == reference.id }),
            let zone = TimeZone(identifier: timeZoneIdentifier)
        else { throw DomainValidationError.invalidValue("debt repayment review") }
        self.basis = basis; self.source = source; self.event = event; self.settlement = settlement
        self.cutoff = cutoff; self.timeZoneIdentifier = zone.identifier
        self.confirmedOverpayment = confirmedOverpayment
    }

    public func requireCurrentDay(at instant: Date) throws {
        guard let zone = TimeZone(identifier: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("debt financial timezone")
        }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day,
            try FinancialDate(year: year, month: month, day: day) == cutoff
        else { throw DomainValidationError.invalidState("debt repayment review date changed") }
    }
}
