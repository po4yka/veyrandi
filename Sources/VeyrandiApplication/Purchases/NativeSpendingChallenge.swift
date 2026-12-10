public import Foundation
public import VeyrandiCore

public struct NativeSpendingChallenge: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var period: FinancialDateRange
    public var categories: Set<EntityID<VeyrandiCore.Category>>
    public var payees: Set<EntityID<Counterparty>>
    public var tags: Set<EntityID<Tag>>
    public var allowance: Money

    public init(
        id: UUID = UUID(), name: String, period: FinancialDateRange,
        categories: Set<EntityID<VeyrandiCore.Category>> = [], payees: Set<EntityID<Counterparty>> = [],
        tags: Set<EntityID<Tag>> = [], allowance: Money
    ) throws {
        guard DomainText.label(name, maximumLength: 80) != nil,
            !categories.isEmpty || !payees.isEmpty || !tags.isEmpty, !allowance.isNegative
        else { throw DomainValidationError.invalidValue("spending challenge") }
        self.id = id
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.period = period
        self.categories = categories
        self.payees = payees
        self.tags = tags
        self.allowance = allowance
    }
}

public enum NativeChallengeStatus: Hashable, Sendable {
    case over(spent: Money, records: [EntityID<LedgerEvent>])
    case unknown(drafts: Int, left: Money)
    case onTrack(left: Money)
    case unavailable(NativeCheckGap)
}

public enum NativeChallengeDay: Hashable, Sendable { case avoided, consumed, unknown, upcoming }

public struct NativeChallengeExpense: Hashable, Sendable {
    public let event: EntityID<LedgerEvent>
    public let day: FinancialDate
    public let amounts: [Money]

    public var isSpending: Bool { amounts.contains { $0.isPositive } }
}

public enum NativeChallenges {
    public static func status(
        _ challenge: NativeSpendingChallenge, read: FinancialEngineRead, rates: [ExchangeRateBasis]?,
        captures: [NativeWalletCapture], today: FinancialDate
    ) throws -> NativeChallengeStatus {
        let currency = challenge.allowance.currency
        let rateRead = try NativeRatesToday(read: read, rates: rates, today: today, reportingCurrency: currency)
        let expenses = try self.expenses(challenge, ledger: read.ledger, through: today)
        var sum = MoneyCalculations.quantity(Money(.zero, currency: currency))
        var missing: Set<Currency> = []
        for amount in expenses.flatMap(\.amounts) {
            guard let converted = try rateRead.exact(amount, in: currency) else {
                missing.insert(amount.currency)
                continue
            }
            sum = try sum.adding(converted)
        }
        guard missing.isEmpty else { return .unavailable(rateRead.gap(Array(missing), to: currency)) }
        let spent = try rateRead.rounded(sum, to: currency)
        if spent.amount > challenge.allowance.amount {
            return .over(spent: spent, records: expenses.filter(\.isSpending).map(\.event))
        }
        let counted = spent.amount.isNegative ? Money(.zero, currency: currency) : spent
        let left = try challenge.allowance.subtracting(counted)
        let consumed = Set(expenses.filter(\.isSpending).map(\.day))
        let drafts = pendingDraftDays(
            challenge, captures: captures, ledger: read.ledger, through: today
        ).count { !consumed.contains($0) }
        return drafts > 0 ? .unknown(drafts: drafts, left: left) : .onTrack(left: left)
    }

    public static func days(
        _ challenge: NativeSpendingChallenge, ledger: LedgerBook, captures: [NativeWalletCapture], today: FinancialDate
    ) throws -> [(day: FinancialDate, state: NativeChallengeDay)] {
        let spentDays = Set(try expenses(challenge, ledger: ledger, through: today).filter(\.isSpending).map(\.day))
        let draftDays = Set(pendingDraftDays(challenge, captures: captures, ledger: ledger, through: today))
        var result: [(day: FinancialDate, state: NativeChallengeDay)] = []
        var day = challenge.period.start
        while day <= challenge.period.end {
            let state: NativeChallengeDay
            if day > today {
                state = .upcoming
            } else if spentDays.contains(day) {
                state = .consumed
            } else if draftDays.contains(day) {
                state = .unknown
            } else {
                state = .avoided
            }
            result.append((day, state))
            if day == challenge.period.end { break }
            day = try day.adding(days: 1)
        }
        return result
    }

    public static func expenses(
        _ challenge: NativeSpendingChallenge, ledger: LedgerBook, through cutoff: FinancialDate
    ) throws -> [NativeChallengeExpense] {
        let records = Dictionary(uniqueKeysWithValues: ledger.catalog.categories.map { ($0.id, $0) })
        var result: [NativeChallengeExpense] = []
        for event in ledger.events
        where event.metadata.state.hasFinancialEffect && event.dates.financialDate <= cutoff
            && challenge.period.contains(event.dates.financialDate)
        {
            var totals: [String: Money] = [:]
            for component in event.components where [.expense, .refund].contains(component.purpose) {
                let scoped = try scopedAmount(component, event: event, challenge: challenge, records: records)
                let code = scoped.currency.code
                let total = totals[code] ?? Money(.zero, currency: scoped.currency)
                totals[code] = try component.purpose == .refund ? total.subtracting(scoped) : total.adding(scoped)
            }
            let amounts = totals.keys.sorted().compactMap { totals[$0] }.filter { !$0.isZero }
            if !amounts.isEmpty {
                result.append(.init(event: event.id, day: event.dates.financialDate, amounts: amounts))
            }
        }
        return result.sorted { $0.day < $1.day }
    }

    static func scopedAmount(
        _ component: EventComponent, event: LedgerEvent, challenge: NativeSpendingChallenge,
        records: [EntityID<VeyrandiCore.Category>: VeyrandiCore.Category]
    ) throws -> Money {
        guard let splits = scopedSplits(component, event: event, challenge: challenge, records: records) else {
            return component.amount
        }
        return try splits.reduce(Money(.zero, currency: component.amount.currency)) { try $0.adding($1.amount) }
    }

    private static func scopedSplits(
        _ component: EventComponent, event: LedgerEvent, challenge: NativeSpendingChallenge,
        records: [EntityID<VeyrandiCore.Category>: VeyrandiCore.Category]
    ) -> [ClassificationSplit]? {
        if let payee = component.counterparty?.id, challenge.payees.contains(payee) { return nil }
        var whole = false
        var tagged: Set<EntityID<ClassificationSplit>> = []
        for link in event.content.tagLinks where challenge.tags.contains(link.tag.id) {
            switch link.target {
            case .event: whole = true
            case .component(let reference): whole = whole || reference.id == component.id
            case .split(let reference): tagged.insert(reference.id)
            }
        }
        if whole { return nil }
        return event.content.classifications.filter { split in
            guard split.component.id == component.id, split.metadata.state.hasFinancialEffect else { return false }
            let inCategory =
                split.category.map { category in
                    BudgetEngine.lineage(of: category, records: records).contains {
                        challenge.categories.contains($0.id)
                    }
                } ?? false
            return inCategory || tagged.contains(split.id)
        }
    }

    private static func pendingDraftDays(
        _ challenge: NativeSpendingChallenge, captures: [NativeWalletCapture], ledger: LedgerBook,
        through cutoff: FinancialDate
    ) -> [FinancialDate] {
        let names = Set(
            ledger.catalog.counterparties.filter { challenge.payees.contains($0.id) }.map { $0.name.lowercased() })
        return captures.compactMap { capture in
            guard capture.state == .pending, let day = capture.day, day <= cutoff,
                challenge.period.contains(day),
                !challenge.categories.isEmpty || !challenge.tags.isEmpty
                    || names.contains(capture.merchant.lowercased())
            else { return nil }
            return day
        }
    }
}

extension NativeChallenges {
    public static func time(
        _ challenge: NativeSpendingChallenge, ledger: LedgerBook, today: FinancialDate, over: Bool,
        in lifeTime: NativeLifeTime
    ) -> (spent: ExactRational, left: ExactRational)? {
        do {
            let allowance = challenge.allowance
            guard let spent = lifeTime.flow(try lifeParts(challenge, ledger: ledger, through: today)).expense,
                let limit = lifeTime.hours(
                    ExactRational(allowance.amount), in: allowance.currency, on: min(today, challenge.period.end)),
                let excess = NativeLifeTime.difference(spent, limit), excess.isPositive == over,
                let left = NativeLifeTime.difference(limit, spent.isNegative ? .zero : spent)
            else { return nil }
            return (spent, left)
        } catch {
            NativeFailureLog.record("challenge life time", error)
            return nil
        }
    }

    private static func lifeParts(
        _ challenge: NativeSpendingChallenge, ledger: LedgerBook, through cutoff: FinancialDate
    ) throws -> [NativeLifeTimePart] {
        let records = Dictionary(uniqueKeysWithValues: ledger.catalog.categories.map { ($0.id, $0) })
        let refunds = NativeLifeTimeRefunds(events: ledger.events)
        var parts: [NativeLifeTimePart] = []
        for event in ledger.events
        where event.metadata.state.hasFinancialEffect && event.dates.financialDate <= cutoff
            && challenge.period.contains(event.dates.financialDate)
        {
            let date = event.dates.financialDate
            for component in event.components where [.expense, .refund].contains(component.purpose) {
                let refund = component.purpose == .refund
                guard let splits = scopedSplits(component, event: event, challenge: challenge, records: records) else {
                    parts +=
                        refund
                        ? try refunds.parts(component: component.id, original: component.amount, date: date)
                        : [expense(component.amount, on: date)]
                    continue
                }
                for split in splits where !split.amount.isZero {
                    parts += refund ? try refunds.parts(split: split, date: date) : [expense(split.amount, on: date)]
                }
            }
        }
        return parts
    }

    private static func expense(_ money: Money, on date: FinancialDate) -> NativeLifeTimePart {
        .init(kind: .expense, amount: ExactRational(money.amount), currency: money.currency, date: date)
    }
}
