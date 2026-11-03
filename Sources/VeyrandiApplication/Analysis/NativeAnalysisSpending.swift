public import Foundation
public import VeyrandiCore

/// The cutoff month through the cutoff, and the same day numbers of the previous month. A day that the previous
/// month does not have is its last day.
public struct NativeSpendingWindow: Hashable, Sendable {
    public let current: FinancialDateRange
    public let previous: FinancialDateRange

    public init(cutoff: FinancialDate) throws {
        let first = try FinancialDate(year: cutoff.year, month: cutoff.month, day: 1)
        current = try .init(start: first, end: cutoff)
        let last = try first.adding(days: -1)
        previous = try .init(
            start: FinancialDate(year: last.year, month: last.month, day: 1),
            end: FinancialDate(year: last.year, month: last.month, day: min(cutoff.day, last.day)))
    }

    /// The period of the run scope: both compared periods.
    public var scope: FinancialDateRange { get throws { try .init(start: previous.start, end: current.end) } }
}

/// Net spending of one category in both periods, with the events of its report rows.
public struct NativeSpendingCategoryFact: Hashable, Sendable {
    /// A random identity for the model. It has no meaning outside this run.
    public let id: String
    /// Nil for records without a category.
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

    public var kind: NativeAnalysisFactKind {
        guard let change = try? change else { return .unchanged }
        return change.isPositive ? .increase : (change.isNegative ? .decrease : .unchanged)
    }

    /// The same values without the identity of the run.
    func sameValues(as other: Self) -> Bool {
        category == other.category && name == other.name && current == other.current && previous == other.previous
            && events == other.events
    }
}

/// The exact aggregate of the spending question. The finance core calculates every amount; the model only
/// selects facts.
public struct NativeSpendingFacts: Hashable, Sendable {
    public let window: NativeSpendingWindow
    public let currency: Currency
    /// In rank order: the largest absolute change first.
    public let categories: [NativeSpendingCategoryFact]
    /// False when a report row of either period has no value or a value was rounded to the currency, so a total
    /// can miss an amount or be approximate.
    public let complete: Bool

    public init(
        window: NativeSpendingWindow, currency: Currency, categories: [NativeSpendingCategoryFact], complete: Bool
    ) {
        self.window = window; self.currency = currency; self.categories = categories; self.complete = complete
    }

    public var current: Money { get throws { try total(\.current) } }
    public var previous: Money { get throws { try total(\.previous) } }
    public var change: Money { get throws { try current.subtracting(previous) } }

    /// The model sees the largest changes only. All categories still shows every fact.
    public static let modelLimit = 20

    /// The facts that the model may select: the first `modelLimit` in rank order.
    var offered: ArraySlice<NativeSpendingCategoryFact> { categories.prefix(Self.modelLimit) }

    var descriptors: [NativeAnalysisFactDescriptor] {
        offered.enumerated().map { .init(id: $1.id, kind: $1.kind, rank: $0 + 1) }
    }

    func sameValues(as other: Self) -> Bool {
        window == other.window && currency == other.currency && complete == other.complete
            && categories.count == other.categories.count
            && zip(categories, other.categories).allSatisfy { $0.sameValues(as: $1) }
    }

    private func total(_ value: KeyPath<NativeSpendingCategoryFact, Money>) throws -> Money {
        try categories.reduce(Money(.zero, currency: currency)) { try $0.adding($1[keyPath: value]) }
    }
}

public extension NativeAnalysisQuestion {
    /// The run scope that the reviewed request of this question must name.
    func scope(spaceID: SpaceID, cutoff: FinancialDate) throws -> AnalysisScope {
        let expected = try NativeAnalysisValidation.expectedScope(self, cutoff: cutoff)
        return try AnalysisScope(spaces: [spaceID], domains: expected.domains, period: expected.period)
    }
}

enum NativeSpendingCalculation {
    /// The selected accounts must share one currency, so no exchange rate enters the totals.
    static func facts(
        _ request: NativeAccountAnalysisRequest, read: FinancialEngineRead
    ) throws -> NativeSpendingFacts {
        let units = try request.selectedUnits.map { id in
            guard let unit = read.ledger.units.first(where: { $0.id == id && $0.metadata.state.isActive }) else {
                throw NativeAnalysisFailure.invalidScope
            }
            return unit
        }
        let currencies = Set(units.map(\.currency))
        guard currencies.count == 1, let currency = currencies.first else {
            throw NativeAnalysisFailure.mixedCurrencies
        }
        var selection = FinancialReportSelection()
        selection.accounts = Set(units.map(\.account))
        selection.currencies = [currency]
        let window = try NativeSpendingWindow(cutoff: request.cutoff)
        func report(_ period: FinancialDateRange) throws -> FinancialReport {
            let result = try NativeFinancialReport.calculate(
                read: read, query: .init(period: period, selection: selection), cutoff: request.cutoff,
                reportingCurrency: currency)
            guard let value = result.value else { throw NativeAnalysisFailure.invalidScope }
            return value
        }
        let current = try report(window.current), previous = try report(window.previous)
        var rounded = false
        let now = try spending(current, rounded: &rounded), before = try spending(previous, rounded: &rounded)
        let zero = Money(.zero, currency: currency)
        let keys = Set(now.keys).union(before.keys)
        let categories = try keys.compactMap { key -> NativeSpendingCategoryFact? in
            let currentValue = now[key]?.money ?? zero, previousValue = before[key]?.money ?? zero
            guard !currentValue.isZero || !previousValue.isZero else { return nil }
            var events: [ScopedReference<LedgerEvent>] = []
            for event in (now[key]?.events ?? []) + (before[key]?.events ?? []) where !events.contains(event) {
                events.append(event)
            }
            let name = key.flatMap { key in read.ledger.catalog.categories.first { $0.id == key.id }?.name } ?? ""
            return .init(category: key, name: name, current: currentValue, previous: previousValue, events: events)
        }.sorted(by: precedes)
        return .init(
            window: window, currency: currency, categories: categories,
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
            // A share can give a value with more decimals than the currency; it is then rounded and approximate.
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

    /// The largest absolute change first; equal changes in category order, with no category first.
    private static func precedes(_ first: NativeSpendingCategoryFact, _ second: NativeSpendingCategoryFact) -> Bool {
        let left = magnitude(first), right = magnitude(second)
        if left != right { return left > right }
        guard let one = first.category?.id.rawValue.uuidString else { return second.category != nil }
        guard let two = second.category?.id.rawValue.uuidString else { return false }
        return one < two
    }

    private static func magnitude(_ fact: NativeSpendingCategoryFact) -> ExactDecimal {
        guard let amount = try? fact.change.amount else { return .zero }
        return amount.isNegative ? ((try? amount.negated()) ?? .zero) : amount
    }
}
