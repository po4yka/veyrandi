public import Foundation
public import VeyrandiCore

/// Wait tiers by price in the reporting currency (F-261). The standard tiers are: below 25 no wait, from 25 one day,
/// from 100 seven days, from 500 thirty days. Each space can edit its tiers. A commitment can require more days; then
/// the larger value applies.
public struct NativeWaitTiers: Hashable, Sendable {
    public struct Row: Hashable, Sendable {
        public let from: ExactDecimal
        public let days: Int
        public init(from: ExactDecimal, days: Int) { self.from = from; self.days = days }
    }

    /// The rows in price order, smallest first. A price below the first row has no wait.
    public let rows: [Row]

    /// Each row starts above zero at a different price and waits 1 to 365 days; a higher price never waits less.
    public init(rows: [Row]) throws {
        let sorted = rows.sorted { $0.from < $1.from }
        guard sorted.count <= 12, sorted.allSatisfy({ $0.from > .zero && (1...365).contains($0.days) }),
            Set(sorted.map(\.from)).count == sorted.count,
            zip(sorted, sorted.dropFirst()).allSatisfy({ $0.days <= $1.days })
        else { throw DomainValidationError.invalidValue("wait tiers") }
        self.rows = sorted
    }

    public static let standard: NativeWaitTiers = {
        do {
            return try NativeWaitTiers(rows: [
                .init(from: ExactDecimal(integer: 25), days: 1), .init(from: ExactDecimal(integer: 100), days: 7),
                .init(from: ExactDecimal(integer: 500), days: 30),
            ])
        } catch { preconditionFailure("The standard wait tiers are valid.") }
    }()

    /// The days for an exact price in the currency of the tiers: the row with the largest start at or below it.
    public func days(for price: ExactRational) throws -> Int {
        try rows.last { try price.compared(to: ExactRational($0.from)) != .orderedAscending }?.days ?? 0
    }

    /// The days for a price under the standard tiers.
    public static func days(for price: ExactRational) throws -> Int { try standard.days(for: price) }

    /// The same local time `days` later in the zone of the wait, across clock changes. When a clock change skips
    /// that local time on the end date, the wait ends at the first valid minute after it.
    public static func end(of start: Date, days: Int, timeZoneIdentifier: String) throws -> Date {
        guard let zone = TimeZone(identifier: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("wait time zone")
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        guard let end = calendar.date(byAdding: .day, value: days, to: start) else {
            throw DomainValidationError.invalidValue("wait end")
        }
        let clock: Set<Calendar.Component> = [.hour, .minute, .second]
        if calendar.dateComponents(clock, from: end) != calendar.dateComponents(clock, from: start),
            // The search starts before the day, because a change at midnight is the start of the day itself.
            let change = zone.nextDaylightSavingTimeTransition(
                after: calendar.startOfDay(for: end).addingTimeInterval(-1)), change <= end
        {
            return change
        }
        return end
    }
}

/// A recorded expense that can be the purchase of a wait. It is a candidate; only a confirmation links it.
public struct NativeWaitCandidate: Hashable, Sendable, Identifiable {
    public let event: EntityID<LedgerEvent>
    public let day: FinancialDate
    public let amount: Money
    public let payee: String?
    public var id: EntityID<LedgerEvent> { event }
}

public enum NativeWaitDecisions {
    /// Expenses on or after the start day, in the same currency, within 10 percent of the last price, with the
    /// category, the payee, or a note that is the name of the wait (F-262). Records that another wait already
    /// confirmed are left out, and so are the records that the person answered "Not this" for.
    public static func candidates(
        for wait: NativePurchaseWait, ledger: LedgerBook, taken: Set<EntityID<LedgerEvent>>
    ) throws -> [NativeWaitCandidate] {
        guard let start = try DomainTimeZone.day(of: wait.startedAt, in: wait.timeZoneIdentifier) else { return [] }
        let tolerance = try ExactRational(wait.price.amount).multiplied(by: ExactRational(try ExactDecimal("0.1")))
        let payees = Dictionary(
            ledger.catalog.counterparties.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        var result: [NativeWaitCandidate] = []
        for event in ledger.events
        where event.metadata.state.isActive && event.dates.financialDate >= start && !taken.contains(event.id)
            && !wait.rejected.contains(event.id)
        {
            for component in event.components where component.purpose == .expense {
                guard component.amount.currency == wait.price.currency else { continue }
                let difference = try ExactRational(component.amount.amount)
                    .subtracting(ExactRational(wait.price.amount))
                let size = difference.isNegative ? try ExactRational.zero.subtracting(difference) : difference
                guard try size.compared(to: tolerance) != .orderedDescending else { continue }
                let payee = component.counterparty.flatMap { payees[$0.id] }
                let category = event.content.classifications.first { $0.component.id == component.id }?.category?.id
                let samePayee = !wait.payee.isEmpty && payee?.lowercased() == wait.payee.lowercased()
                let sameName = event.content.annotations.note?.lowercased() == wait.name.lowercased()
                guard (wait.category != nil && category == wait.category) || samePayee || sameName else { continue }
                result.append(
                    .init(event: event.id, day: event.dates.financialDate, amount: component.amount, payee: payee))
            }
        }
        return result.sorted { $0.day < $1.day }
    }

    /// The decisions that this record could confirm, for the match cards of the record page. A candidate is never
    /// proof, so each stays a question until the person answers it. A record that a wait confirmed matches no other.
    public static func matches(
        for event: EntityID<LedgerEvent>, book: NativePurchaseBook, ledger: LedgerBook
    ) throws -> [NativePurchaseWait] {
        guard confirmed(event, in: book) == nil else { return [] }
        return try book.waits.filter { wait in
            // A wait that already names its record takes no second one.
            if case .bought(.some) = wait.outcome { return false }
            guard wait.outcome != .removed, !wait.rejected.contains(event) else { return false }
            return try candidates(for: wait, ledger: ledger, taken: []).contains { $0.event == event }
        }
    }

    /// The decision that names this record.
    public static func confirmed(_ event: EntityID<LedgerEvent>, in book: NativePurchaseBook) -> NativePurchaseWait? {
        book.waits.first { $0.outcome == .bought(event: event) }
    }

    /// Actual minus the last price, after a confirmation.
    public static func variance(_ wait: NativePurchaseWait, actual: Money) throws -> Money {
        try actual.subtracting(wait.price)
    }

    /// The waits that have no decision yet, the earliest end first, for the Planning block.
    public static func open(_ waits: [NativePurchaseWait]) -> [NativePurchaseWait] {
        waits.filter { $0.outcome == nil }.sorted { $0.endsAt < $1.endsAt }
    }

    /// The last prices of skipped waits, one total for each currency. They are estimates of money not spent, never
    /// funding; a later Bought replaces the skip, so it leaves this total.
    public static func notSpent(_ waits: [NativePurchaseWait]) throws -> [Money] {
        var totals: [String: Money] = [:]
        for wait in waits where wait.outcome == .skipped {
            let code = wait.price.currency.code
            totals[code] = try totals[code].map { try $0.adding(wait.price) } ?? wait.price
        }
        return totals.keys.sorted().compactMap { totals[$0] }
    }
}
