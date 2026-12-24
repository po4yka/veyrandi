import Foundation
public import VeyrandiCore

public struct NativeSubscriptionCharge: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    public let date: FinancialDate
    public let amount: Money
    public var isEstimate = false

    public var id: String {
        "\(subscriptionID.rawValue.uuidString)/" + NativeSubscriptionPlan.dayKey(date)
    }
}

public struct NativeSubscriptionPlanGap: Hashable, Sendable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    public let date: FinancialDate
}

public struct NativeSubscriptionPlanMonth: Hashable, Sendable, Identifiable {
    public let start: FinancialDate
    public let end: FinancialDate
    public let total: Money
    public let charges: [NativeSubscriptionCharge]
    public let hasGap: Bool

    public var id: String { NativeSubscriptionPlan.monthKey(start) }

    public var largestCharge: NativeSubscriptionCharge? {
        charges.max { $0.amount.amount < $1.amount.amount }
    }
}

public struct NativeSubscriptionPriceChange: Hashable, Sendable {
    public let day: FinancialDate
    public let oldPrice: Money
    public let newPrice: Money
}

public struct NativeSubscriptionPlanRow: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    public internal(set) var total: Money
    public internal(set) var chargeCount: Int
    public let firstCharge: FinancialDate?
    public let lastCharge: FinancialDate?
    public internal(set) var share: ExactRational?
    public internal(set) var percent: Int?
    public internal(set) var charges: [NativeSubscriptionCharge]
    public let priceChanges: [NativeSubscriptionPriceChange]
    public let endsOn: FinancialDate?
    public let hasGap: Bool
    public var cancelled = false

    public var id: EntityID<Subscription> { subscriptionID }
}

public struct NativeSubscriptionOtherCurrencyRow: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    public let total: Money?
    public let chargeCount: Int

    public var id: EntityID<Subscription> { subscriptionID }
}

public enum NativeSubscriptionMonthPeak: Hashable, Sendable {
    case sameEachMonth
    case largest(NativeSubscriptionPlanMonth)
    case tied(count: Int, amount: Money)
}

public enum NativeSubscriptionRadialAvailability: Hashable, Sendable {
    case available
    case needsThree(have: Int)
}

public struct NativeSubscriptionPlan: Hashable, Sendable {
    public let window: FinancialDateRange
    public let currency: Currency?
    public let months: [NativeSubscriptionPlanMonth]
    public let rows: [NativeSubscriptionPlanRow]
    public let otherCurrency: [NativeSubscriptionOtherCurrencyRow]
    public let gaps: [NativeSubscriptionPlanGap]
    public let endsOn: FinancialDate?
    public let total: Money?
    public let chargeCount: Int
    public let averageMonth: ExactQuantity?
    public let peak: NativeSubscriptionMonthPeak?
    public let radial: NativeSubscriptionRadialAvailability
    public var cancelled = false

    public var isComplete: Bool { gaps.isEmpty }
    public var hasPlottedCharges: Bool { chargeCount > 0 }

    public func month(_ key: String) -> NativeSubscriptionPlanMonth? { months.first { $0.id == key } }
}

extension NativeSubscriptionPlan {
    public static func monthKey(_ date: FinancialDate) -> String {
        String(format: "%04d-%02d", date.year, date.month)
    }

    public static func dayKey(_ date: FinancialDate) -> String {
        String(format: "%04d-%02d-%02d", date.year, date.month, date.day)
    }
}
