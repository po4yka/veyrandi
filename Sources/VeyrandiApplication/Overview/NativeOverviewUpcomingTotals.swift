public import VeyrandiCore

extension NativeOverviewProjection {
    /// Recorded future actuals are not unpaid schedules. Distinct currencies never share one total.
    public static func upcomingTotals(_ items: [NativeOverviewUpcoming]) throws -> [Money]? {
        let scheduled = items.filter { $0.kind == .subscription }
        guard scheduled.allSatisfy({ $0.amount != nil }) else { return nil }
        var totals: [Currency: Money] = [:]
        for item in scheduled {
            guard let money = item.amount else { throw DomainValidationError.invalidState("scheduled amount") }
            totals[money.currency] = try (totals[money.currency] ?? Money(.zero, currency: money.currency)).adding(
                money)
        }
        return totals.values.sorted { $0.currency.code < $1.currency.code }
    }
}
