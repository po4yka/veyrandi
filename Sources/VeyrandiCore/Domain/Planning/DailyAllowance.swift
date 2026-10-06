public struct DailyAllowanceResult: Hashable, Sendable {
    public let days: Int
    public let allowance: ExactQuantity?
    public let deficit: Money
}

public enum DailyAllowance {
    public static func evaluate(
        capacity: Money, today: FinancialDate, period: FinancialDateRange
    ) throws -> DailyAllowanceResult {
        let deficit = try capacity.isNegative ? capacity.negated() : Money(.zero, currency: capacity.currency)
        let start = max(today, period.start)
        guard start <= period.end else { return DailyAllowanceResult(days: 0, allowance: nil, deficit: deficit) }
        let days = start.days(to: period.end) + 1
        let available = capacity.isNegative ? Money(.zero, currency: capacity.currency) : capacity
        let allowance = try MoneyCalculations.quotient(available, by: ExactDecimal(integer: Int64(days)))
        return DailyAllowanceResult(days: days, allowance: allowance, deficit: deficit)
    }
}
