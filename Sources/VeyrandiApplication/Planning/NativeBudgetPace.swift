import Foundation
public import VeyrandiCore

/// One amount of a budget view at display precision. `isEstimated` is true when quantization rounded the exact
/// value, and the view then shows the ≈ sign.
public struct NativeBudgetFigure: Hashable, Sendable {
    public let money: Money
    public let isEstimated: Bool
    /// The value before display rounding, for a calculation that continues from it.
    public let exact: ExactQuantity

    /// `nil` when the quantity is missing, is not money, or cannot be quantized.
    public init?(_ quantity: ExactQuantity?) {
        guard let quantity, let shown = try? NativeBudgetAnalysis.displayAmount(quantity) else { return nil }
        money = shown.money
        isEstimated = shown.quantization.wasRounded
        exact = quantity
    }

    /// The amount as a plot coordinate. It is geometry only and never becomes a shown or spoken amount.
    public var plotted: Double { NSDecimalNumber(decimal: money.amount.decimalValue).doubleValue }
}

/// The even pace of the period: the line for each day, the amount at today, and the pace status.
public struct NativeBudgetEvenPace: Hashable, Sendable {
    public enum Status: Hashable, Sendable {
        case onPace
        case ahead(NativeBudgetFigure)
        case over
    }
    /// The even-pace amount of each day of the whole period, as plot values.
    public let line: [NativeBudgetPace.Vertex]
    /// The even-pace amount at today; nil when today is outside the period.
    public let amount: NativeBudgetFigure?
    /// The even-pace amount at today as a share of the limit, from 0 to 1, for the tick on a bar.
    public let share: Double?
    public let status: Status
}

/// The projection of the budget pace chart (DESIGN.md section 5, Planning): the cumulative recorded spending of
/// one period by day, the limit, the today marker, the even pace, and the readout values. The even pace follows
/// the owner decision of 2026-11-09: planned payments count in full on their due day, the rest spreads by day.
public struct NativeBudgetPace: Hashable, Sendable {
    public enum State: Hashable, Sendable {
        /// The values and the series are complete.
        case ready
        /// A gap affects the period, such as a missing limit or rate: it has no chart and no values.
        case incomplete
        /// The period has no calculation, such as a period of an inactive budget.
        case unavailable
    }

    /// One day of the series. The series holds a day's cumulative value from the start of that day.
    public struct Day: Hashable, Sendable, Identifiable {
        public let day: FinancialDate
        /// The exact spending of this day, zero when there is none.
        public let spending: ExactQuantity
        /// The exact total from the start of the period through this day.
        public let cumulative: ExactQuantity
        public let cumulativeFigure: NativeBudgetFigure
        /// The cumulative total is above the effective limit.
        public let isOver: Bool
        public var plotted: Double { cumulativeFigure.plotted }
        public var id: FinancialDate { day }
    }

    /// A corner of the staircase that is drawn above the limit, in plot coordinates.
    public struct Vertex: Hashable, Sendable {
        public let day: FinancialDate
        public let value: Double
    }

    public let period: FinancialDateRange
    public let currency: Currency
    public let state: State
    /// The marker day, present only when today is inside the period.
    public let today: FinancialDate?
    /// One row per day from the start of the period through today, or through its end for a past period.
    public let days: [Day]
    /// The effective capacity of the period, which includes the rollover carry.
    public let limit: NativeBudgetFigure?
    public let spent: NativeBudgetFigure?
    /// The limit less the spending, shown as Left when it is not negative.
    public let remaining: NativeBudgetFigure?
    /// The positive amount above the limit, shown as Over.
    public let overBy: NativeBudgetFigure?
    /// The parts of the step line above the limit. Each starts at the limit on the day the line crosses it.
    public let overRuns: [[Vertex]]
    /// The vertical plot domain: the baseline, the limit, and the series, with headroom above.
    public let yDomain: ClosedRange<Double>
    /// Nil when the period is not ready or a planned payment has no rate.
    public let even: NativeBudgetEvenPace?

    public var isOver: Bool { overBy != nil }

    /// The period that contains `today`; the first period when today is before the first one, and the last when
    /// today is after the horizon. Periods without financial effect do not count.
    public static func currentPeriod(in plan: BudgetPlan, today: FinancialDate) -> BudgetPeriod? {
        let periods = plan.periods.filter { $0.metadata.state.hasFinancialEffect }
            .sorted { $0.definition.dates.start < $1.definition.dates.start }
        if let current = periods.first(where: { $0.definition.dates.contains(today) }) { return current }
        guard let first = periods.first else { return nil }
        return today < first.definition.dates.start ? first : periods.last
    }

    /// The pace of one period of an expense-limit budget, read at `today`. The exact values come from
    /// `NativeBudgetAnalysis` and `BudgetEngine.dailySpending`, so the series ends on the spending of the readout.
    public static func make(
        plan: BudgetPlan, period: BudgetPeriod, read: FinancialEngineRead, today: FinancialDate,
        rates: [ExchangeRateBasis] = []
    ) throws -> NativeBudgetPace {
        guard plan.budget.definition.mode == .expenseLimit else {
            throw DomainValidationError.invalidValue("budget pace mode")
        }
        guard plan.periods.contains(where: { $0.id == period.id }) else {
            throw DomainValidationError.missingReference("budget period")
        }
        let evaluation = try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: today, rates: rates)
        guard let calculation = evaluation.calculation.value?.first(where: { $0.period == period.id }) else {
            return .withoutChart(period, plan: plan, state: .unavailable)
        }
        guard calculation.isComplete, let capacity = calculation.capacity, let remaining = calculation.remaining else {
            return .withoutChart(period, plan: plan, state: .incomplete)
        }
        let daily = try dailySpending(plan: plan, period: period, read: read, today: today, rates: rates)
        guard daily.gaps.isEmpty, let spending = daily.value else {
            return .withoutChart(period, plan: plan, state: .incomplete)
        }
        let days = try rows(of: period, spending: spending, capacity: capacity, today: today)
        let total = days.last?.cumulative ?? ExactQuantity(value: .zero, unit: calculation.spending.unit)
        guard try total.value.compared(to: calculation.spending.value) == .orderedSame else {
            throw DomainValidationError.invalidValue("budget daily spending total")
        }
        let even = try evenPace(
            plan: plan, period: period, at: (read, today, rates), figures: (capacity, calculation.spending))
        return try ready(
            period: period, plan: plan, days: days, today: today,
            figures: (capacity, calculation.spending, remaining)
        ).with(even: even)
    }

    private static func dailySpending(
        plan: BudgetPlan, period: BudgetPeriod, read: FinancialEngineRead, today: FinancialDate,
        rates: [ExchangeRateBasis]
    ) throws -> FinancialCalculationResult<[FinancialDate: ExactQuantity]> {
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: today, reportingCurrency: plan.budget.definition.currency, rates: rates)
        var selection = BudgetCalculationSelection()
        selection.rules = plan.rules
        return try BudgetEngine.dailySpending(
            .init(budget: plan.budget, periods: plan.periods, ledger: read.ledger, selection: selection),
            period: period, context: context, current: read.basis)
    }

    private static func rows(
        of period: BudgetPeriod, spending: [FinancialDate: ExactQuantity], capacity: ExactQuantity,
        today: FinancialDate
    ) throws -> [Day] {
        let dates = period.definition.dates
        var total = ExactQuantity(value: .zero, unit: capacity.unit)
        var days: [Day] = []
        var day = dates.start
        while day <= min(dates.end, today) {
            let spent = spending[day] ?? ExactQuantity(value: .zero, unit: capacity.unit)
            total = try total.adding(spent)
            guard let figure = NativeBudgetFigure(total) else {
                throw DomainValidationError.invalidValue("budget cumulative spending")
            }
            let isOver = try total.value.compared(to: capacity.value) == .orderedDescending
            days.append(Day(day: day, spending: spent, cumulative: total, cumulativeFigure: figure, isOver: isOver))
            day = try day.adding(days: 1)
        }
        return days
    }

    private static func ready(
        period: BudgetPeriod, plan: BudgetPlan, days: [Day], today: FinancialDate,
        figures: (capacity: ExactQuantity, spending: ExactQuantity, remaining: ExactQuantity)
    ) throws -> NativeBudgetPace {
        guard let limit = NativeBudgetFigure(figures.capacity), let spent = NativeBudgetFigure(figures.spending),
            let remaining = NativeBudgetFigure(figures.remaining)
        else { return .withoutChart(period, plan: plan, state: .unavailable) }
        let over = figures.remaining.value.isNegative
        let overBy = try over ? NativeBudgetFigure(figures.remaining.negated()) : nil
        var runs = OverRuns(limit: limit.plotted)
        for (index, day) in days.enumerated() {
            runs.add(day, previous: index > 0 ? days[index - 1] : nil, isLast: index == days.count - 1)
        }
        let dates = period.definition.dates
        return NativeBudgetPace(
            period: dates, currency: plan.budget.definition.currency, state: .ready,
            today: dates.contains(today) ? today : nil, days: days, limit: limit, spent: spent,
            remaining: remaining, overBy: overBy, overRuns: runs.runs,
            yDomain: domain(plotted: days.map(\.plotted), limit: limit.plotted), even: nil)
    }

    /// The same projection with its even pace; the plot domain also reaches the even-pace line.
    private func with(even: NativeBudgetEvenPace?) -> NativeBudgetPace {
        NativeBudgetPace(
            period: period, currency: currency, state: state, today: today, days: days, limit: limit, spent: spent,
            remaining: remaining, overBy: overBy, overRuns: overRuns,
            yDomain: Self.domain(
                plotted: days.map(\.plotted) + (even?.line.map(\.value) ?? []), limit: limit?.plotted ?? 0),
            even: even)
    }

    private static func withoutChart(_ period: BudgetPeriod, plan: BudgetPlan, state: State) -> NativeBudgetPace {
        NativeBudgetPace(
            period: period.definition.dates, currency: plan.budget.definition.currency, state: state, today: nil,
            days: [], limit: nil, spent: nil, remaining: nil, overBy: nil, overRuns: [],
            yDomain: 0...1, even: nil)
    }

    /// The even pace from the planned payments of the period that the budget selects. A planned payment without a
    /// rate leaves the pace unknown, so no line, tick or status shows.
    private static func evenPace(
        plan: BudgetPlan, period: BudgetPeriod,
        at source: (read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis]),
        figures: (capacity: ExactQuantity, spending: ExactQuantity)
    ) throws -> NativeBudgetEvenPace? {
        let (read, today, rates) = source
        let (capacity, spending) = figures
        let dates = period.definition.dates
        let book = read.ledger
        let accounts = Dictionary(uniqueKeysWithValues: book.units.map { ($0.id, $0.account) })
        let payments = try NativeOccurrenceAgenda.occurrences(in: book, window: dates, asOf: today)
            .filter { $0.status != .skipped }
            .compactMap { occurrence -> BudgetPlannedPayment? in
                guard
                    let terms = book.planning.repeatingPayments.first(where: { $0.payment.id == occurrence.plan })?
                        .currentTerms
                else { return nil }
                return .init(
                    day: occurrence.dueDate, amount: occurrence.amount, category: terms.category,
                    account: accounts[terms.account.id])
            }
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: today, reportingCurrency: plan.budget.definition.currency, rates: rates)
        let selected = try BudgetEvenPace.charges(
            payments, plan: plan, period: dates, ledger: book, context: context)
        guard selected.gaps.isEmpty else { return nil }
        let pace = try BudgetEvenPace(capacity: capacity, period: dates, planned: selected.charges)
        var line: [Vertex] = []
        var day = dates.start
        for value in try pace.line() {
            guard let figure = NativeBudgetFigure(value) else { return nil }
            line.append(.init(day: day, value: figure.plotted))
            day = try day.adding(days: 1)
        }
        let inside = dates.contains(today)
        let amount = try inside ? NativeBudgetFigure(pace.amount(on: today)) : nil
        let share: Double? =
            if let amount, let limit = NativeBudgetFigure(capacity), limit.plotted > 0 {
                min(max(amount.plotted / limit.plotted, 0), 1)
            } else { nil }
        let status: NativeBudgetEvenPace.Status =
            switch try pace.status(spent: spending, on: today) {
            case .onPace: .onPace
            case .over: .over
            case .ahead(let amount): NativeBudgetFigure(amount).map { .ahead($0) } ?? .onPace
            }
        return .init(line: line, amount: amount, share: share, status: status)
    }

    /// The baseline, the limit, and the series, with a tenth of headroom above the top.
    private static func domain(plotted: [Double], limit: Double) -> ClosedRange<Double> {
        let low = min(0, limit, plotted.min() ?? 0)
        let high = max(limit, plotted.max() ?? 0, low + 1)
        return low...(high + (high - low) / 10)
    }
}

private extension ExactQuantity {
    func negated() throws -> ExactQuantity { ExactQuantity(value: try value.negated(), unit: unit) }
}

/// Builds the staircase parts above the limit. The step line holds a day's value from the start of that day, so
/// a rise is a vertical segment on the day of the change: it starts at the limit when the line crosses it, and a
/// drop back under the limit ends at the limit.
private struct OverRuns {
    let limit: Double
    private(set) var runs: [[NativeBudgetPace.Vertex]] = []
    private var current: [NativeBudgetPace.Vertex] = []

    init(limit: Double) { self.limit = limit }

    mutating func add(_ day: NativeBudgetPace.Day, previous: NativeBudgetPace.Day?, isLast: Bool) {
        if day.isOver {
            if current.isEmpty {
                enter(day, previous: previous)
            } else {
                extend(day, previous: previous, isLast: isLast)
            }
        } else if let previous, !current.isEmpty {
            current.append(.init(day: day.day, value: previous.plotted))
            current.append(.init(day: day.day, value: limit))
            close()
        }
        if isLast { close() }
    }

    private mutating func enter(_ day: NativeBudgetPace.Day, previous: NativeBudgetPace.Day?) {
        if previous != nil { current.append(.init(day: day.day, value: limit)) }
        current.append(.init(day: day.day, value: day.plotted))
    }

    /// A level that holds adds no corner, except that the open run always ends on the last day.
    private mutating func extend(_ day: NativeBudgetPace.Day, previous: NativeBudgetPace.Day?, isLast: Bool) {
        guard let previous else { return }
        let changed = previous.cumulative != day.cumulative
        if changed || isLast { current.append(.init(day: day.day, value: previous.plotted)) }
        if changed { current.append(.init(day: day.day, value: day.plotted)) }
    }

    private mutating func close() {
        guard !current.isEmpty else { return }
        runs.append(current)
        current = []
    }
}

/// The projection of a budget bar (DESIGN.md section 5, envelope and budget bars): the share of the limit that is
/// spent, the overflow above it, and the amounts for the status line. The bar is decorative; the row text carries
/// the amounts.
public struct NativeBudgetBarShares: Hashable, Sendable {
    public enum Status: Hashable, Sendable {
        case within
        case over
        /// A missing limit or rate: the bar is a dashed empty track and the row says the inputs are incomplete.
        case incomplete
        /// No calculation for the period.
        case unavailable
    }

    public let status: Status
    /// The spent share of the limit, from 0 to 1. An over budget fills to the limit.
    public let fill: Double
    /// The spending above the limit as a share of the limit. It is `.infinity` when the limit is zero or below and
    /// the budget is over, because no part of the track is within the limit then.
    public let overflow: Double
    public let spent: NativeBudgetFigure?
    /// The amount left, for a budget that is not over.
    public let remaining: NativeBudgetFigure?
    /// The amount above the limit, for an over budget.
    public let overBy: NativeBudgetFigure?
    /// The category of the budget when its rules select exactly one, for the identity color of the fill.
    public let category: ScopedReference<VeyrandiCore.Category>?
    /// The stored color of that category.
    public let color: CategoryColor?

    /// The share of the track that the part up to the limit takes when the bar draws the overflow after it: the
    /// whole track represents the spending, so the limit takes its share of it.
    public var limitShare: Double { status == .over ? 1 / (1 + overflow) : 1 }

    /// The bar of one period of `plan`; `nil` means that the period has no calculation.
    public static func make(
        plan: BudgetPlan, calculation: BudgetPeriodCalculation?, catalog: LedgerCatalog
    ) -> NativeBudgetBarShares {
        let category = singleCategory(of: plan.rules)
        let color = category.flatMap { reference in catalog.categories.first { $0.id == reference.id }?.color }
        guard let calculation else { return .state(.unavailable, category: category, color: color) }
        guard calculation.isComplete, let capacity = calculation.capacity, let remaining = calculation.remaining else {
            return .state(.incomplete, category: category, color: color)
        }
        do {
            let positive = capacity.value.isPositive
            let over = remaining.value.isNegative
            let ratio = positive ? calculation.ratio : nil
            let overBy = try over ? NativeBudgetFigure(remaining.negated()) : nil
            return NativeBudgetBarShares(
                status: over ? .over : .within, fill: try fillShare(ratio, over: over, positive: positive),
                overflow: try overflowShare(ratio, over: over, positive: positive),
                spent: NativeBudgetFigure(calculation.spending), remaining: over ? nil : NativeBudgetFigure(remaining),
                overBy: overBy, category: category, color: color)
        } catch {
            return .state(.unavailable, category: category, color: color)
        }
    }

    /// The current period of every expense-limit budget of the read. Evaluate off the main actor and once for
    /// each read basis. An archived or removed budget has no entry.
    public static func rows(
        read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis] = []
    ) -> [EntityID<Budget>: NativeBudgetBarShares] {
        var result: [EntityID<Budget>: NativeBudgetBarShares] = [:]
        for plan in read.ledger.planning.budgets
        where plan.budget.definition.mode == .expenseLimit && plan.budget.metadata.state.isActive {
            let calculations = (try? NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: today, rates: rates))?
                .calculation.value
            let period = NativeBudgetPace.currentPeriod(in: plan, today: today)
            result[plan.budget.id] = make(
                plan: plan, calculation: calculations?.first { $0.period == period?.id }, catalog: read.ledger.catalog)
        }
        return result
    }

    private static func state(
        _ status: Status, category: ScopedReference<VeyrandiCore.Category>?, color: CategoryColor?
    ) -> Self {
        NativeBudgetBarShares(
            status: status, fill: 0, overflow: 0, spent: nil, remaining: nil, overBy: nil, category: category,
            color: color)
    }

    private static func fillShare(_ ratio: ExactRational?, over: Bool, positive: Bool) throws -> Double {
        guard positive, let ratio, !over, !ratio.isNegative else { return positive && over ? 1 : 0 }
        return try geometry(ratio)
    }

    private static func overflowShare(_ ratio: ExactRational?, over: Bool, positive: Bool) throws -> Double {
        guard over else { return 0 }
        guard positive, let ratio else { return .infinity }
        return try geometry(ratio.subtracting(.one))
    }

    /// A share as a plot number, to six decimals. It is geometry only.
    private static func geometry(_ share: ExactRational) throws -> Double {
        let shown = try share.quantized(using: DecimalQuantization(scale: 6))
        return NSDecimalNumber(decimal: shown.value.decimalValue).doubleValue
    }

    /// The one category that every inclusion rule selects, or `nil` when the rules select none, several, or let a
    /// rule include records without a category.
    private static func singleCategory(of rules: [BudgetRule]) -> ScopedReference<VeyrandiCore.Category>? {
        let inclusions = rules.filter { $0.metadata.state.hasFinancialEffect && !$0.selection.excluded }
        guard !inclusions.isEmpty, inclusions.allSatisfy({ !$0.selection.categories.isEmpty }) else { return nil }
        let categories = inclusions.reduce(into: Set<ScopedReference<VeyrandiCore.Category>>()) {
            $0.formUnion($1.selection.categories)
        }
        return categories.count == 1 ? categories.first : nil
    }
}
