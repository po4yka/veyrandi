public import Foundation
public import VeyrandiCore

public enum NativeCapPeriod: String, Hashable, Sendable, CaseIterable { case weekly, monthly }

public enum NativeCommitmentRule: Hashable, Sendable {
    case waitAtOrAbove(Money, days: Int)
    case cap(category: EntityID<VeyrandiCore.Category>, period: NativeCapPeriod, limit: Money)

    public static let waitDaysRange = 1...365

    public func isLooser(_ other: Self) -> Bool {
        switch (self, other) {
        case (.waitAtOrAbove(let old, let oldDays), .waitAtOrAbove(let new, let newDays)):
            return old.currency != new.currency || new.amount > old.amount || newDays < oldDays
        case (.cap(let oldCategory, let oldPeriod, let old), .cap(let newCategory, let newPeriod, let new)):
            guard oldCategory == newCategory, old.currency == new.currency else { return true }
            guard oldPeriod != newPeriod else { return new.amount > old.amount }
            let periods: Int64 = newPeriod == .monthly ? 2 : 6
            do {
                return try new.amount.multiplied(by: ExactDecimal(integer: periods)) > old.amount
            } catch {
                return true
            }
        default: return true
        }
    }
}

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

    public mutating func settle(at now: Date) {
        guard let pending, pending.effectiveAt <= now, let rule = pending.rule else { return }
        self.rule = rule
        paused = pending.paused
        self.pending = nil
    }

    public func isDeleted(at now: Date) -> Bool {
        guard let pending else { return false }
        return pending.rule == nil && pending.effectiveAt <= now
    }

    public func effectiveRule(at now: Date) -> NativeCommitmentRule? {
        var copy = self
        copy.settle(at: now)
        return copy.isDeleted(at: now) || copy.paused ? nil : copy.rule
    }
}

public struct NativeCapStatus: Hashable, Sendable {
    public let period: FinancialDateRange
    public let spent: NativeNetTotal
    public let limit: Money
    public let forecast: NativeNetTotal?
    public let parts: [NativeLifeTimePart]?
    public let planned: [NativeLifeTimePart]
    public var forecastOver: Money? {
        guard over == nil, case .value(let total)? = forecast else { return nil }
        return Self.excess(total, over: limit)
    }
    public var over: Money? {
        guard case .value(let spent) = spent else { return nil }
        return Self.excess(spent, over: limit)
    }
    public var left: Money? {
        guard case .value(let spent) = spent, over == nil else { return nil }
        do {
            return try limit.subtracting(spent)
        } catch {
            NativeFailureLog.record("spending cap left", error)
            return nil
        }
    }
    public func time(in lifeTime: NativeLifeTime, today: FinancialDate) -> NativeCapTime? {
        guard case .value = spent, let parts, let spentHours = lifeTime.flow(parts).expense,
            let limitHours = lifeTime.hours(
                ExactRational(limit.amount), in: limit.currency, on: min(today, period.end))
        else { return nil }
        let counted = spentHours.isNegative ? ExactRational.zero : spentHours
        guard let difference = NativeLifeTime.difference(counted, limitHours),
            difference.isPositive == (over != nil)
        else { return nil }
        var forecastOver: ExactRational?
        if self.forecastOver != nil {
            guard let total = NativeLifeTime.sum(counted, lifeTime.flow(planned).expense),
                let excess = NativeLifeTime.difference(total, limitHours), excess.isPositive
            else { return nil }
            forecastOver = excess
        }
        return .init(
            over: difference.isPositive ? difference : nil,
            left: difference.isPositive ? nil : NativeLifeTime.difference(limitHours, counted),
            forecastOver: forecastOver)
    }

    private static func excess(_ amount: Money, over limit: Money) -> Money? {
        do {
            let difference = try amount.subtracting(limit)
            return difference.amount > .zero ? difference : nil
        } catch {
            NativeFailureLog.record("spending cap excess", error)
            return nil
        }
    }
}

public struct NativeCapTime: Hashable, Sendable {
    public let over: ExactRational?
    public let left: ExactRational?
    public let forecastOver: ExactRational?
}

public struct NativeRequiredWait: Hashable, Sendable {
    public let days: Int
    public let threshold: Money?
}

public enum NativeCommitments {
    public static func waitDays(
        for price: Money, commitments: [NativeSpendingCommitment], tiers: NativeWaitTiers = .standard,
        rates: NativeRatesToday, at now: Date
    ) throws -> NativeCheckLine<Int> {
        switch try wait(for: price, commitments: commitments, tiers: tiers, rates: rates, at: now) {
        case .value(let wait): .value(wait.days)
        case .unavailable(let gap): .unavailable(gap)
        }
    }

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

    public static func status(  // swiftlint:disable:this function_parameter_count
        _ category: EntityID<VeyrandiCore.Category>, period: NativeCapPeriod, limit: Money, read: FinancialEngineRead,
        rates: [ExchangeRateBasis]?, today: FinancialDate
    ) throws -> NativeCapStatus {
        let range = try self.period(period, containing: today)
        let counted = try FinancialDateRange(start: range.start, end: today)
        let records = Dictionary(uniqueKeysWithValues: read.ledger.catalog.categories.map { ($0.id, $0) })
        let refunds = NativeLifeTimeRefunds(ledger: read.ledger)
        var parts: [NativeLifeTimePart]? = []
        var planned: [NativeLifeTimePart] = []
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
                    parts = lifeParts(parts, adding: split, of: part, on: event.dates.financialDate, refunds: refunds)
                }
            }
        }
        var forecast = net
        var hasPlan = false
        let occurrences = try NativeOccurrenceAgenda.forecastOccurrences(in: read.ledger, window: range, asOf: today)
        for occurrence in occurrences where occurrence.isOpen && !occurrence.isIncome {
            guard let reference = occurrence.category,
                BudgetEngine.lineage(of: reference, records: records).contains(where: { $0.id == category })
            else { continue }
            if range.contains(occurrence.dueDate), occurrence.unlinked.isPositive {
                try forecast.add(occurrence.unlinked, refund: false)
                planned.append(lifePart(occurrence.unlinked, .expense, on: today))
                hasPlan = true
            }
            for payment in occurrence.payments where payment.date > today && range.contains(payment.date) {
                try forecast.add(payment.amount, refund: false)
                planned.append(lifePart(payment.amount, .expense, on: today))
                hasPlan = true
            }
        }
        return .init(
            period: range, spent: try net.total(), limit: limit, forecast: hasPlan ? try forecast.total() : nil,
            parts: parts, planned: planned)
    }

    private static func lifeParts(
        _ parts: [NativeLifeTimePart]?, adding split: ClassificationSplit, of part: EventComponent,
        on date: FinancialDate, refunds: NativeLifeTimeRefunds
    ) -> [NativeLifeTimePart]? {
        guard let parts else { return nil }
        guard part.purpose == .refund else { return parts + [lifePart(split.amount, .expense, on: date)] }
        do {
            return parts
                + (try refunds.parts(
                    component: part.id, original: split.amount, date: date, category: split.category?.id))
        } catch {
            return nil
        }
    }

    private static func lifePart(
        _ money: Money, _ kind: NativeLifeTimePart.Kind, on date: FinancialDate
    ) -> NativeLifeTimePart {
        .init(
            kind: kind, amount: ExactRational(money.isNegative ? money.negated().amount : money.amount),
            currency: money.currency, date: date)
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

public enum NativePurchaseDays {
    public static func weekdayIndex(_ day: FinancialDate) -> Int {
        let reference = (FinancialDate(checkedYear: 2001, month: 1, day: 1)) ?? day
        let offset = reference.days(to: day) % 7
        return offset < 0 ? offset + 7 : offset
    }
}

extension NativePurchaseBook {
    public mutating func cancelPending(_ id: UUID) {
        guard let index = commitments.firstIndex(where: { $0.id == id }) else { return }
        commitments[index].cancelPending()
    }

    public mutating func change(_ id: UUID, to rule: NativeCommitmentRule?, paused: Bool, at now: Date) {
        if let index = commitments.firstIndex(where: { $0.id == id }) {
            commitments[index].change(to: rule, paused: paused, at: now)
        }
        commitments.removeAll { $0.isDeleted(at: now) }
    }
}
