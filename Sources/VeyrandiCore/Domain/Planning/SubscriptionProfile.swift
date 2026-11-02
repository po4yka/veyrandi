public import Foundation

/// The stored type of a subscription. A service template sets it; a custom subscription starts as other.
public enum SubscriptionKind: String, Hashable, Sendable, CaseIterable {
    case video, music, cloudStorage, mobile, internet, software, learning, fitness, food, transport, insurance, other

    /// Duplicates of these types are normal, so they never form an overlap.
    public var allowsOverlap: Bool { self != .other && self != .insurance }
}

/// The last answer of the person to "Still using this?", with the day of the answer.
public struct SubscriptionUsageAnswer: Hashable, Sendable {
    public let inUse: Bool
    public let day: FinancialDate

    public init(inUse: Bool, day: FinancialDate) {
        self.inUse = inUse
        self.day = day
    }
}

/// When the app reminds the person before a charge of this subscription.
public enum SubscriptionReminder: Hashable, Sendable {
    /// The global lead time of the reminder settings.
    case standard
    case off
    case daysBefore(Int)

    public static let maximumDays = 30
}

/// Tracking facts of a subscription that are not money: none of them changes a charge, a payment, or a state.
public struct SubscriptionProfile: Hashable, Sendable {
    public let kind: SubscriptionKind
    /// The account that pays the charges, for payment exposure and account-expiry decision points.
    public let paymentAccount: ScopedReference<Account>?
    /// The merchant website. Only `https` addresses with a host are kept.
    public let website: URL?
    public let usage: SubscriptionUsageAnswer?
    public let reminder: SubscriptionReminder

    public init(
        kind: SubscriptionKind = .other, paymentAccount: ScopedReference<Account>? = nil, website: URL? = nil,
        usage: SubscriptionUsageAnswer? = nil, reminder: SubscriptionReminder = .standard
    ) throws {
        if let website {
            guard website.scheme?.lowercased() == "https", website.host?.isEmpty == false,
                website.absoluteString.count <= 2_000
            else { throw DomainValidationError.invalidValue("subscription website") }
        }
        if case .daysBefore(let days) = reminder, !(0...SubscriptionReminder.maximumDays).contains(days) {
            throw DomainValidationError.outOfRange("subscription reminder")
        }
        self.kind = kind
        self.paymentAccount = paymentAccount
        self.website = website
        self.usage = usage
        self.reminder = reminder
    }

    public static let empty = Self.plain()

    private static func plain() -> Self {
        // The plain profile has no website and a valid reminder, so it cannot fail.
        guard let value = try? Self() else { preconditionFailure("plain subscription profile") }
        return value
    }

    /// A copy with other values. A `nil` argument keeps the current value.
    public func with(
        kind: SubscriptionKind? = nil, paymentAccount: ScopedReference<Account>?? = nil, website: URL?? = nil,
        usage: SubscriptionUsageAnswer?? = nil, reminder: SubscriptionReminder? = nil
    ) throws -> Self {
        try .init(
            kind: kind ?? self.kind, paymentAccount: paymentAccount ?? self.paymentAccount,
            website: website ?? self.website, usage: usage ?? self.usage, reminder: reminder ?? self.reminder)
    }

    /// Reads a website that a person typed. A missing scheme becomes `https`; any other scheme is refused.
    public static func website(from text: String) throws -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let candidate = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: candidate), url.scheme?.lowercased() == "https", url.host?.contains(".") == true
        else { throw DomainValidationError.invalidValue("subscription website") }
        return url
    }
}
