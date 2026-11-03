public import Foundation
public import VeyrandiCore

public enum NativeCapPeriod: String, Hashable, Sendable, CaseIterable { case weekly, monthly }

/// What a commitment asks for (F-265). It changes checks, wait tiers, and alerts; it never blocks an entry.
public enum NativeCommitmentRule: Hashable, Sendable {
    /// A purchase at or above the amount needs a wait.
    case waitAtOrAbove(Money)
    /// Spending in a category has a cap for each week or month.
    case cap(category: EntityID<VeyrandiCore.Category>, period: NativeCapPeriod, limit: Money)

    /// True when `other` asks for the same or less than this rule: a higher amount or a higher cap.
    public func isLooser(_ other: Self) -> Bool {
        switch (self, other) {
        case (.waitAtOrAbove(let old), .waitAtOrAbove(let new)):
            return old.currency != new.currency || new.amount > old.amount
        case (.cap(let oldCategory, let oldPeriod, let old), .cap(let newCategory, let newPeriod, let new)):
            // Another category narrows nothing for this one. Otherwise a change is looser when it allows more in
            // any week or in any month: a month can touch five weeks, so a weekly cap allows five times its amount
            // in a month, and a monthly cap allows its whole amount in one week.
            guard oldCategory == newCategory, old.currency == new.currency,
                let oldMonth = try? Self.monthly(oldPeriod, old.amount),
                let newMonth = try? Self.monthly(newPeriod, new.amount)
            else { return true }
            return new.amount > old.amount || newMonth > oldMonth
        default: return true
        }
    }

    private static func monthly(_ period: NativeCapPeriod, _ amount: ExactDecimal) throws -> ExactDecimal {
        period == .weekly ? try amount.multiplied(by: ExactDecimal(integer: 5)) : amount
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

    /// Applies a stricter change at once and holds a less strict one (a raise, a wider period, a pause, or a delete)
    /// for 48 hours. A new change replaces a pending one.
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

/// Spending against a cap in the current week or month (F-035 actual logic).
public struct NativeCapStatus: Hashable, Sendable {
    public let period: FinancialDateRange
    public let spent: Money
    public let limit: Money
    /// Positive when the spent amount is above the cap.
    public var over: Money? {
        guard let difference = try? spent.subtracting(limit), difference.amount > .zero else { return nil }
        return difference
    }
    public var left: Money? {
        guard over == nil else { return nil }
        return try? limit.subtracting(spent)
    }
}

public enum NativeCommitments {
    /// The wait days that commitments require for a price: a wait-at-or-above rule asks for at least one day.
    public static func requiredWait(for price: Money, commitments: [NativeSpendingCommitment], at now: Date) -> Bool {
        commitments.contains { commitment in
            guard case .waitAtOrAbove(let threshold) = commitment.effectiveRule(at: now),
                threshold.currency == price.currency
            else { return false }
            return price.amount >= threshold.amount
        }
    }

    /// The status of a cap: the expenses of the category in the period that contains `today`. Weeks start on
    /// Monday.
    public static func status(
        _ category: EntityID<VeyrandiCore.Category>, period: NativeCapPeriod, limit: Money, ledger: LedgerBook,
        today: FinancialDate
    ) throws -> NativeCapStatus {
        let range = try self.period(period, containing: today)
        var spent = Money(.zero, currency: limit.currency)
        for event in ledger.events where event.metadata.state.isActive && range.contains(event.dates.financialDate) {
            for split in event.content.classifications where split.category?.id == category {
                guard split.amount.currency == limit.currency,
                    event.components.first(where: { $0.id == split.component.id })?.purpose == .expense
                else { continue }
                spent = try spent.adding(split.amount)
            }
        }
        return .init(period: range, spent: spent, limit: limit)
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
