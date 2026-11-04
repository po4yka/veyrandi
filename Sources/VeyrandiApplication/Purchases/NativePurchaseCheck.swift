public import Foundation
public import VeyrandiCore

/// Why a line of the check has no value. Each reason names the fix or the cause; a missing value is never shown as
/// zero.
public enum NativeCheckGap: Hashable, Sendable {
    case chooseCategory
    case noBudget
    /// No budget period covers today (today is after the last one), so there is no daily allowance.
    case noCurrentPeriod
    /// The line needs a rate that the rates of today do not hold.
    case missingRate(NativeMissingRate)
    /// The line needs a conversion or the wait tier, and the currency settings could not be read. A rate can exist.
    case currencySettingsUnavailable
    case setPayBasis
    /// Goal delay needs a monthly saving amount, which goals do not store.
    case noGoal
    case parts(NativePayInPartsGap)
}

public enum NativeCheckLine<Value: Hashable & Sendable>: Hashable, Sendable {
    case value(Value)
    case unavailable(NativeCheckGap)
}

extension NativeCheckLine {
    /// The rate that this line lacks, when a missing rate is why it has no value.
    public var missingRate: NativeMissingRate? {
        if case .unavailable(.missingRate(let rate)) = self { return rate }
        return nil
    }
}

public enum NativeRepeat: String, Hashable, Sendable, CaseIterable { case weekly, monthly, yearly }

/// The budget that covers a category, read in its current period.
public struct NativeEnvelope: Hashable, Sendable {
    public let name: String
    public let period: FinancialDateRange
    public let remaining: Money
    /// The remaining amount before display rounding.
    public let exactRemaining: ExactQuantity
}

public struct NativeEnvelopeAfter: Hashable, Sendable {
    public let envelope: NativeEnvelope
    /// The remaining amount minus the price, rounded once; negative when the purchase goes over.
    public let after: Money
    /// The same amount before rounding, so that the allowance divides the exact value.
    public let exactAfter: ExactQuantity
}

public struct NativeAllowanceAfter: Hashable, Sendable {
    public let days: Int
    public let perDay: Money
}

/// The rates that a converted value needs and the rates of today do not hold: from each of `sources`, sorted by code,
/// to `target` on `asOf`.
public struct NativeMissingRate: Hashable, Sendable {
    public let sources: [Currency]
    public let target: Currency
    public let asOf: FinancialDate
}

/// Expenses less refunds in one currency, floored at zero, or the reason that the sum is unknown. It is never a partial
/// sum.
public enum NativeNetTotal: Hashable, Sendable {
    case value(Money)
    case missingRate(NativeMissingRate)
    /// The sum needs a conversion, and the currency settings could not be read.
    case currencySettingsUnavailable
}

/// Expense records in the category, its subcategories, or with the payee in the 90 financial days that end today; a
/// record that matches both counts once. Refunds that match reduce the net total but do not add to the count; a net
/// total below zero shows zero, because a refund can belong to a purchase outside the window. The total is in the
/// reporting currency at the rates of today, so it does not depend on the price. With no reporting currency set, it
/// uses the price currency, and only then depends on the price. Without a rate only the total is missing, and the
/// count stays.
public struct NativeSimilarPurchases: Hashable, Sendable {
    public let count: Int
    public let total: NativeNetTotal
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
    /// The wait that the price and the commitments ask for; zero days or unavailable offers no Wait.
    public let wait: NativeCheckLine<NativeRequiredWait>
    public var waitDays: NativeCheckLine<Int> {
        switch wait {
        case .value(let wait): .value(wait.days)
        case .unavailable(let gap): .unavailable(gap)
        }
    }

    /// The first rate that the check lacks, in the order of the sheet, for its one "Add a rate" action. When that rate
    /// is saved, the check names the next one. `includingTotal` is false when hidden amounts hide the similar total and
    /// its caption.
    public func missingRate(includingTotal: Bool) -> NativeMissingRate? {
        var total: NativeMissingRate?
        if includingTotal, case .value(let value) = similar, case .missingRate(let rate) = value.total { total = rate }
        return envelope.missingRate ?? workHours.missingRate ?? total ?? waitDays.missingRate
    }
}

public struct NativePurchaseCheckInput: Hashable, Sendable {
    public var price: Money
    public var category: EntityID<VeyrandiCore.Category>?
    /// The payees with the name of the item; payee names are not unique, so a name can match more than one.
    public var payees: Set<EntityID<Counterparty>>
    /// The currency of the similar purchases total and the wait tier. Nil when no reporting currency is set: both use
    /// the price currency.
    public var reportingCurrency: Currency?
    public var repeats: NativeRepeat?
    public var parts: NativePayInParts?

    public init(
        price: Money, category: EntityID<VeyrandiCore.Category>? = nil, payees: Set<EntityID<Counterparty>> = [],
        reportingCurrency: Currency? = nil, repeats: NativeRepeat? = nil, parts: NativePayInParts? = nil
    ) {
        self.price = price
        self.category = category
        self.payees = payees
        self.reportingCurrency = reportingCurrency
        self.repeats = repeats
        self.parts = parts
    }
}

public enum NativePurchaseChecks {
    /// The window of similar purchases in financial days, today included.
    public static let similarDays = 90

    public static func evaluate(  // swiftlint:disable:this function_parameter_count
        _ input: NativePurchaseCheckInput, read: FinancialEngineRead, rates: [ExchangeRateBasis]?,
        book: NativePurchaseBook, today: FinancialDate, commitments now: Date
    ) throws -> NativePurchaseCheck {
        let price = input.price
        let todayRates = try NativeRatesToday.forPurchase(
            price: price, read: read, rates: rates, reportingCurrency: input.reportingCurrency, today: today)
        let envelope = try envelopeLine(input, read: read, rates: todayRates, today: today)
        return .init(
            price: price, envelope: envelope, allowance: try allowanceLine(envelope, today: today),
            workHours: try hours(price, basis: book.settings.payPerHour, rates: todayRates),
            // Goals hold a target and a date but no monthly saving amount, so a delay has no basis yet.
            goalDelay: .unavailable(.noGoal),
            similar: try similar(input, read: read, rates: todayRates, today: today),
            yearlyCost: try input.repeats.map { try yearly(price, $0) },
            parts: try input.parts.map { terms in
                switch try NativePayInPartsSchedule.preview(price: price, terms: terms) {
                case .success(let preview): .value(preview)
                case .failure(let gap): .unavailable(.parts(gap))
                }
            },
            wait: try NativeCommitments.wait(
                for: price, commitments: book.commitments, rates: todayRates, at: now))
    }

    public static func envelopeLine(
        _ input: NativePurchaseCheckInput, read: FinancialEngineRead, rates: NativeRatesToday, today: FinancialDate
    ) throws -> NativeCheckLine<NativeEnvelopeAfter> {
        guard let category = input.category else { return .unavailable(.chooseCategory) }
        let envelope: NativeEnvelope
        switch try NativePurchaseEnvelopes.line(for: category, read: read, rates: rates.settingsRates, today: today) {
        case .value(let found): envelope = found
        case .unavailable(let gap): return .unavailable(gap)
        }
        let currency = envelope.remaining.currency
        guard let price = try rates.exact(input.price, in: currency) else {
            return .unavailable(rates.gap([input.price.currency], to: currency))
        }
        let after = try envelope.exactRemaining.subtracting(price)
        return .value(.init(envelope: envelope, after: try rates.rounded(after, to: currency), exactAfter: after))
    }

    static func allowanceLine(
        _ envelope: NativeCheckLine<NativeEnvelopeAfter>, today: FinancialDate
    ) throws -> NativeCheckLine<NativeAllowanceAfter> {
        guard case .value(let value) = envelope else {
            if case .unavailable(let gap) = envelope { return .unavailable(gap) }
            return .unavailable(.noBudget)
        }
        // The exact remainder divides, and only the shown value rounds, so there is one rounding.
        let result = try DailyAllowance.evaluate(
            capacity: value.exactAfter, today: today, period: value.envelope.period)
        guard let quantity = result.allowance else { return .unavailable(.noCurrentPeriod) }
        let policy = try DecimalQuantization(scale: value.after.currency.minorUnits)
        return .value(.init(days: result.days, perDay: try MoneyCalculations.quantize(quantity, using: policy).money))
    }

    /// The price in the currency of the pay basis stays exact until the quotient rounds, so there is one rounding.
    static func hours(_ price: Money, basis: Money?, rates: NativeRatesToday) throws -> NativeCheckLine<ExactDecimal> {
        guard let basis, !basis.isZero, !basis.isNegative else { return .unavailable(.setPayBasis) }
        guard let exact = try rates.exact(price, in: basis.currency) else {
            return .unavailable(rates.gap([price.currency], to: basis.currency))
        }
        let quotient = try exact.value.divided(by: ExactRational(basis.amount))
        return .value(try quotient.quantized(using: DecimalQuantization(scale: 1)).value)
    }

    static func similar(
        _ input: NativePurchaseCheckInput, read: FinancialEngineRead, rates: NativeRatesToday, today: FinancialDate
    ) throws -> NativeCheckLine<NativeSimilarPurchases> {
        guard input.category != nil || !input.payees.isEmpty else { return .unavailable(.chooseCategory) }
        let window = try FinancialDateRange(start: today.adding(days: -(similarDays - 1)), end: today)
        var net = NativeNetSpending(rates: rates)
        let records = Dictionary(uniqueKeysWithValues: read.ledger.catalog.categories.map { ($0.id, $0) })
        var count = 0
        for event in read.ledger.events
        where event.metadata.state.hasFinancialEffect && window.contains(event.dates.financialDate) {
            var matched = false
            for component in event.components where [.expense, .refund].contains(component.purpose) {
                let amounts = similarAmounts(component, in: event, input, records: records)
                for amount in amounts { try net.add(amount, refund: component.purpose == .refund) }
                if component.purpose == .expense, !amounts.isEmpty { matched = true }
            }
            if matched { count += 1 }
        }
        // After a failed read the reporting currency is unknown, so the total has no currency to be in.
        return .value(.init(count: count, total: try rates.isAvailable ? net.total() : .currencySettingsUnavailable))
    }

    /// The part of a component that matches: all of it for the payee, otherwise its splits in the category or its
    /// subcategories, as a budget selects them.
    static func similarAmounts(
        _ component: EventComponent, in event: LedgerEvent, _ input: NativePurchaseCheckInput,
        records: [EntityID<VeyrandiCore.Category>: VeyrandiCore.Category]
    ) -> [Money] {
        if let payee = component.counterparty?.id, input.payees.contains(payee) { return [component.amount] }
        guard let category = input.category else { return [] }
        return event.content.classifications.filter { split in
            guard split.component.id == component.id, split.metadata.state.hasFinancialEffect,
                let reference = split.category
            else { return false }
            return BudgetEngine.lineage(of: reference, records: records).contains { $0.id == category }
        }.map(\.amount)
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
    /// The budget of a check. A budget that is incomplete only because of missing rates stops the search and names
    /// them, so the line neither says that no budget covers the category nor uses another budget in silence.
    static func line(
        for category: EntityID<VeyrandiCore.Category>, read: FinancialEngineRead, rates: [ExchangeRateBasis]?,
        today: FinancialDate
    ) throws -> NativeCheckLine<NativeEnvelope> {
        for plan in plans(covering: category, read: read) {
            if let found = try reading(plan, read: read, rates: rates, today: today) { return found }
        }
        return .unavailable(.noBudget)
    }

    private static func plans(
        covering category: EntityID<VeyrandiCore.Category>, read: FinancialEngineRead
    ) -> [BudgetPlan] {
        read.ledger.planning.budgets.filter { plan in
            let covers = plan.rules.contains { rule in rule.selection.categories.contains { $0.id == category } }
            return plan.budget.metadata.state.isActive && plan.budget.definition.mode == .expenseLimit && covers
        }
    }

    /// A plan with a value, a plan that lacks only rates, or nil for a plan with another gap.
    private static func reading(
        _ plan: BudgetPlan, read: FinancialEngineRead, rates: [ExchangeRateBasis]?, today: FinancialDate
    ) throws -> NativeCheckLine<NativeEnvelope>? {
        guard let period = NativeBudgetPace.currentPeriod(in: plan, today: today) else { return nil }
        let pace = try NativeBudgetPace.make(plan: plan, period: period, read: read, today: today, rates: rates ?? [])
        if let remaining = pace.remaining {
            return .value(
                .init(
                    name: plan.budget.definition.name, period: pace.period, remaining: remaining.money,
                    exactRemaining: remaining.exact))
        }
        let evaluation = try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: today, rates: rates ?? [])
        let calculations = evaluation.calculation.value ?? []
        guard let missing = missingRates(plan, period: period, calculations: calculations) else { return nil }
        let currency = plan.budget.definition.currency
        let todayRates = try NativeRatesToday(read: read, rates: rates, today: today, reportingCurrency: currency)
        return .unavailable(todayRates.gap(missing, to: currency))
    }

    /// The currencies that make `period` incomplete, or nil when another cause does too. A plan holds a limit only in
    /// the budget currency, so a period with a limit and an unknown capacity has an unknown carry, and the walk
    /// continues into the period before it, whose rollover is the cause. The walk ends at a period with a known
    /// capacity. A period without a limit is another cause.
    private static func missingRates(
        _ plan: BudgetPlan, period: BudgetPeriod, calculations: [BudgetPeriodCalculation]
    ) -> [Currency]? {
        guard var index = calculations.firstIndex(where: { $0.period == period.id }) else { return nil }
        let limits = plan.periods.reduce(into: [EntityID<BudgetPeriod>: Money?]()) { $0[$1.id] = $1.definition.limit }
        var missing: Set<Currency> = []
        while true {
            let calculation = calculations[index]
            let causes = calculation.gapCauses
            guard !causes.hasOther else { return nil }
            missing.formUnion(causes.missingRates)
            guard causes.capacityUnknown else { break }
            guard index > 0, limits[calculation.period] ?? nil != nil else { return nil }
            index -= 1
        }
        return missing.isEmpty ? nil : Array(missing)
    }

    /// The payees whose name is `name`, ignoring case.
    public static func payees(named name: String, in ledger: LedgerBook) -> Set<EntityID<Counterparty>> {
        let name = name.lowercased()
        return Set(ledger.catalog.counterparties.filter { $0.name.lowercased() == name }.map(\.id))
    }

    /// The category of the latest expense of a payee with the merchant name: the guess for a Wallet draft.
    public static func category(forMerchant merchant: String, ledger: LedgerBook) -> EntityID<VeyrandiCore.Category>? {
        let payees = payees(named: merchant, in: ledger)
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

/// The conversion of money with the rates of today, for one read. A value stays exact until a caller rounds it.
public struct NativeRatesToday: Sendable {
    private let context: FinancialCalculationContext
    /// False after a failed read of the currency settings: rates and the reporting currency are then unknown, not
    /// absent.
    public let isAvailable: Bool
    public var reportingCurrency: Currency { context.reportingCurrency }
    /// The rates to read with, or nil after a failed read.
    var settingsRates: [ExchangeRateBasis]? { isAvailable ? context.rates : nil }

    /// `rates` nil means that the currency settings could not be read.
    public init(
        read: FinancialEngineRead, rates: [ExchangeRateBasis]?, today: FinancialDate, reportingCurrency: Currency
    ) throws {
        isAvailable = rates != nil
        context = try FinancialCalculationContext(
            basis: read.basis, cutoff: today, reportingCurrency: reportingCurrency, rates: rates ?? [])
    }

    /// The rates for a price. The price currency stands in only for loaded settings with no reporting currency; after a
    /// failed read a caller checks `isAvailable` before it uses the reporting currency.
    public static func forPurchase(
        price: Money, read: FinancialEngineRead, rates: [ExchangeRateBasis]?, reportingCurrency: Currency?,
        today: FinancialDate
    ) throws -> Self {
        try .init(read: read, rates: rates, today: today, reportingCurrency: reportingCurrency ?? price.currency)
    }

    /// The exact value in `target`, or nil without a rate.
    func exact(_ money: Money, in target: Currency) throws -> ExactQuantity? {
        try context.converted(money, to: target)
    }

    /// The value rounded to the minor units of `target`, half to even, as other converted money.
    func rounded(_ quantity: ExactQuantity, to target: Currency) throws -> Money {
        try MoneyCalculations.quantize(quantity, using: DecimalQuantization(scale: target.minorUnits)).money
    }

    func missing(_ sources: [Currency], to target: Currency) -> NativeMissingRate {
        .init(sources: sources.sorted { $0.code < $1.code }, target: target, asOf: context.cutoff)
    }

    /// Why a conversion has no value: a missing rate, or a failed read that cannot say that a rate is missing.
    func gap(_ sources: [Currency], to target: Currency) -> NativeCheckGap {
        isAvailable ? .missingRate(missing(sources, to: target)) : .currencySettingsUnavailable
    }
}

/// Expenses less refunds in the reporting currency, each converted with the rate of today (F-035 budget logic). A
/// currency without a rate makes the total a missing rate that names each such currency; the total is never a partial
/// sum.
struct NativeNetSpending {
    private let rates: NativeRatesToday
    private var sum: ExactQuantity
    private var missing: Set<Currency> = []

    init(rates: NativeRatesToday) {
        self.rates = rates
        sum = MoneyCalculations.quantity(Money(.zero, currency: rates.reportingCurrency))
    }

    mutating func add(_ money: Money, refund: Bool) throws {
        guard let converted = try rates.exact(money, in: rates.reportingCurrency) else {
            missing.insert(money.currency)
            return
        }
        sum = try refund ? sum.subtracting(converted) : sum.adding(converted)
    }

    /// The net sum, rounded once. Only the final sum floors at zero, so a later expense still nets against a refund in
    /// the same period, and a refund cannot read as negative spending.
    func total() throws -> NativeNetTotal {
        let target = rates.reportingCurrency
        guard missing.isEmpty else {
            return rates.isAvailable
                ? .missingRate(rates.missing(Array(missing), to: target)) : .currencySettingsUnavailable
        }
        let floored = sum.value.isNegative ? ExactQuantity(value: .zero, unit: sum.unit) : sum
        return .value(try rates.rounded(floored, to: target))
    }
}
