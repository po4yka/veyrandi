public import Foundation

public enum SubscriptionKind: String, Hashable, Sendable, CaseIterable {
    case video, music, cloudStorage, mobile, internet, software, learning, fitness, food, transport, insurance, other

    public var allowsOverlap: Bool { self != .other && self != .insurance }
}

public struct SubscriptionUsageAnswer: Hashable, Sendable {
    public let inUse: Bool
    public let day: FinancialDate

    public init(inUse: Bool, day: FinancialDate) {
        self.inUse = inUse
        self.day = day
    }
}

public enum SubscriptionReminder: Hashable, Sendable {
    case standard
    case off
    case daysBefore(Int)

    public static let maximumDays = 30
}

public struct SubscriptionCancellation: Hashable, Sendable {
    public let day: FinancialDate
    public let previousEnd: FinancialDate
    public let reversible: Bool

    public init(day: FinancialDate, previousEnd: FinancialDate, reversible: Bool) throws {
        guard previousEnd >= day else { throw DomainValidationError.invalidValue("subscription cancellation") }
        self.day = day
        self.previousEnd = previousEnd
        self.reversible = reversible
    }
}

public struct SubscriptionProfile: Hashable, Sendable {
    public let kind: SubscriptionKind
    public let service: String?
    public let paymentAccount: ScopedReference<Account>?
    public let category: ScopedReference<Category>?
    public let website: URL?
    public let usage: SubscriptionUsageAnswer?
    public let reminder: SubscriptionReminder
    public let cancellation: SubscriptionCancellation?
    public var cancelOn: FinancialDate? { cancellation?.day }

    public init(
        kind: SubscriptionKind = .other, service: String? = nil, paymentAccount: ScopedReference<Account>? = nil,
        category: ScopedReference<Category>? = nil, website: URL? = nil, usage: SubscriptionUsageAnswer? = nil,
        reminder: SubscriptionReminder = .standard, cancellation: SubscriptionCancellation? = nil
    ) throws {
        if let service, service.wholeMatch(of: /[a-z0-9-]{1,64}/) == nil {
            throw DomainValidationError.invalidValue("subscription service")
        }
        if let website {
            guard website.scheme?.lowercased() == "https", website.host?.isEmpty == false,
                website.absoluteString.count <= 2_000
            else { throw DomainValidationError.invalidValue("subscription website") }
        }
        if case .daysBefore(let days) = reminder, !(0...SubscriptionReminder.maximumDays).contains(days) {
            throw DomainValidationError.outOfRange("subscription reminder")
        }
        self.kind = kind
        self.service = service
        self.paymentAccount = paymentAccount
        self.category = category
        self.website = website
        self.usage = usage
        self.reminder = reminder
        self.cancellation = cancellation
    }

    public static let empty = Self.plain()

    private static func plain() -> Self {
        do { return try Self() } catch { preconditionFailure("plain subscription profile: \(error)") }
    }

    public func with(
        kind: SubscriptionKind? = nil, website: URL?? = nil, usage: SubscriptionUsageAnswer?? = nil,
        reminder: SubscriptionReminder? = nil, cancellation: SubscriptionCancellation?? = nil
    ) throws -> Self {
        try .init(
            kind: kind ?? self.kind, service: service, paymentAccount: paymentAccount, category: category,
            website: website ?? self.website, usage: usage ?? self.usage, reminder: reminder ?? self.reminder,
            cancellation: cancellation ?? self.cancellation)
    }

    public func referencing(
        paymentAccount: ScopedReference<Account>?, category: ScopedReference<Category>?
    ) throws -> Self {
        try .init(
            kind: kind, service: service, paymentAccount: paymentAccount, category: category, website: website,
            usage: usage, reminder: reminder, cancellation: cancellation)
    }

    public static func website(from text: String) throws -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let candidate = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: candidate), url.scheme?.lowercased() == "https", url.host?.contains(".") == true
        else { throw DomainValidationError.invalidValue("subscription website") }
        return url
    }
}
