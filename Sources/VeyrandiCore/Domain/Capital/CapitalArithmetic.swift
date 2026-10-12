import Foundation

enum CapitalArithmetic {
    static func rational(_ integer: Int) throws -> ExactRational { ExactRational(try ExactDecimal(String(integer))) }
    static func minimum(_ first: ExactRational, _ second: ExactRational) throws -> ExactRational {
        try first.compared(to: second) == .orderedDescending ? second : first
    }
    static func positive(_ value: ExactRational) -> ExactRational { value.isNegative ? .zero : value }
    static func money(
        _ value: ExactRational, currency: Currency,
        rounding: DecimalRounding = .halfEven
    ) throws -> Money {
        try MoneyCalculations.quantize(
            ExactQuantity(value: value, unit: .money(currency)),
            using: DecimalQuantization(scale: currency.minorUnits, rounding: rounding)
        ).money
    }
    static func monthEnd(_ date: FinancialDate) -> Bool {
        (try? FinancialDate(year: date.year, month: date.month, day: date.day + 1)) == nil
    }
    static func inputs(_ events: [LedgerEvent]) throws -> [CalculationInputRevision] {
        try events.flatMap { event in
            let record = try FinancialInputCapture.record(
                ScopedReference(spaceID: event.metadata.spaceID, id: event.id),
                metadata: event.metadata, values: [.date(name: "financialDate", value: event.dates.financialDate)])
            return try [record]
                + event.components.map { component in
                    try FinancialInputCapture.record(
                        ScopedReference(spaceID: component.metadata.spaceID, id: component.id),
                        metadata: component.metadata, values: [.money(name: "amount", value: component.amount)])
                }
                + event.movements.map { movement in
                    try FinancialInputCapture.record(
                        ScopedReference(spaceID: movement.metadata.spaceID, id: movement.id),
                        metadata: movement.metadata, values: [.money(name: "amount", value: movement.amount)])
                }
        }
    }
    static func inputs<T: CapitalReadRecord>(_ values: [T]) throws -> [CalculationInputRevision] {
        try values.map { value in
            try FinancialInputCapture.record(
                ScopedReference(spaceID: value.metadata.spaceID, id: value.id), metadata: value.metadata)
        }
    }
    static func scoped<T: CapitalReadRecord>(_ values: [T], space: SpaceID) throws {
        try PlanningValidation.unique(values.map(\.id))
        for value in values { try value.metadata.require(spaceID: space) }
    }
}

public enum CapitalDayCount {
    /// Accrual includes start and excludes end. actual365 is ACT/365 Fixed.
    public static func yearFraction(
        from start: FinancialDate, to end: FinancialDate,
        convention: DepositDayCount
    ) throws -> ExactRational {
        guard start <= end else { throw DomainValidationError.outOfRange("accrual dates") }
        switch convention {
        case .actual365:
            return try CapitalArithmetic.rational(start.days(to: end)).divided(by: CapitalArithmetic.rational(365))
        case .actual360:
            return try CapitalArithmetic.rational(start.days(to: end)).divided(by: CapitalArithmetic.rational(360))
        case .thirty360ISDA, .thirtyE360, .thirtyU360:
            let days = adjustedDays(start, end, convention)
            let numerator = 360 * (end.year - start.year) + 30 * (end.month - start.month) + days.1 - days.0
            return try CapitalArithmetic.rational(numerator).divided(by: CapitalArithmetic.rational(360))
        }
    }

    private static func adjustedDays(
        _ start: FinancialDate, _ end: FinancialDate,
        _ convention: DepositDayCount
    ) -> (Int, Int) {
        switch convention {
        case .thirtyE360: return (min(start.day, 30), min(end.day, 30))
        case .thirty360ISDA:
            return (min(start.day, 30), end.day == 31 && start.day >= 30 ? 30 : end.day)
        case .thirtyU360:
            let febStart = start.month == 2 && CapitalArithmetic.monthEnd(start)
            let febEnd = end.month == 2 && CapitalArithmetic.monthEnd(end)
            let first = febStart ? 30 : min(start.day, 30)
            let last = (febStart && febEnd) || (end.day == 31 && first >= 30) ? 30 : end.day
            return (first, last)
        case .actual365, .actual360: return (start.day, end.day)
        }
    }
}

protocol CapitalReadRecord: DomainEntity {
    var id: EntityID<Self> { get }
    var metadata: RecordMetadata { get }
}
extension DebtTerms: CapitalReadRecord {}
extension DebtSettlement: CapitalReadRecord {}
extension LedgerEvent: CapitalReadRecord {}
extension DepositTerms: CapitalReadRecord {}
extension AssetMovement: CapitalReadRecord {}
extension CorporateAction: CapitalReadRecord {}
extension CostLot: CapitalReadRecord {}
extension LotDisposal: CapitalReadRecord {}
extension PriceObservation: CapitalReadRecord {}
extension Debt: CapitalReadRecord {}
extension AssetPosition: CapitalReadRecord {}
extension AccountUnit: CapitalReadRecord {}
extension Asset: CapitalReadRecord {}
extension DepositAgreement: CapitalReadRecord {}
extension Trade: CapitalReadRecord {}
