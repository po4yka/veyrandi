public import Foundation
public import VeyrandiCore

extension NativePurchaseChecks {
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

    /// The expense records that the similar purchases line counts, newest first, for its record list.
    public static func similarRecords(
        _ input: NativePurchaseCheckInput, ledger: LedgerBook, today: FinancialDate
    ) throws -> [EntityID<LedgerEvent>] {
        let window = try FinancialDateRange(start: today.adding(days: -(similarDays - 1)), end: today)
        return records(input, ledger: ledger, in: window)
    }

    /// The expense records in `window` with the payee, or with a split in the category or its subcategories, newest
    /// first. A cap of a commitment opens the same list for its period.
    public static func records(
        _ input: NativePurchaseCheckInput, ledger: LedgerBook, in window: FinancialDateRange
    ) -> [EntityID<LedgerEvent>] {
        guard input.category != nil || !input.payees.isEmpty else { return [] }
        let records = Dictionary(uniqueKeysWithValues: ledger.catalog.categories.map { ($0.id, $0) })
        return ledger.events.filter { event in
            event.metadata.state.hasFinancialEffect && window.contains(event.dates.financialDate)
                && event.components.contains { component in
                    component.purpose == .expense
                        && !similarAmounts(component, in: event, input, records: records).isEmpty
                }
        }
        .sorted { $0.dates.financialDate > $1.dates.financialDate }.map(\.id)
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
