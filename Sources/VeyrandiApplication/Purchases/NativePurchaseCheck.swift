public import Foundation
public import VeyrandiCore

/// Why a line of the check has no value. Each reason names the fix; a missing value is never shown as zero.
public enum NativeCheckGap: Hashable, Sendable {
    case chooseCategory
    case noBudget
    case otherCurrency(Currency)
    case setPayBasis
    /// Goal delay needs a monthly saving amount, which goals do not store.
    case noGoal
    case parts(NativePayInPartsGap)
}

public enum NativeCheckLine<Value: Hashable & Sendable>: Hashable, Sendable {
    case value(Value)
    case unavailable(NativeCheckGap)
}

public enum NativeRepeat: String, Hashable, Sendable, CaseIterable { case weekly, monthly, yearly }

/// The budget that covers a category, read in its current period.
public struct NativeEnvelope: Hashable, Sendable {
    public let name: String
    public let period: FinancialDateRange
    public let remaining: Money
}

public struct NativeEnvelopeAfter: Hashable, Sendable {
    public let envelope: NativeEnvelope
    /// The remaining amount minus the price; negative when the purchase goes over.
    public let after: Money
}

public struct NativeAllowanceAfter: Hashable, Sendable {
    public let days: Int
    public let perDay: Money
}

public struct NativeSimilarPurchases: Hashable, Sendable {
    public let count: Int
    public let total: Money
}

/// What a purchase would change, before any decision (F-260). The check is never stored; only Buy now, Wait, or
/// Skip writes a record.
public struct NativePurchaseCheck: Hashable, Sendable {
    public let price: Money
    public let envelope: NativeCheckLine<NativeEnvelopeAfter>
    public let allowance: NativeCheckLine<NativeAllowanceAfter>
    /// Hours of work at the pay basis, to one decimal place.
    public let workHours: NativeCheckLine<ExactDecimal>
    public let goalDelay: NativeCheckLine<Int>
    public let similar: NativeCheckLine<NativeSimilarPurchases>
    /// The cost of a year when the purchase repeats.
    public let yearlyCost: Money?
    public let parts: NativeCheckLine<NativePayInPartsPreview>?
    /// Days of the wait that the price and the commitments ask for; zero offers no Wait.
    public let waitDays: Int
}

public struct NativePurchaseCheckInput: Hashable, Sendable {
    public var price: Money
    public var category: EntityID<VeyrandiCore.Category>?
    public var repeats: NativeRepeat?
    public var parts: NativePayInParts?

    public init(
        price: Money, category: EntityID<VeyrandiCore.Category>? = nil, repeats: NativeRepeat? = nil,
        parts: NativePayInParts? = nil
    ) {
        self.price = price
        self.category = category
        self.repeats = repeats
        self.parts = parts
    }
}

public enum NativePurchaseChecks {
    public static let similarDays = 90

    public static func evaluate(
        _ input: NativePurchaseCheckInput, read: FinancialEngineRead, book: NativePurchaseBook, today: FinancialDate,
        commitments now: Date
    ) throws -> NativePurchaseCheck {
        let price = input.price
        let envelope = try envelopeLine(input, read: read, today: today)
        let required = NativeCommitments.requiredWait(for: price, commitments: book.commitments, at: now)
        return .init(
            price: price, envelope: envelope, allowance: try allowanceLine(envelope, today: today),
            workHours: try hours(price, basis: book.settings.payPerHour),
            // Goals hold a target and a date but no monthly saving amount, so a delay has no basis yet.
            goalDelay: .unavailable(.noGoal),
            similar: try similar(input, ledger: read.ledger, today: today),
            yearlyCost: try input.repeats.map { try yearly(price, $0) },
            parts: try input.parts.map { terms in
                switch try NativePayInPartsSchedule.preview(price: price, terms: terms) {
                case .success(let preview): .value(preview)
                case .failure(let gap): .unavailable(.parts(gap))
                }
            },
            waitDays: NativeWaitTiers.days(for: price, required: required))
    }

    static func envelopeLine(
        _ input: NativePurchaseCheckInput, read: FinancialEngineRead, today: FinancialDate
    ) throws -> NativeCheckLine<NativeEnvelopeAfter> {
        guard let category = input.category else { return .unavailable(.chooseCategory) }
        guard let envelope = try NativePurchaseEnvelopes.envelope(for: category, read: read, today: today) else {
            return .unavailable(.noBudget)
        }
        guard envelope.remaining.currency == input.price.currency else {
            return .unavailable(.otherCurrency(input.price.currency))
        }
        return .value(.init(envelope: envelope, after: try envelope.remaining.subtracting(input.price)))
    }

    static func allowanceLine(
        _ envelope: NativeCheckLine<NativeEnvelopeAfter>, today: FinancialDate
    ) throws -> NativeCheckLine<NativeAllowanceAfter> {
        guard case .value(let value) = envelope else {
            if case .unavailable(let gap) = envelope { return .unavailable(gap) }
            return .unavailable(.noBudget)
        }
        let result = try DailyAllowance.evaluate(capacity: value.after, today: today, period: value.envelope.period)
        guard let quantity = result.allowance else { return .unavailable(.noBudget) }
        let policy = try DecimalQuantization(scale: value.after.currency.minorUnits)
        return .value(.init(days: result.days, perDay: try MoneyCalculations.quantize(quantity, using: policy).money))
    }

    static func hours(_ price: Money, basis: Money?) throws -> NativeCheckLine<ExactDecimal> {
        guard let basis, !basis.isZero, !basis.isNegative else { return .unavailable(.setPayBasis) }
        guard basis.currency == price.currency else { return .unavailable(.otherCurrency(price.currency)) }
        let quotient = try ExactRational(price.amount).divided(by: ExactRational(basis.amount))
        return .value(try quotient.quantized(using: DecimalQuantization(scale: 1)).value)
    }

    static func similar(
        _ input: NativePurchaseCheckInput, ledger: LedgerBook, today: FinancialDate
    ) throws -> NativeCheckLine<NativeSimilarPurchases> {
        guard let category = input.category else { return .unavailable(.chooseCategory) }
        let start = try today.adding(days: -similarDays)
        var total = Money(.zero, currency: input.price.currency)
        var count = 0
        let inRange = ledger.events.filter { event in
            event.metadata.state.isActive && event.dates.financialDate >= start && event.dates.financialDate <= today
        }
        for event in inRange {
            for split in event.content.classifications
            where split.category?.id == category && split.amount.currency == input.price.currency {
                guard event.components.first(where: { $0.id == split.component.id })?.purpose == .expense else {
                    continue
                }
                total = try total.adding(split.amount)
                count += 1
            }
        }
        return .value(.init(count: count, total: total))
    }

    static func yearly(_ price: Money, _ repeats: NativeRepeat) throws -> Money {
        let times: Int64 =
            switch repeats {
            case .weekly: 52
            case .monthly: 12
            case .yearly: 1
            }
        return try price.multiplied(by: ExactDecimal(integer: times))
    }
}

public enum NativePurchaseEnvelopes {
    /// The first active expense-limit budget whose rules select the category, read in the period of today.
    public static func envelope(
        for category: EntityID<VeyrandiCore.Category>, read: FinancialEngineRead, today: FinancialDate
    ) throws -> NativeEnvelope? {
        let plans = read.ledger.planning.budgets.filter { plan in
            let covers = plan.rules.contains { rule in rule.selection.categories.contains { $0.id == category } }
            return plan.budget.metadata.state.isActive && plan.budget.definition.mode == .expenseLimit && covers
        }
        for plan in plans {
            guard let period = NativeBudgetPace.currentPeriod(in: plan, today: today) else { continue }
            let pace = try NativeBudgetPace.make(plan: plan, period: period, read: read, today: today)
            guard let remaining = pace.remaining?.money else { continue }
            return .init(name: plan.budget.definition.name, period: pace.period, remaining: remaining)
        }
        return nil
    }

    /// The category of the latest expense of a payee with the merchant name: the guess for a Wallet draft.
    public static func category(forMerchant merchant: String, ledger: LedgerBook) -> EntityID<VeyrandiCore.Category>? {
        let payees = Set(
            ledger.catalog.counterparties.filter { $0.name.lowercased() == merchant.lowercased() }.map(\.id))
        guard !payees.isEmpty else { return nil }
        let events = ledger.events.filter { $0.metadata.state.isActive }.sorted {
            $0.dates.financialDate > $1.dates.financialDate
        }
        for event in events {
            for component in event.components where component.purpose == .expense {
                guard let payee = component.counterparty?.id, payees.contains(payee) else { continue }
                let split = event.content.classifications.first { $0.component.id == component.id }
                if let category = split?.category?.id { return category }
            }
        }
        return nil
    }
}
