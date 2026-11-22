import Foundation
import VeyrandiCore

struct LedgerWireDateRange: Codable {
    let start: LedgerWireDay
    let end: LedgerWireDay
    init(_ value: FinancialDateRange) { start = .init(value.start); end = .init(value.end) }
    func value() throws -> FinancialDateRange { try .init(start: start.value(), end: end.value()) }
}
enum LedgerWireRecurrenceSchedule: Codable {
    case daily(Int), weekly(Int, [Int]), monthly(Int, Int), yearly(Int, Int, Int), interval(Int)
    init(_ value: RecurrenceSchedule) {
        switch value {
        case .daily(let every): self = .daily(every)
        case .weekly(let every, let days): self = .weekly(every, days.sorted())
        case .monthly(let every, let day): self = .monthly(every, day)
        case .yearly(let every, let month, let day): self = .yearly(every, month, day)
        case .interval(let days): self = .interval(days)
        }
    }
    func value() throws -> RecurrenceSchedule {
        let result: RecurrenceSchedule
        switch self {
        case .daily(let every): result = .daily(every: every)
        case .weekly(let every, let days):
            guard Set(days).count == days.count else { throw LedgerPersistenceError.invalidArchive }
            result = .weekly(every: every, weekdays: Set(days))
        case .monthly(let every, let day): result = .monthly(every: every, day: day)
        case .yearly(let every, let month, let day): result = .yearly(every: every, month: month, day: day)
        case .interval(let days): result = .interval(days: days)
        }
        try result.validate(); return result
    }
}
struct LedgerWireSubscriptionRecurrence: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let dates: LedgerWireDateRange
    let anchor: LedgerWireDay
    let schedule: LedgerWireRecurrenceSchedule
    let zone: String
    let hour: Int?
    let minute: Int?
    let missingDay: String
    let pauses: [LedgerWireDateRange]
    init(_ value: AnchoredRecurrenceTerms) {
        id = value.terms.id.rawValue; metadata = .init(value.terms.metadata); dates = .init(value.terms.effective)
        anchor = .init(value.anchor); schedule = .init(value.terms.settings.schedule)
        zone = value.terms.settings.clock.timeZoneIdentifier; hour = value.terms.settings.clock.hour
        minute = value.terms.settings.clock.minute; missingDay = value.terms.settings.missingDay.rawValue
        pauses = value.terms.pauses.map(LedgerWireDateRange.init)
    }
    func value() throws -> AnchoredRecurrenceTerms {
        guard let policy = MissingDayPolicy(rawValue: missingDay) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            terms: .init(
                id: .init(id), metadata: metadata.value(), effective: dates.value(),
                settings: .init(
                    schedule: schedule.value(), clock: .init(timeZoneIdentifier: zone, hour: hour, minute: minute),
                    missingDay: policy), pauses: pauses.map { try $0.value() }), anchor: anchor.value())
    }
}
struct LedgerWireSubscriptionTerms: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let subscription: LedgerWireReference
    let dates: LedgerWireDateRange
    let currency: String
    let low: LedgerWireMoney?
    let target: LedgerWireMoney?
    let high: LedgerWireMoney?
    init(_ value: SubscriptionTerms) {
        id = value.id.rawValue; metadata = .init(value.metadata); subscription = .init(value.subscription)
        currency = value.currency.code
        dates = .init(value.effective); low = value.charge.low.map(LedgerWireMoney.init)
        target = value.charge.target.map(LedgerWireMoney.init); high = value.charge.high.map(LedgerWireMoney.init)
    }
    func value() throws -> SubscriptionTerms {
        return try .init(
            id: .init(id), metadata: metadata.value(), subscription: subscription.value(),
            effective: dates.value(), currency: Currency(code: currency),
            charge: .init(low: low?.value(), target: target?.value(), high: high?.value()))
    }
}
struct LedgerWireSubscriptionAccess: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let subscription: LedgerWireReference
    let dates: LedgerWireDateRange
    let kind: String
    init(_ value: ServiceInterval) {
        id = value.id.rawValue; metadata = .init(value.metadata); subscription = .init(value.subscription)
        dates = .init(value.dates); kind = value.kind.rawValue
    }
    func value() throws -> ServiceInterval {
        guard let service = ServiceIntervalKind(rawValue: kind) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(), subscription: subscription.value(),
            dates: dates.value(), kind: service)
    }
}
struct LedgerWireSubscriptionActualLink: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let subscription: LedgerWireReference
    let actual: LedgerWireReference
    let share: LedgerWireMoney

    init(_ value: SubscriptionActualLink) {
        id = value.id.rawValue; metadata = .init(value.metadata); subscription = .init(value.subscription)
        actual = .init(value.actual); share = .init(value.share)
    }

    func value() throws -> SubscriptionActualLink {
        try .init(
            id: .init(id), metadata: metadata.value(), subscription: subscription.value(),
            actual: actual.value(), share: share.value())
    }
}

struct LedgerWireSubscription: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let recurrence: LedgerWireReference
    let counterparty: LedgerWireReference?
    let profile: LedgerWireSubscriptionProfile
    let ruleID: UUID
    let ruleMetadata: LedgerWireMetadata
    let ruleName: String
    let ruleTerms: [LedgerWireReference]
    let recurrences: [LedgerWireSubscriptionRecurrence]
    let terms: [LedgerWireSubscriptionTerms]
    let access: [LedgerWireSubscriptionAccess]
    let actualLinks: [LedgerWireSubscriptionActualLink]
    let currency: String
    let horizon: LedgerWireDateRange
    init(_ value: SubscriptionPlan) {
        id = value.subscription.id.rawValue; metadata = .init(value.subscription.metadata)
        name = value.subscription.name; recurrence = .init(value.subscription.recurrence)
        counterparty = value.subscription.counterparty.map(LedgerWireReference.init)
        profile = .init(value.subscription.profile)
        ruleID = value.rule.id.rawValue; ruleMetadata = .init(value.rule.metadata); ruleName = value.rule.name
        ruleTerms = value.rule.terms.map(LedgerWireReference.init)
        recurrences = value.recurrences.map(LedgerWireSubscriptionRecurrence.init)
        terms = value.terms.map(LedgerWireSubscriptionTerms.init)
        access = value.access.map(LedgerWireSubscriptionAccess.init)
        actualLinks = value.actualLinks.map(LedgerWireSubscriptionActualLink.init)
        currency = value.reportingCurrency.code; horizon = .init(value.horizon)
    }
    func value() throws -> SubscriptionPlan {
        try .init(
            subscription: .init(
                id: .init(id), metadata: metadata.value(), name: name,
                recurrence: recurrence.value(), counterparty: counterparty?.value(), profile: profile.value()),
            rule: .init(
                id: .init(ruleID), metadata: ruleMetadata.value(), name: ruleName, terms: ruleTerms.map { $0.value() }),
            recurrences: recurrences.map { try $0.value() }, terms: terms.map { try $0.value() },
            access: access.map { try $0.value() }, reportingCurrency: Currency(code: currency),
            horizon: horizon.value(),
            actualLinks: actualLinks.map { try $0.value() }
        )
    }
}

struct LedgerWireSubscriptionProfile: Codable {
    let kind: String
    let paymentAccount: LedgerWireReference?
    let category: LedgerWireReference?
    struct Usage: Codable {
        let inUse: Bool
        let day: LedgerWireDay
    }
    let website: String?
    let usage: Usage?
    /// `standard`, `off`, or a whole number of days before a charge.
    let reminder: String
    struct Cancellation: Codable {
        let day: LedgerWireDay
        let previousEnd: LedgerWireDay
        let reversible: Bool
    }
    let cancellation: Cancellation?

    init(_ value: SubscriptionProfile) {
        cancellation = value.cancellation.map {
            .init(day: .init($0.day), previousEnd: .init($0.previousEnd), reversible: $0.reversible)
        }
        kind = value.kind.rawValue
        paymentAccount = value.paymentAccount.map(LedgerWireReference.init)
        category = value.category.map(LedgerWireReference.init)
        website = value.website?.absoluteString
        usage = value.usage.map { Usage(inUse: $0.inUse, day: LedgerWireDay($0.day)) }
        reminder =
            switch value.reminder {
            case .standard: "standard"
            case .off: "off"
            case .daysBefore(let days): String(days)
            }
    }

    func value() throws -> SubscriptionProfile {
        guard let kind = SubscriptionKind(rawValue: kind) else { throw LedgerPersistenceError.invalidArchive }
        let usage = try self.usage.map { SubscriptionUsageAnswer(inUse: $0.inUse, day: try $0.day.value()) }
        // A stored website that no longer reads as a URL is damage, not an empty field.
        let url = try website.map { text in
            guard let url = URL(string: text) else { throw LedgerPersistenceError.invalidArchive }
            return url
        }
        let reminder: SubscriptionReminder
        switch self.reminder {
        case "standard": reminder = .standard
        case "off": reminder = .off
        default:
            guard let days = Int(self.reminder) else { throw LedgerPersistenceError.invalidArchive }
            reminder = .daysBefore(days)
        }
        return try .init(
            kind: kind, paymentAccount: paymentAccount?.value(), category: category?.value(), website: url,
            usage: usage, reminder: reminder,
            cancellation: try cancellation.map {
                try SubscriptionCancellation(
                    day: $0.day.value(), previousEnd: $0.previousEnd.value(), reversible: $0.reversible)
            })
    }
}
