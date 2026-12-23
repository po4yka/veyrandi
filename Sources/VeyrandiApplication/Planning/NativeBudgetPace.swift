import Foundation
public import VeyrandiCore

public struct NativeBudgetFigure: Hashable, Sendable {
    public let money: Money
    public let isEstimated: Bool
    public let exact: ExactQuantity

    public init?(_ quantity: ExactQuantity?, converted: Bool = false) {
        guard let quantity else { return nil }
        let shown: QuantizedMoney
        do {
            shown = try NativeMoneyDisplay.displayAmount(quantity)
        } catch {
            NativeFailureLog.record("budget figure display", error)
            return nil
        }
        money = shown.money
        isEstimated = converted || shown.quantization.wasRounded
        exact = quantity
    }

    public var plotted: Double { money.amount.doubleApproximation }
}

extension BudgetPeriodCalculation {
    public var spentFigure: NativeBudgetFigure? {
        NativeBudgetFigure(spending, converted: !convertedSpendingDays.isEmpty)
    }
    public var remainingFigure: NativeBudgetFigure? {
        NativeBudgetFigure(remaining, converted: balanceUsesConversion)
    }
    public var carryFigure: NativeBudgetFigure? {
        NativeBudgetFigure(carry, converted: carryUsesConversion)
    }
}

public struct NativeBudgetEvenPace: Hashable, Sendable {
    public enum Status: Hashable, Sendable {
        case onPace
        case ahead(NativeBudgetFigure)
        case over
    }
    public let line: [NativeBudgetPace.Vertex]
    public let amount: NativeBudgetFigure?
    public let share: Double?
    public let status: Status
}

public struct NativeBudgetPace: Hashable, Sendable {
    public enum State: Hashable, Sendable {
        case ready
        case incomplete
        case unavailable
    }

    public struct Day: Hashable, Sendable, Identifiable {
        public let day: FinancialDate
        public let spending: ExactQuantity
        let spendingUsesConversion: Bool
        public var spendingFigure: NativeBudgetFigure? {
            NativeBudgetFigure(spending, converted: spendingUsesConversion)
        }
        public let cumulative: ExactQuantity
        public let cumulativeFigure: NativeBudgetFigure
        public let isOver: Bool
        public var plotted: Double { cumulativeFigure.plotted }
        public var id: FinancialDate { day }
    }

    public struct Vertex: Hashable, Sendable {
        public let day: FinancialDate
        public let value: Double
    }

    public let period: FinancialDateRange
    public let currency: Currency
    public let state: State
    public let today: FinancialDate?
    public let days: [Day]
    public let limit: NativeBudgetFigure?
    public let spent: NativeBudgetFigure?
    public let remaining: NativeBudgetFigure?
    public let overBy: NativeBudgetFigure?
    public let overRuns: [[Vertex]]
    public let yDomain: ClosedRange<Double>
    public let even: NativeBudgetEvenPace?
    let lifeParts: [NativeLifeTimePart]?

    public var isOver: Bool { overBy != nil }

    public func margin(after day: Day) -> NativeBudgetFigure? {
        guard let limit else { return nil }
        do {
            return NativeBudgetFigure(
                try day.isOver ? day.cumulative.subtracting(limit.exact) : limit.exact.subtracting(day.cumulative),
                converted: day.cumulativeFigure.isEstimated || limit.isEstimated)
        } catch {
            NativeFailureLog.record("budget day margin", error)
            return nil
        }
    }

    public static func currentPeriod(in plan: BudgetPlan, today: FinancialDate) -> BudgetPeriod? {
        let periods = plan.periods.filter { $0.metadata.state.hasFinancialEffect }
            .sorted { $0.definition.dates.start < $1.definition.dates.start }
        if let current = periods.first(where: { $0.definition.dates.contains(today) }) { return current }
        guard let first = periods.first else { return nil }
        return today < first.definition.dates.start ? first : periods.last
    }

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
        guard calculation.isComplete, let capacity = calculation.capacity, calculation.remaining != nil else {
            return .withoutChart(period, plan: plan, state: .incomplete)
        }
        let daily = try dailySpending(plan: plan, period: period, read: read, today: today, rates: rates)
        guard daily.gaps.isEmpty, let spending = daily.value else {
            return .withoutChart(period, plan: plan, state: .incomplete)
        }
        let days = try rows(
            of: period, spending: spending, capacity: capacity, today: today,
            convertedDays: calculation.convertedSpendingDays)
        let total = days.last?.cumulative ?? ExactQuantity(value: .zero, unit: calculation.spending.unit)
        guard try total.value.compared(to: calculation.spending.value) == .orderedSame else {
            throw DomainValidationError.invalidValue("budget daily spending total")
        }
        let even = try evenPace(
            plan: plan, period: period, at: (read, today, rates), calculation: calculation)
        return try ready(
            period: period, plan: plan, days: days, today: today, calculation: calculation
        ).with(even: even, parts: lifeParts(plan: plan, period: period, at: (read, today, rates)))
    }
}

private extension NativeBudgetPace {
    static func rows(
        of period: BudgetPeriod, spending: [FinancialDate: ExactQuantity], capacity: ExactQuantity,
        today: FinancialDate, convertedDays: Set<FinancialDate>
    ) throws -> [Day] {
        let dates = period.definition.dates
        var total = ExactQuantity(value: .zero, unit: capacity.unit)
        var days: [Day] = []
        var converted = false
        var day = dates.start
        let through = min(dates.end, today)
        while day <= through {
            let spent = spending[day] ?? ExactQuantity(value: .zero, unit: capacity.unit)
            total = try total.adding(spent)
            let usesConversion = convertedDays.contains(day)
            converted = converted || usesConversion
            guard let figure = NativeBudgetFigure(total, converted: converted) else {
                throw DomainValidationError.invalidValue("budget cumulative spending")
            }
            let isOver = try total.value.compared(to: capacity.value) == .orderedDescending
            days.append(
                Day(
                    day: day, spending: spent, spendingUsesConversion: usesConversion,
                    cumulative: total, cumulativeFigure: figure, isOver: isOver))
            if day == through { break }
            day = try day.adding(days: 1)
        }
        return days
    }

    static func ready(
        period: BudgetPeriod, plan: BudgetPlan, days: [Day], today: FinancialDate,
        calculation: BudgetPeriodCalculation
    ) throws -> NativeBudgetPace {
        let converted = calculation.balanceUsesConversion
        guard let limit = NativeBudgetFigure(calculation.capacity, converted: calculation.capacityUsesConversion),
            let spent = calculation.spentFigure, let remaining = calculation.remainingFigure
        else { return .withoutChart(period, plan: plan, state: .unavailable) }
        let over = remaining.exact.value.isNegative
        let overBy = try over ? NativeBudgetFigure(remaining.exact.negated(), converted: converted) : nil
        var runs = OverRuns(limit: limit.plotted)
        for (index, day) in days.enumerated() {
            runs.add(day, previous: index > 0 ? days[index - 1] : nil, isLast: index == days.count - 1)
        }
        let dates = period.definition.dates
        return NativeBudgetPace(
            period: dates, currency: plan.budget.definition.currency, state: .ready,
            today: dates.contains(today) ? today : nil, days: days, limit: limit, spent: spent,
            remaining: remaining, overBy: overBy, overRuns: runs.runs,
            yDomain: domain(plotted: days.map(\.plotted), limit: limit.plotted), even: nil, lifeParts: nil)
    }

    func with(even: NativeBudgetEvenPace?, parts: [NativeLifeTimePart]?) -> NativeBudgetPace {
        NativeBudgetPace(
            period: period, currency: currency, state: state, today: today, days: days, limit: limit, spent: spent,
            remaining: remaining, overBy: overBy, overRuns: overRuns,
            yDomain: Self.domain(
                plotted: days.map(\.plotted) + (even?.line.map(\.value) ?? []), limit: limit?.plotted ?? 0),
            even: even, lifeParts: parts)
    }

    static func withoutChart(_ period: BudgetPeriod, plan: BudgetPlan, state: State) -> NativeBudgetPace {
        NativeBudgetPace(
            period: period.definition.dates, currency: plan.budget.definition.currency, state: state, today: nil,
            days: [], limit: nil, spent: nil, remaining: nil, overBy: nil, overRuns: [],
            yDomain: 0...1, even: nil, lifeParts: nil)
    }

    static func evenPace(
        plan: BudgetPlan, period: BudgetPeriod,
        at source: (read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis]),
        calculation: BudgetPeriodCalculation
    ) throws -> NativeBudgetEvenPace? {
        let (read, today, rates) = source
        guard let capacity = calculation.capacity else { return nil }
        let dates = period.definition.dates
        let book = read.ledger
        let accounts = Dictionary(uniqueKeysWithValues: book.units.map { ($0.id, $0.account) })
        let payments = try NativeOccurrenceAgenda.occurrences(in: book, window: dates, asOf: today)
            .filter { $0.status != .skipped && !$0.isIncome }
            .map { occurrence in
                BudgetPlannedPayment(
                    day: occurrence.dueDate, amount: occurrence.amount, category: occurrence.category,
                    account: accounts[occurrence.account.id])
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
            if day == dates.end { break }
            day = try day.adding(days: 1)
        }
        let inside = dates.contains(today)
        let converted = calculation.capacityUsesConversion || selected.usesConversion
        let amount = try inside ? NativeBudgetFigure(pace.amount(on: today), converted: converted) : nil
        let share: Double? =
            if let amount, let limit = NativeBudgetFigure(capacity), limit.plotted > 0 {
                min(max(amount.plotted / limit.plotted, 0), 1)
            } else { nil }
        let status: NativeBudgetEvenPace.Status =
            switch try pace.status(spent: calculation.spending, on: today) {
            case .onPace: .onPace
            case .over: .over
            case .ahead(let amount):
                NativeBudgetFigure(amount, converted: calculation.balanceUsesConversion || selected.usesConversion)
                    .map { .ahead($0) } ?? .onPace
            }
        return .init(line: line, amount: amount, share: share, status: status)
    }

    static func domain(plotted: [Double], limit: Double) -> ClosedRange<Double> {
        let low = min(0, limit, plotted.min() ?? 0)
        let high = max(limit, plotted.max() ?? 0, low + 1)
        return low...(high + (high - low) / 10)
    }
}

extension NativeBudgetPace {
    static func dailySpending(
        plan: BudgetPlan, period: BudgetPeriod, read: FinancialEngineRead, today: FinancialDate,
        rates: [ExchangeRateBasis]
    ) throws -> FinancialCalculationResult<[FinancialDate: ExactQuantity]> {
        let (input, context) = try engine(plan: plan, read: read, today: today, rates: rates)
        return try BudgetEngine.dailySpending(input, period: period, context: context, current: read.basis)
    }

    static func countedComponents(
        plan: BudgetPlan, period: BudgetPeriod, read: FinancialEngineRead, today: FinancialDate,
        rates: [ExchangeRateBasis]
    ) throws -> Set<EntityID<EventComponent>> {
        let (input, context) = try engine(plan: plan, read: read, today: today, rates: rates)
        let slices = try BudgetEngine.dailySlices(input, period: period, context: context, current: read.basis)
        return Set((slices.value ?? []).map(\.component.id))
    }

    static func lifeParts(
        plan: BudgetPlan, period: BudgetPeriod,
        at source: (read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis]),
        rules: [BudgetRule]? = nil
    ) -> [NativeLifeTimePart]? {
        let (read, today, rates) = source
        do {
            let (input, context) = try engine(plan: plan, read: read, today: today, rates: rates, rules: rules)
            let slices = try BudgetEngine.dailySlices(input, period: period, context: context, current: read.basis)
            guard slices.gaps.isEmpty, let value = slices.value else { return nil }
            let refunds = NativeLifeTimeRefunds(ledger: read.ledger)
            return try value.flatMap { slice -> [NativeLifeTimePart] in
                if let split = slice.split, slice.refund { return try refunds.parts(split: split, date: slice.day) }
                if slice.refund {
                    return try refunds.parts(component: slice.component.id, original: slice.money, date: slice.day)
                }
                return [
                    .init(
                        kind: .expense, amount: ExactRational(slice.money.amount), currency: slice.money.currency,
                        date: slice.day)
                ]
            }
        } catch {
            NativeFailureLog.record("budget life parts", error)
            return nil
        }
    }

    private static func engine(
        plan: BudgetPlan, read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis],
        rules: [BudgetRule]? = nil
    ) throws -> (BudgetCalculationInput, FinancialCalculationContext) {
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: today, reportingCurrency: plan.budget.definition.currency, rates: rates)
        var selection = BudgetCalculationSelection()
        selection.rules = rules ?? plan.rules
        return (.init(budget: plan.budget, periods: plan.periods, ledger: read.ledger, selection: selection), context)
    }
}

extension ExactQuantity {
    func negated() throws -> ExactQuantity { ExactQuantity(value: try value.negated(), unit: unit) }
}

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
