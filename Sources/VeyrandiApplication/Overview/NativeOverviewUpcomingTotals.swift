public import VeyrandiCore

extension NativeOverviewUpcoming {
    public var isScheduledIncome: Bool { kind != .recorded && recordPurpose == .income }
    public var isScheduledPayment: Bool { kind != .recorded && !isScheduledIncome }
}

extension NativeOverviewProjection {
    public static func upcomingTotals(_ items: [NativeOverviewUpcoming]) throws -> [Money]? {
        let scheduled = items.filter(\.isScheduledPayment)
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
