import Foundation
public import VeyrandiCore

public struct NativeTripDay: Hashable, Sendable {
    public let available: Money
    public let over: Money?
    public let later: Money?

    static func calculate(
        trip: NativeOverviewTrip, on day: FinancialDate, before: ExactRational, during: ExactRational,
        even: ExactRational = .zero
    ) throws -> Self? {
        let (dates, budget) = (trip.definition.dates, trip.definition.budget)
        guard !trip.isClosed, budget.isPositive, dates.contains(day) else { return nil }
        let capacity = try ExactRational(budget.amount).subtracting(before)
        let share = try DailyAllowance.evaluate(
            capacity: .init(value: capacity.subtracting(even), unit: .money(budget.currency)), today: day,
            period: dates)
        guard let allowance = share.allowance else { return nil }
        let open = try allowance.value.subtracting(during.subtracting(even))
        let left = try nonnegative(capacity.subtracting(during))
        let available = try nonnegative(open).compared(to: left) == .orderedDescending ? left : nonnegative(open)
        func money(_ value: ExactRational) throws -> Money {
            try MoneyCalculations.quantize(
                .init(value: value, unit: .money(budget.currency)), using: .init(scale: budget.currency.minorUnits)
            ).money
        }
        let over = try money(nonnegative(open.negated()))
        let later = ExactRational(ExactDecimal(integer: Int64(share.days - 1)))
        return .init(
            available: try money(available), over: over.isZero ? nil : over,
            later: later.isZero ? nil : try money(left.subtracting(available).divided(by: later)))
    }

    private static func nonnegative(_ value: ExactRational) -> ExactRational { value.isNegative ? .zero : value }
}
