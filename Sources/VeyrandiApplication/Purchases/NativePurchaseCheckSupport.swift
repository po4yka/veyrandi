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
        return .value(.init(count: count, total: try rates.isAvailable ? net.total() : .currencySettingsUnavailable))
    }

    public static func similarRecords(
        _ input: NativePurchaseCheckInput, ledger: LedgerBook, today: FinancialDate
    ) throws -> [EntityID<LedgerEvent>] {
        let window = try FinancialDateRange(start: today.adding(days: -(similarDays - 1)), end: today)
        return records(input, ledger: ledger, in: window)
    }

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

public struct NativeRatesToday: Sendable {
    private let context: FinancialCalculationContext
    public let isAvailable: Bool
    public var reportingCurrency: Currency { context.reportingCurrency }
    var settingsRates: [ExchangeRateBasis]? { isAvailable ? context.rates : nil }

    public init(
        read: FinancialEngineRead, rates: [ExchangeRateBasis]?, today: FinancialDate, reportingCurrency: Currency
    ) throws {
        isAvailable = rates != nil
        context = try FinancialCalculationContext(
            basis: read.basis, cutoff: today, reportingCurrency: reportingCurrency, rates: rates ?? [])
    }

    public static func forPurchase(
        price: Money, read: FinancialEngineRead, rates: [ExchangeRateBasis]?, reportingCurrency: Currency?,
        today: FinancialDate
    ) throws -> Self {
        try .init(read: read, rates: rates, today: today, reportingCurrency: reportingCurrency ?? price.currency)
    }

    func exact(_ money: Money, in target: Currency) throws -> ExactQuantity? {
        try context.converted(money, to: target)
    }

    func rounded(_ quantity: ExactQuantity, to target: Currency) throws -> Money {
        try MoneyCalculations.quantize(quantity, using: DecimalQuantization(scale: target.minorUnits)).money
    }

    func missing(_ sources: [Currency], to target: Currency) -> NativeMissingRate {
        .init(sources: sources.sorted { $0.code < $1.code }, target: target, asOf: context.cutoff)
    }

    func gap(_ sources: [Currency], to target: Currency) -> NativeCheckGap {
        isAvailable ? .missingRate(missing(sources, to: target)) : .currencySettingsUnavailable
    }
}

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
