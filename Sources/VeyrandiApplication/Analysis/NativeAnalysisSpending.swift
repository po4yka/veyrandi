public import Foundation
public import VeyrandiCore

public struct NativeSpendingRequest: Hashable, Sendable {
    public enum Period: Hashable, Sendable {
        case month
        case days(Int)
        case since(FinancialDate)
        case weeks(ending: FinancialDate, includesImported: Bool, category: EntityID<VeyrandiCore.Category>?)
        case work(FinancialDateRange, NativeWorkAnalysis)
        case subscriptionYear(FinancialDateRange)

        public var workComparison: NativeWorkAnalysis? {
            if case .work(_, let work) = self { work } else { nil }
        }

        public var requiresAccounts: Bool { !isForecast && workComparison == nil }

        public var includesHistoricalAccounts: Bool {
            if case .weeks = self { true } else { false }
        }

        public var isForecast: Bool {
            if case .subscriptionYear = self { true } else { false }
        }

        public var cardRange: FinancialDateRange? {
            get throws {
                switch self {
                case .weeks(let end, _, _): try .init(start: end.adding(days: -13), end: end)
                case .work(let range, _), .subscriptionYear(let range): range
                case .month, .days, .since: nil
                }
            }
        }

        public var isCard: Bool {
            switch self {
            case .weeks, .work, .subscriptionYear: true
            case .month, .days, .since: false
            }
        }
    }

    public static let longestPeriod = 366

    public static func earliestStart(cutoff: FinancialDate) throws -> FinancialDate {
        try cutoff.adding(days: 1 - longestPeriod)
    }

    func reportingCurrency(for currencies: Set<Currency>) -> Currency? {
        period.isCard || currencies.count != 1 ? currency : currencies.first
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
    public let previous: FinancialDateRange?

    public init(_ period: NativeSpendingRequest.Period, cutoff: FinancialDate) throws {
        switch period {
        case .weeks(let end, _, _):
            guard end <= cutoff else { throw NativeAnalysisFailure.invalidScope }
            try self.init(start: end.adding(days: -6), cutoff: end)
        case .work(let range, _):
            guard range.start.days(to: range.end) < NativeSpendingRequest.longestPeriod else {
                throw NativeAnalysisFailure.invalidScope
            }
            self.init(single: range)
        case .subscriptionYear(let range):
            guard range == (try NativeSubscriptionPlan.window(after: cutoff)) else {
                throw NativeAnalysisFailure.invalidScope
            }
            self.init(single: range)
        case .month: try self.init(cutoff: cutoff)
        case .days(let count):
            try self.init(start: cutoff.adding(days: 1 - count), cutoff: cutoff)
        case .since(let start): try self.init(start: start, cutoff: cutoff)
        }
    }

    private init(single: FinancialDateRange) {
        current = single
        previous = nil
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

    public var scope: FinancialDateRange {
        get throws { try .init(start: previous?.start ?? current.start, end: current.end) }
    }
}

public struct NativeSpendingCategoryFact: Hashable, Sendable {
    public let id: String
    public let category: ScopedReference<VeyrandiCore.Category>?
    public let name: String
    public let amounts: NativeSpendingTotals
    public var current: Money { amounts.current }
    public var previous: Money { amounts.previous }
    public var change: Money { amounts.change }
    public let events: [ScopedReference<LedgerEvent>]

    public init(
        id: String = UUID().uuidString, category: ScopedReference<VeyrandiCore.Category>?, name: String,
        amounts: NativeSpendingTotals, events: [ScopedReference<LedgerEvent>]
    ) {
        self.id = id; self.category = category; self.name = name; self.amounts = amounts; self.events = events
    }

    func sameValues(as other: Self) -> Bool {
        category == other.category && name == other.name && amounts == other.amounts && events == other.events
    }
}

public struct NativeSubscriptionForecast: Hashable, Sendable {
    public let total: Money
    public let months: [Money]
    public let subscriptions: Int
    public let excluded: Int

    public init(total: Money, months: [Money], subscriptions: Int, excluded: Int) throws {
        guard months.count == 12, subscriptions >= 0, excluded >= 0,
            try months.reduce(Money(.zero, currency: total.currency), { try $0.adding($1) }) == total
        else { throw NativeAnalysisFailure.invalidOutput }
        self.total = total
        self.months = months
        self.subscriptions = subscriptions
        self.excluded = excluded
    }
}

public struct NativeSpendingFacts: Hashable, Sendable {
    public let window: NativeSpendingWindow
    public let currency: Currency
    public let categories: [NativeSpendingCategoryFact]
    public let complete: Bool
    public let forecast: NativeSubscriptionForecast?
    public let totals: NativeSpendingTotals?
    public let converted: Bool

    public init(
        window: NativeSpendingWindow, currency: Currency, categories: [NativeSpendingCategoryFact], complete: Bool,
        totals: NativeSpendingTotals?, converted: Bool, forecast: NativeSubscriptionForecast? = nil
    ) {
        self.forecast = forecast
        self.totals = totals
        self.converted = converted
        self.window = window; self.currency = currency; self.categories = categories; self.complete = complete
    }

    public var current: Money { get throws { try spendingTotals.current } }
    public var previous: Money { get throws { try spendingTotals.previous } }
    public var change: Money { get throws { try spendingTotals.change } }

    private var spendingTotals: NativeSpendingTotals {
        get throws {
            guard let totals else { throw NativeAnalysisFailure.invalidScope }
            return totals
        }
    }

    public static let modelLimit = 20

    var offered: ArraySlice<NativeSpendingCategoryFact> { categories.prefix(Self.modelLimit) }

    func sameValues(as other: Self) -> Bool {
        totals == other.totals && converted == other.converted && forecast == other.forecast
            && window == other.window && currency == other.currency && complete == other.complete
            && categories.count == other.categories.count
            && zip(categories, other.categories).allSatisfy { $0.sameValues(as: $1) }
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
        func eligible(_ state: LifecycleState) -> Bool {
            options.period.includesHistoricalAccounts ? state.hasFinancialEffect : state.isActive
        }
        let units = try ids.map { id in
            guard let unit = read.ledger.units.first(where: { $0.id == id && eligible($0.metadata.state) }),
                read.ledger.accounts.contains(where: { $0.id == unit.account.id && eligible($0.metadata.state) })
            else {
                throw NativeAnalysisFailure.invalidScope
            }
            return unit
        }
        let currencies = Set(units.map(\.currency))
        guard let currency = options.reportingCurrency(for: currencies) else {
            throw NativeAnalysisFailure.mixedCurrencies
        }
        let window = try NativeSpendingWindow(options.period, cutoff: cutoff)
        if let work = options.period.workComparison {
            guard ids.isEmpty, work.cost.currency == currency, options.rates.isEmpty else {
                throw NativeAnalysisFailure.invalidScope
            }
            return .init(
                window: window, currency: currency, categories: [], complete: true, totals: nil,
                converted: work.converted)
        }
        if options.period.isForecast {
            return try forecast(window: window, currency: currency, cutoff: cutoff, read: read)
        }
        guard !ids.isEmpty, let previous = window.previous else { throw NativeAnalysisFailure.invalidScope }
        let rates = options.period.isCard || currencies != [currency] ? options.rates : []
        var selection = FinancialReportSelection()
        selection.units = Set(ids.map { .init(spaceID: read.basis.spaceID, id: $0) })
        if case .weeks(_, let imported, let category) = options.period {
            selection.includesImported = imported
            if let category { selection.categories = [.init(spaceID: read.basis.spaceID, id: category)] }
        }
        func report(_ period: FinancialDateRange) throws -> FinancialReport {
            let result = try NativeFinancialReport.calculate(
                read: read, query: .init(period: period, selection: selection), cutoff: cutoff,
                reportingCurrency: currency, rates: rates)
            guard let value = result.value else { throw NativeAnalysisFailure.invalidScope }
            return value
        }
        return try spendingFacts(
            current: report(window.current), previous: report(previous), window: window, currency: currency,
            read: read)
    }

    private static func spendingFacts(
        current: FinancialReport, previous: FinancialReport, window: NativeSpendingWindow,
        currency: Currency, read: FinancialEngineRead
    ) throws -> NativeSpendingFacts {
        var rounded = false
        let totals = try NativeSpendingTotals(
            current: current.totals.netSpending, previous: previous.totals.netSpending,
            estimates: .init(
                previous: NativeOverviewQualification.spending(previous.totals.netSpending, rows: previous.rows),
                current: NativeOverviewQualification.spending(current.totals.netSpending, rows: current.rows)),
            rounded: &rounded)
        let now = try spending(current), before = try spending(previous)
        let zero = ExactQuantity(value: .zero, unit: .money(currency))
        let keys = Set(now.keys).union(before.keys)
        let categories = try keys.compactMap { key -> NativeSpendingCategoryFact? in
            let currentValue = now[key]?.amount ?? zero, previousValue = before[key]?.amount ?? zero
            guard !currentValue.value.isZero || !previousValue.value.isZero else { return nil }
            let amounts = try NativeSpendingTotals(
                current: currentValue, previous: previousValue,
                estimates: .init(previous: before[key]?.estimated ?? false, current: now[key]?.estimated ?? false),
                rounded: &rounded)
            var events: [ScopedReference<LedgerEvent>] = []
            for event in (now[key]?.events ?? []) + (before[key]?.events ?? []) where !events.contains(event) {
                events.append(event)
            }
            let name = key.flatMap { key in read.ledger.catalog.categories.first { $0.id == key.id }?.name } ?? ""
            return .init(category: key, name: name, amounts: amounts, events: events)
        }
        let ranked = categories.map { (fact: $0, size: magnitude($0)) }.sorted(by: precedes).map(\.fact)
        func converted(_ report: FinancialReport) -> Bool {
            report.rows.contains { ($0.expense || $0.refund) && $0.original.currency != currency }
        }
        return .init(
            window: window, currency: currency, categories: ranked,
            complete: current.flowTotalsComplete && previous.flowTotalsComplete && !rounded,
            totals: totals, converted: converted(current) || converted(previous))
    }

    private static func forecast(
        window: NativeSpendingWindow, currency: Currency, cutoff: FinancialDate, read: FinancialEngineRead
    ) throws -> NativeSpendingFacts {
        let plan = try NativeSubscriptionPlan.make(
            plans: read.ledger.planning.subscriptions, today: cutoff, reportingCurrency: currency)
        guard plan.window == window.current, plan.isComplete, let total = plan.total else {
            throw NativeAnalysisFailure.invalidScope
        }
        let forecast = try NativeSubscriptionForecast(
            total: total, months: plan.months.map(\.total), subscriptions: plan.rows.count,
            excluded: plan.otherCurrency.count)
        return .init(
            window: window, currency: currency, categories: [], complete: true,
            totals: nil, converted: false, forecast: forecast)
    }

    private typealias Group = (amount: ExactQuantity, events: [ScopedReference<LedgerEvent>], estimated: Bool)

    private static func spending(_ report: FinancialReport) throws -> [ScopedReference<VeyrandiCore.Category>?: Group] {
        var result: [ScopedReference<VeyrandiCore.Category>?: Group] = [:]
        for group in try report.grouped(by: .category) {
            guard case .category(let key) = group.key else { continue }
            var events: [ScopedReference<LedgerEvent>] = []
            for row in group.rows where (row.expense || row.refund) && !events.contains(row.event) {
                events.append(row.event)
            }
            let estimated = try NativeOverviewQualification.spending(group.netSpending, rows: group.rows)
            result[key] = (group.netSpending, events, estimated)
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

    private static func magnitude(_ fact: NativeSpendingCategoryFact) -> ExactDecimal {
        let amount = fact.change.amount
        return amount.isNegative ? amount.negated() : amount
    }
}
