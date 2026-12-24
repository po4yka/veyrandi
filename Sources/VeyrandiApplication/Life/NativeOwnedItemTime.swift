public import VeyrandiCore

public struct NativeOwnedItemTime: Hashable, Sendable {
    public let hours: ExactRational?
    public let isEstimate: Bool
    public let amount: Money
    public let days: Int
    public let ended: Bool

    public var today: ExactRational? { hours(onDay: days) }

    public func hours(onDay day: Int) -> ExactRational? { NativeLifeTime.share(hours, of: max(day, 1)) }

    public static func make(
        _ item: NativeOwnedItem, ledger: LedgerBook, today: FinancialDate, lifeTime: NativeLifeTime?
    ) throws -> NativeOwnedItemTime? {
        guard let purchase = NativeOwnedItems.purchase(item, ledger: ledger),
            purchase.day <= today, let amount = try kept(item, of: purchase.amount, in: ledger, through: today),
            amount.isPositive
        else { return nil }
        let start = item.acquired ?? purchase.day
        let end = min(item.lastDay ?? today, today)
        guard start <= end else { return nil }
        return .init(
            hours: lifeTime?.hours(ExactRational(amount.amount), in: amount.currency, on: purchase.day),
            isEstimate: lifeTime?.rate(on: purchase.day)?.currency != amount.currency, amount: amount,
            days: start.days(to: end) + 1,
            ended: item.lastDay.map { $0 <= today } ?? false)
    }

    private static func kept(
        _ item: NativeOwnedItem, of amount: Money, in ledger: LedgerBook, through today: FinancialDate
    ) throws -> Money? {
        guard let event = item.purchase.flatMap({ ledger.event(id: $0.event) }),
            event.components.first(where: { $0.purpose == .expense })?.id == item.purchase?.component
        else { return amount }
        return try NativePurchaseRefund.remaining(of: event, in: ledger, through: today)
    }
}
