import Foundation
public import VeyrandiCore

/// One planned charge of a subscription inside the 12-month window. The amount is the exact price of the
/// effective terms; nothing is converted or rounded.
public struct NativeSubscriptionCharge: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    public let date: FinancialDate
    public let amount: Money

    public var id: String {
        "\(subscriptionID.rawValue.uuidString)/" + NativeSubscriptionPlan.dayKey(date)
    }
}

/// A charge date that has no effective terms or no price. It is a gap, never a zero.
public struct NativeSubscriptionPlanGap: Hashable, Sendable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    public let date: FinancialDate
}

/// One calendar month of the window with the exact total of its planned charges.
public struct NativeSubscriptionPlanMonth: Hashable, Sendable, Identifiable {
    public let start: FinancialDate
    public let end: FinancialDate
    public let total: Money
    /// The charges of the month by date, then name.
    public let charges: [NativeSubscriptionCharge]
    /// A charge date of this month has no price, so the total is only a known subtotal.
    public let hasGap: Bool

    /// The key `yyyy-MM` of the month, for selection and accessibility identifiers.
    public var id: String { NativeSubscriptionPlan.monthKey(start) }

    /// The largest charge of the month; the earliest one wins a tie.
    public var largestCharge: NativeSubscriptionCharge? {
        charges.max { $0.amount.amount < $1.amount.amount }
    }
}

/// A price change inside the window: the first day of the new terms and the old and the new price.
public struct NativeSubscriptionPriceChange: Hashable, Sendable {
    public let day: FinancialDate
    public let oldPrice: Money
    public let newPrice: Money
}

/// The 12-month plan of one subscription in the plot currency.
public struct NativeSubscriptionPlanRow: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    /// The exact total of the planned charges in the window.
    public let total: Money
    public let chargeCount: Int
    public let firstCharge: FinancialDate?
    public let lastCharge: FinancialDate?
    /// The exact share of the 12-month total, for the detail. Zero when the priced plan costs nothing; `nil` when
    /// no charge of this subscription has a price: an unknown price is not a zero share.
    public let share: ExactRational?
    /// The whole percent that adds up to 100 with the other priced rows by the largest remainder.
    public let percent: Int?
    public let charges: [NativeSubscriptionCharge]
    public let priceChanges: [NativeSubscriptionPriceChange]
    /// The last day on which this subscription can charge, when that is before the end of the window.
    public let endsOn: FinancialDate?
    /// A charge date of this subscription has no price, so the total is only a known subtotal.
    public let hasGap: Bool

    public var id: EntityID<Subscription> { subscriptionID }
}

/// A subscription whose price terms are not in the plot currency. It stays out of the plot and the total, and
/// no conversion is invented.
public struct NativeSubscriptionOtherCurrencyRow: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    /// The 12-month planned amount in the original currency; `nil` when the terms mix currencies or a charge
    /// date has no price.
    public let total: Money?
    public let chargeCount: Int

    public var id: EntityID<Subscription> { subscriptionID }
}

/// What the readout says about the largest month at rest.
public enum NativeSubscriptionMonthPeak: Hashable, Sendable {
    case sameEachMonth
    case largest(NativeSubscriptionPlanMonth)
    case tied(count: Int, amount: Money)
}

/// By subscription needs three spokes at least.
public enum NativeSubscriptionRadialAvailability: Hashable, Sendable {
    case available
    case needsThree(have: Int)
}

/// The planned charges of the active subscriptions for the 12 calendar months after the month of today, from
/// the schedules and the effective terms (DESIGN.md section 5, subscription plan). Every amount is exact.
public struct NativeSubscriptionPlan: Hashable, Sendable {
    public let window: FinancialDateRange
    /// The currency of the plot; `nil` when there is no active subscription.
    public let currency: Currency?
    /// Twelve months from the first month of the window.
    public let months: [NativeSubscriptionPlanMonth]
    /// The subscriptions with a planned charge in the window, largest 12-month total first.
    public let rows: [NativeSubscriptionPlanRow]
    public let otherCurrency: [NativeSubscriptionOtherCurrencyRow]
    public let gaps: [NativeSubscriptionPlanGap]
    /// Set when every plotted subscription ends inside the window: the months after it hold no charges.
    public let endsOn: FinancialDate?
    public let total: Money?
    public let chargeCount: Int
    /// The total divided by 12, exact. The page quantizes it at display only.
    public let averageMonth: ExactQuantity?
    public let peak: NativeSubscriptionMonthPeak?
    public let radial: NativeSubscriptionRadialAvailability

    public var isComplete: Bool { gaps.isEmpty }
    public var hasPlottedCharges: Bool { chargeCount > 0 }

    public func month(_ key: String) -> NativeSubscriptionPlanMonth? { months.first { $0.id == key } }
}

extension NativeSubscriptionPlan {
    /// The key `yyyy-MM` of a month.
    public static func monthKey(_ date: FinancialDate) -> String {
        String(format: "%04d-%02d", date.year, date.month)
    }

    /// The key `yyyy-MM-dd` of a day.
    public static func dayKey(_ date: FinancialDate) -> String {
        String(format: "%04d-%02d-%02d", date.year, date.month, date.day)
    }
}
