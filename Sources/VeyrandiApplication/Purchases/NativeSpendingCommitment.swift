public import Foundation
public import VeyrandiCore

public enum NativeCapPeriod: String, Hashable, Sendable, CaseIterable { case weekly, monthly }

/// What a commitment asks for (F-265). It changes checks, wait tiers, and alerts; it never blocks an entry.
public enum NativeCommitmentRule: Hashable, Sendable {
    /// A purchase at or above the amount needs a wait of at least these days.
    case waitAtOrAbove(Money, days: Int)
    /// Spending in a category has a cap for each week or month.
    case cap(category: EntityID<VeyrandiCore.Category>, period: NativeCapPeriod, limit: Money)

    /// The days a wait rule can ask for: the limit of a wait extension, from one day.
    public static let waitDaysRange = 1...365

    /// True when any part of `other` asks for less than this rule: a higher amount, a shorter wait, or a higher cap.
    public func isLooser(_ other: Self) -> Bool {
        switch (self, other) {
        case (.waitAtOrAbove(let old, let oldDays), .waitAtOrAbove(let new, let newDays)):
            return old.currency != new.currency || new.amount > old.amount || newDays < oldDays
        case (.cap(let oldCategory, let oldPeriod, let old), .cap(let newCategory, let newPeriod, let new)):
            // Another category narrows nothing for this one. Otherwise a change is looser when it allows more in
            // any week or in any month: with Monday weeks a month can touch six weeks (November 2026), so a weekly
            // cap allows six times its amount in a month, and a monthly cap allows its whole amount in one week.
            guard oldCategory == newCategory, old.currency == new.currency,
                let oldMonth = try? Self.monthly(oldPeriod, old.amount),
                let newMonth = try? Self.monthly(newPeriod, new.amount)
            else { return true }
            return new.amount > old.amount || newMonth > oldMonth
        default: return true
        }
    }

    private static func monthly(_ period: NativeCapPeriod, _ amount: ExactDecimal) throws -> ExactDecimal {
        period == .weekly ? try amount.multiplied(by: ExactDecimal(integer: 6)) : amount
    }
}

/// A change that waits for its effective time. `rule` nil deletes the commitment; `paused` pauses it.
public struct NativeCommitmentChange: Hashable, Sendable {
    public let rule: NativeCommitmentRule?
    public let paused: Bool
    public let effectiveAt: Date

    public init(rule: NativeCommitmentRule?, paused: Bool, effectiveAt: Date) {
        self.rule = rule
        self.paused = paused
        self.effectiveAt = effectiveAt
    }
}

public struct NativeSpendingCommitment: Hashable, Sendable, Identifiable {
    /// A less strict change waits this long. It is a fixed default; a person cannot choose another delay.
    public static let looseningDelay: TimeInterval = 48 * 60 * 60

    public let id: UUID
    public private(set) var rule: NativeCommitmentRule
    public private(set) var paused: Bool
    public private(set) var pending: NativeCommitmentChange?

    public init(
        id: UUID = UUID(), rule: NativeCommitmentRule, paused: Bool = false, pending: NativeCommitmentChange? = nil
    ) {
        self.id = id
        self.rule = rule
        self.paused = paused
        self.pending = pending
    }

    /// Applies a stricter change at once and holds a less strict one (a raise, a shorter wait, a wider period, a pause,
    /// or a delete) for 48 hours. A new change replaces a pending one.
    public mutating func change(to rule: NativeCommitmentRule?, paused: Bool, at now: Date) {
        settle(at: now)
        let looser: Bool =
            if let rule { self.rule.isLooser(rule) || (paused && !self.paused) } else { true }
        if looser {
            pending = .init(rule: rule, paused: paused, effectiveAt: now.addingTimeInterval(Self.looseningDelay))
        } else if let rule {
            self.rule = rule
            self.paused = paused
            pending = nil
        }
    }

    public mutating func cancelPending() { pending = nil }

    /// Applies a pending change whose time has come. A pending delete leaves the commitment for the caller.
    public mutating func settle(at now: Date) {
        guard let pending, pending.effectiveAt <= now, let rule = pending.rule else { return }
        self.rule = rule
        paused = pending.paused
        self.pending = nil
    }

    /// True when a pending delete has taken effect.
    public func isDeleted(at now: Date) -> Bool {
        guard let pending else { return false }
        return pending.rule == nil && pending.effectiveAt <= now
    }

    /// The rule in force at an instant, or nil while paused or after a delete.
    public func effectiveRule(at now: Date) -> NativeCommitmentRule? {
        var copy = self
        copy.settle(at: now)
        return copy.isDeleted(at: now) || copy.paused ? nil : copy.rule
    }
}

/// Spending against a cap in the current week or month (F-035 actual and forecast logic).
public struct NativeCapStatus: Hashable, Sendable {
    public let period: FinancialDateRange
    /// Net spending in the limit currency up to today, floored at zero so that `left` never exceeds the limit, or the
    /// reason that it is unknown.
    public let spent: NativeNetTotal
    public let limit: Money
    /// The net spending up to today plus the open planned payments of the category that are due in the period, floored
    /// at zero and rounded once, or the reason that it is unknown. Nil when the period has no such payment.
    public let forecast: NativeNetTotal?
    /// Positive when the spent amount is within the cap and the forecast is above it: "Forecast over by". Nil when
    /// the cap is over already, when no payment is planned, or when the forecast is unavailable.
    public var forecastOver: Money? {
        guard over == nil, case .value(let total)? = forecast, let difference = try? total.subtracting(limit),
            difference.amount > .zero
        else { return nil }
        return difference
    }
    /// Positive when the spent amount is above the cap; nil when the spent amount is unavailable.
    public var over: Money? {
        guard case .value(let spent) = spent, let difference = try? spent.subtracting(limit),
            difference.amount > .zero
        else { return nil }
        return difference
    }
    /// Nil when the spent amount is over the cap or unavailable.
    public var left: Money? {
        guard case .value(let spent) = spent, over == nil else { return nil }
        return try? limit.subtracting(spent)
    }
}

/// The wait that a price asks for.
public struct NativeRequiredWait: Hashable, Sendable {
    public let days: Int
    /// The threshold of the rule that raised the wait above the tier; nil when the tier sets the wait.
    public let threshold: Money?
}

public enum NativeCommitments {
    /// The days of the wait for a price. See `wait(for:commitments:rates:at:)`.
    public static func waitDays(
        for price: Money, commitments: [NativeSpendingCommitment], tiers: NativeWaitTiers = .standard,
        rates: NativeRatesToday, at now: Date
    ) throws -> NativeCheckLine<Int> {
        switch try wait(for: price, commitments: commitments, tiers: tiers, rates: rates, at: now) {
        case .value(let wait): .value(wait.days)
        case .unavailable(let gap): .unavailable(gap)
        }
    }

    /// The wait for a price: the larger of the tier of its exact value in the reporting currency and the days of each
    /// active wait rule that it meets, compared in the currency of that rule. A person's own rule is never skipped:
    /// when a rule asks for more days than the tier and the rules that are met, and it lacks a rate, the line is
    /// unavailable and names that rate, the tier first and then the rules by currency code. Other rules need no rate.
    /// After a failed read of the currency settings the line is unavailable.
    public static func wait(
        for price: Money, commitments: [NativeSpendingCommitment], tiers: NativeWaitTiers = .standard,
        rates: NativeRatesToday, at now: Date
    ) throws -> NativeCheckLine<NativeRequiredWait> {
        guard rates.isAvailable else { return .unavailable(.currencySettingsUnavailable) }
        let reporting = rates.reportingCurrency
        guard let tierValue = try rates.exact(price, in: reporting) else {
            return .unavailable(.missingRate(rates.missing([price.currency], to: reporting)))
        }
        let tier = try tiers.days(for: tierValue.value)
        let rules = commitments.compactMap { commitment -> (threshold: Money, days: Int)? in
            guard case .waitAtOrAbove(let threshold, let days) = commitment.effectiveRule(at: now), days > tier
            else { return nil }
            return (threshold, days)
        }.sorted { $0.threshold.currency.code < $1.threshold.currency.code }
        var wait = NativeRequiredWait(days: tier, threshold: nil)
        var lacking: [(threshold: Money, days: Int)] = []
        for rule in rules {
            guard let value = try rates.exact(price, in: rule.threshold.currency) else {
                lacking.append(rule)
                continue
            }
            let met = try value.value.compared(to: ExactRational(rule.threshold.amount)) != .orderedAscending
            if met, rule.days > wait.days { wait = .init(days: rule.days, threshold: rule.threshold) }
        }
        if let rule = lacking.first(where: { $0.days > wait.days }) {
            return .unavailable(.missingRate(rates.missing([price.currency], to: rule.threshold.currency)))
        }
        return .value(wait)
    }

    /// The status of a cap with F-035 budget logic: the spending of the category and its subcategories from the start
    /// of the period that contains `today` up to today. Expenses, fees, retained deposits, and paid interest add,
    /// refunds subtract, each on its own date and converted to the limit currency with the rate of today. An actual
    /// after today does not count yet. Only the final sum floors at zero, so `left` never exceeds the limit. Weeks
    /// start on Monday. The forecast adds each open payment of a repeating or planned payment rule whose category is
    /// the category or a subcategory and whose due date is in the period: the part that no record pays yet.
    public static func status(  // swiftlint:disable:this function_parameter_count
        _ category: EntityID<VeyrandiCore.Category>, period: NativeCapPeriod, limit: Money, read: FinancialEngineRead,
        rates: [ExchangeRateBasis]?, today: FinancialDate
    ) throws -> NativeCapStatus {
        let range = try self.period(period, containing: today)
        let counted = try FinancialDateRange(start: range.start, end: today)
        let records = Dictionary(uniqueKeysWithValues: read.ledger.catalog.categories.map { ($0.id, $0) })
        var net = NativeNetSpending(
            rates: try NativeRatesToday(read: read, rates: rates, today: today, reportingCurrency: limit.currency))
        for event in read.ledger.events
        where event.metadata.state.hasFinancialEffect && counted.contains(event.dates.financialDate) {
            for part in event.components {
                guard try BudgetEngine.consumption(part, event: event) else { continue }
                for split in event.content.classifications
                where split.component.id == part.id && split.metadata.state.hasFinancialEffect {
                    guard let reference = split.category,
                        BudgetEngine.lineage(of: reference, records: records).contains(where: { $0.id == category })
                    else { continue }
                    try net.add(split.amount, refund: part.purpose == .refund)
                }
            }
        }
        var forecast = net
        var planned = false
        let plans = read.ledger.planning.repeatingPayments
        let occurrences = try NativeOccurrenceAgenda.forecastOccurrences(in: read.ledger, window: range, asOf: today)
        for occurrence in occurrences where occurrence.isOpen {
            let terms = plans.first { $0.payment.id == occurrence.plan }?.terms
                .first { $0.recurrence.terms.id == occurrence.key.terms.id }
            guard let reference = terms?.category,
                BudgetEngine.lineage(of: reference, records: records).contains(where: { $0.id == category })
            else { continue }
            if range.contains(occurrence.dueDate), occurrence.unlinked.isPositive {
                try forecast.add(occurrence.unlinked, refund: false)
                planned = true
            }
            for payment in occurrence.payments where payment.date > today && range.contains(payment.date) {
                try forecast.add(payment.amount, refund: false)
                planned = true
            }
        }
        return .init(
            period: range, spent: try net.total(), limit: limit, forecast: planned ? try forecast.total() : nil)
    }

    static func period(_ period: NativeCapPeriod, containing day: FinancialDate) throws -> FinancialDateRange {
        switch period {
        case .monthly:
            let start = try FinancialDate(year: day.year, month: day.month, day: 1)
            let next =
                day.month == 12
                ? try FinancialDate(year: day.year + 1, month: 1, day: 1)
                : try FinancialDate(year: day.year, month: day.month + 1, day: 1)
            return try .init(start: start, end: next.adding(days: -1))
        case .weekly:
            let monday = try day.adding(days: -NativePurchaseDays.weekdayIndex(day))
            return try .init(start: monday, end: monday.adding(days: 6))
        }
    }
}

/// Calendar helpers for financial days.
public enum NativePurchaseDays {
    /// Monday is 0 and Sunday is 6.
    public static func weekdayIndex(_ day: FinancialDate) -> Int {
        // 1 January 2001 was a Monday.
        let reference = (try? FinancialDate(year: 2001, month: 1, day: 1)) ?? day
        let offset = reference.days(to: day) % 7
        return offset < 0 ? offset + 7 : offset
    }
}

extension NativePurchaseBook {
    public mutating func cancelPending(_ id: UUID) {
        guard let index = commitments.firstIndex(where: { $0.id == id }) else { return }
        commitments[index].cancelPending()
    }

    /// Applies a change to a commitment and drops commitments whose delete has taken effect.
    public mutating func change(_ id: UUID, to rule: NativeCommitmentRule?, paused: Bool, at now: Date) {
        if let index = commitments.firstIndex(where: { $0.id == id }) {
            commitments[index].change(to: rule, paused: paused, at: now)
        }
        commitments.removeAll { $0.isDeleted(at: now) }
    }
}
