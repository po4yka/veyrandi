public import Foundation
public import VeyrandiCore

/// A period with an allowance for spending in a scope (F-266). An allowance of zero is a no-spend period. A
/// challenge tracks progress only: it creates no money and blocks no entry.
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
    /// Spending passed the allowance; the records caused it.
    case over(spent: Money, records: [EntityID<LedgerEvent>])
    /// No overrun yet, but in-scope drafts wait for review.
    case unknown(drafts: Int, left: Money)
    case onTrack(left: Money)
    /// Spending in scope is in a currency that has no conversion to the allowance currency, so the total is unknown.
    case unavailable(NativeCheckGap)
}

public enum NativeChallengeDay: Hashable, Sendable { case avoided, consumed, unknown, upcoming }

/// One in-scope record of a challenge.
public struct NativeChallengeExpense: Hashable, Sendable {
    public let event: EntityID<LedgerEvent>
    public let day: FinancialDate
    /// Expenses less refunds in scope, one amount for each currency of the record; no amount is zero.
    public let amounts: [Money]

    /// False for a record that only refunds.
    public var isSpending: Bool { amounts.contains { $0.isPositive } }
}

public enum NativeChallenges {
    /// Not available before Over before Unknown before On track. Refund components in scope lower the spent amount.
    /// Spending in another currency converts to the allowance currency with the rate of today, and the sum rounds
    /// once. Without a rate the status is not available and names the rate: a partial sum never reads as complete.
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
            // A refund lowers the total but is not a purchase, so it is not listed as one.
            return .over(spent: spent, records: expenses.filter(\.isSpending).map(\.event))
        }
        // Refunds above the expenses are not negative spending, so the amount left never exceeds the allowance.
        let counted = spent.amount.isNegative ? Money(.zero, currency: currency) : spent
        let left = try challenge.allowance.subtracting(counted)
        let consumed = Set(expenses.filter(\.isSpending).map(\.day))
        let drafts = pendingDraftDays(
            challenge, captures: captures, ledger: read.ledger, through: today
        ).count { !consumed.contains($0) }
        return drafts > 0 ? .unknown(drafts: drafts, left: left) : .onTrack(left: left)
    }

    /// The state of each day of the period, from actuals and pending drafts. A day state needs no conversion.
    public static func days(
        _ challenge: NativeSpendingChallenge, ledger: LedgerBook, captures: [NativeWalletCapture], today: FinancialDate
    ) throws -> [(day: FinancialDate, state: NativeChallengeDay)] {
        // A day with only a refund was not a spending day.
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
            day = try day.adding(days: 1)
        }
        return result
    }

    /// Active expense actuals in scope inside the period, in each currency. A part paid to a payee in scope counts
    /// whole, and so does a part that carries a tag in scope or belongs to a record that carries one; otherwise only
    /// its splits count that carry such a tag or have a challenge category or a subcategory of one.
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
        if let payee = component.counterparty?.id, challenge.payees.contains(payee) { return component.amount }
        // A tag on the record or on the part covers the whole part; a tag on a split covers that split.
        var whole = false
        var tagged: Set<EntityID<ClassificationSplit>> = []
        for link in event.content.tagLinks where challenge.tags.contains(link.tag.id) {
            switch link.target {
            case .event: whole = true
            case .component(let reference): whole = whole || reference.id == component.id
            case .split(let reference): tagged.insert(reference.id)
            }
        }
        if whole { return component.amount }
        var sum = Money(.zero, currency: component.amount.currency)
        for split in event.content.classifications
        where split.component.id == component.id && split.metadata.state.hasFinancialEffect {
            let inCategory =
                split.category.map { category in
                    BudgetEngine.lineage(of: category, records: records).contains {
                        challenge.categories.contains($0.id)
                    }
                } ?? false
            guard inCategory || tagged.contains(split.id) else { continue }
            sum = try sum.adding(split.amount)
        }
        return sum
    }

    /// Pending Wallet drafts in the period, in any currency. A draft has no category and no tag yet, so it is in scope
    /// for a challenge with a category or a tag; for a payee-only challenge its merchant must name a payee in scope.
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
