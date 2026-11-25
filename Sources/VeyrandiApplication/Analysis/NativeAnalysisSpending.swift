public import Foundation
public import VeyrandiCore

public struct NativeSpendingRequest: Hashable, Sendable {
    public enum Period: Hashable, Sendable {
        case month
        case days(Int)
        case since(FinancialDate)
    }

    public static let longestPeriod = 366

    public static func earliestStart(cutoff: FinancialDate) throws -> FinancialDate {
        try cutoff.adding(days: 1 - longestPeriod)
    }

    public let period: Period
    public let currency: Currency?
    public let rates: [ExchangeRateBasis]

    public init(period: Period = .month, currency: Currency? = nil, rates: [ExchangeRateBasis] = []) {
        self.period = period; self.currency = currency; self.rates = rates
    }
}

public struct NativeSpendingWindow: Hashable, Sendable {
    public let current: FinancialDateRange
    public let previous: FinancialDateRange

    public init(_ period: NativeSpendingRequest.Period, cutoff: FinancialDate) throws {
        switch period {
        case .month: try self.init(cutoff: cutoff)
        case .days(let count):
            try self.init(start: cutoff.adding(days: 1 - count), cutoff: cutoff)
        case .since(let start): try self.init(start: start, cutoff: cutoff)
        }
    }

    init(start: FinancialDate, cutoff: FinancialDate) throws {
        let length = start.days(to: cutoff) + 1
        guard (1...NativeSpendingRequest.longestPeriod).contains(length) else {
            throw NativeAnalysisFailure.invalidScope
        }
        current = try .init(start: start, end: cutoff)
        previous = try .init(start: start.adding(days: -length), end: start.adding(days: -1))
    }

    public init(cutoff: FinancialDate) throws {
        let first = try FinancialDate(year: cutoff.year, month: cutoff.month, day: 1)
        current = try .init(start: first, end: cutoff)
        let last = try first.adding(days: -1)
        previous = try .init(
            start: FinancialDate(year: last.year, month: last.month, day: 1),
            end: FinancialDate(year: last.year, month: last.month, day: min(cutoff.day, last.day)))
    }

    public var scope: FinancialDateRange { get throws { try .init(start: previous.start, end: current.end) } }
}

public struct NativeSpendingCategoryFact: Hashable, Sendable {
    public let id: String
    public let category: ScopedReference<VeyrandiCore.Category>?
    public let name: String
    public let current: Money
    public let previous: Money
    public let events: [ScopedReference<LedgerEvent>]

    public init(
        id: String = UUID().uuidString, category: ScopedReference<VeyrandiCore.Category>?, name: String,
        current: Money, previous: Money, events: [ScopedReference<LedgerEvent>]
    ) {
        self.id = id; self.category = category; self.name = name; self.current = current
        self.previous = previous; self.events = events
    }

    public var change: Money { get throws { try current.subtracting(previous) } }

    func sameValues(as other: Self) -> Bool {
        category == other.category && name == other.name && current == other.current && previous == other.previous
            && events == other.events
    }
}

public struct NativeSpendingFacts: Hashable, Sendable {
    public let window: NativeSpendingWindow
    public let currency: Currency
    public let categories: [NativeSpendingCategoryFact]
    public let complete: Bool

    public init(
        window: NativeSpendingWindow, currency: Currency, categories: [NativeSpendingCategoryFact], complete: Bool
    ) {
        self.window = window; self.currency = currency; self.categories = categories; self.complete = complete
    }

    public var current: Money { get throws { try total(\.current) } }
    public var previous: Money { get throws { try total(\.previous) } }
    public var change: Money { get throws { try current.subtracting(previous) } }

    public static let modelLimit = 20

    var offered: ArraySlice<NativeSpendingCategoryFact> { categories.prefix(Self.modelLimit) }

    func sameValues(as other: Self) -> Bool {
        window == other.window && currency == other.currency && complete == other.complete
            && categories.count == other.categories.count
            && zip(categories, other.categories).allSatisfy { $0.sameValues(as: $1) }
    }

    private func total(_ value: KeyPath<NativeSpendingCategoryFact, Money>) throws -> Money {
        try categories.reduce(Money(.zero, currency: currency)) { try $0.adding($1[keyPath: value]) }
    }
}

enum NativeSpendingCalculation {
    static func facts(
        _ request: NativeAccountAnalysisRequest, read: FinancialEngineRead
    ) throws -> NativeSpendingFacts {
        try facts(units: request.selectedUnits, spending: request.spending, cutoff: request.cutoff, read: read)
    }

    static func facts(
        units ids: Set<EntityID<AccountUnit>>, spending options: NativeSpendingRequest, cutoff: FinancialDate,
        read: FinancialEngineRead
    ) throws -> NativeSpendingFacts {
        let units = try ids.map { id in
            guard let unit = read.ledger.units.first(where: { $0.id == id && $0.metadata.state.isActive }) else {
                throw NativeAnalysisFailure.invalidScope
            }
            return unit
        }
        let currencies = Set(units.map(\.currency))
        guard let currency = currencies.count == 1 ? currencies.first : options.currency else {
            throw NativeAnalysisFailure.mixedCurrencies
        }
        let rates = currencies == [currency] ? [] : options.rates
        var selection = FinancialReportSelection()
        selection.accounts = Set(units.map(\.account))
        selection.currencies = currencies
        let window = try NativeSpendingWindow(options.period, cutoff: cutoff)
        func report(_ period: FinancialDateRange) throws -> FinancialReport {
            let result = try NativeFinancialReport.calculate(
                read: read, query: .init(period: period, selection: selection), cutoff: cutoff,
                reportingCurrency: currency, rates: rates)
            guard let value = result.value else { throw NativeAnalysisFailure.invalidScope }
            return value
        }
        let current = try report(window.current), previous = try report(window.previous)
        var rounded = false
        let now = try spending(current, rounded: &rounded), before = try spending(previous, rounded: &rounded)
        let zero = Money(.zero, currency: currency)
        let keys = Set(now.keys).union(before.keys)
        let categories = keys.compactMap { key -> NativeSpendingCategoryFact? in
            let currentValue = now[key]?.money ?? zero, previousValue = before[key]?.money ?? zero
            guard !currentValue.isZero || !previousValue.isZero else { return nil }
            var events: [ScopedReference<LedgerEvent>] = []
            for event in (now[key]?.events ?? []) + (before[key]?.events ?? []) where !events.contains(event) {
                events.append(event)
            }
            let name = key.flatMap { key in read.ledger.catalog.categories.first { $0.id == key.id }?.name } ?? ""
            return .init(category: key, name: name, current: currentValue, previous: previousValue, events: events)
        }
        let ranked = try categories.map { (fact: $0, size: try magnitude($0)) }.sorted(by: precedes).map(\.fact)
        return .init(
            window: window, currency: currency, categories: ranked,
            complete: current.flowTotalsComplete && previous.flowTotalsComplete && !rounded)
    }

    private static func spending(
        _ report: FinancialReport, rounded: inout Bool
    ) throws -> [ScopedReference<VeyrandiCore.Category>?: (money: Money, events: [ScopedReference<LedgerEvent>])] {
        var result: [ScopedReference<VeyrandiCore.Category>?: (Money, [ScopedReference<LedgerEvent>])] = [:]
        for group in try report.grouped(by: .category) {
            guard case .category(let key) = group.key else { continue }
            guard case .money(let currency) = group.netSpending.unit else {
                throw DomainValidationError.currencyMismatch
            }
            let quantized = try MoneyCalculations.quantize(group.netSpending, using: .init(scale: currency.minorUnits))
            if quantized.quantization.wasRounded { rounded = true }
            let money = quantized.money
            var events: [ScopedReference<LedgerEvent>] = []
            for row in group.rows where (row.expense || row.refund) && !events.contains(row.event) {
                events.append(row.event)
            }
            result[key] = (money, events)
        }
        return result
    }

    private static func precedes(
        _ first: (fact: NativeSpendingCategoryFact, size: ExactDecimal),
        _ second: (fact: NativeSpendingCategoryFact, size: ExactDecimal)
    ) -> Bool {
        if first.size != second.size { return first.size > second.size }
        guard let one = first.fact.category?.id.rawValue.uuidString else { return second.fact.category != nil }
        guard let two = second.fact.category?.id.rawValue.uuidString else { return false }
        return one < two
    }

    private static func magnitude(_ fact: NativeSpendingCategoryFact) throws -> ExactDecimal {
        let amount = try fact.change.amount
        return amount.isNegative ? try amount.negated() : amount
    }
}
