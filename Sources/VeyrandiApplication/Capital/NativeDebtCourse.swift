public import VeyrandiCore

public struct NativeDebtCourse: Hashable, Sendable {
    public struct Level: Hashable, Sendable {
        public let date: FinancialDate
        public let left: ExactQuantity
    }

    public let borrowed: ExactQuantity
    public let repaid: ExactQuantity
    public let opened: FinancialDate
    public let today: FinancialDate
    public let recorded: [Level]
    public let planned: [Level]

    public static func evaluate(
        _ source: DebtPlan, position: DebtPosition, timeline: NativeDebtPaymentTimeline?, cutoff: FinancialDate
    ) throws -> Self {
        let borrowed = quantity(source.debt.definition.principal)
        let none = ExactQuantity(value: .zero, unit: borrowed.unit)
        let effective = source.settlements.filter { $0.settlement.metadata.state.hasFinancialEffect }
        let settlements = effective.filter { $0.date <= cutoff }
        var left = borrowed
        var forgiven = none
        var recorded: [Level] = []
        for (date, dated) in Dictionary(grouping: settlements, by: \.date).sorted(by: { $0.key < $1.key }) {
            for value in dated {
                let amount = quantity(value.settlement.amounts.principal)
                left = try left.subtracting(amount)
                if case .payment = value.settlement.kind { continue }
                forgiven = try forgiven.adding(amount)
            }
            if left.value.isNegative { left = none }
            recorded.append(.init(date: date, left: left))
        }
        let planned = try forecast(
            from: position.principal, timeline: timeline, settlements: effective.filter { $0.date > cutoff })
        return .init(
            borrowed: borrowed, repaid: try borrowed.subtracting(position.principal).subtracting(forgiven),
            opened: source.opened, today: cutoff, recorded: recorded, planned: planned)
    }

    private static func forecast(
        from principal: ExactQuantity, timeline: NativeDebtPaymentTimeline?, settlements: [DatedDebtSettlement]
    ) throws -> [Level] {
        guard let timeline, timeline.clears else { return [] }
        var changes = timeline.steps.map { (date: $0.date, principal: $0.principal) }
        for dated in settlements {
            if case .payment = dated.settlement.kind { continue }
            changes.append((dated.date, quantity(dated.settlement.amounts.principal)))
        }
        var left = principal
        let levels = try changes.sorted { $0.date < $1.date }.map { change in
            left = try left.subtracting(change.principal)
            return Level(date: change.date, left: left)
        }
        return left.value.isZero ? levels : []
    }

    private static func quantity(_ money: Money) -> ExactQuantity {
        .init(value: ExactRational(money.amount), unit: .money(money.currency))
    }
}

public struct NativeDebtPaymentRun: Hashable, Sendable {
    public let first: FinancialDate
    public let last: FinancialDate
    public let count: Int
    public let amount: Money
}

extension NativeDebtPaymentTimeline {
    public var runs: [NativeDebtPaymentRun] {
        steps.reduce(into: []) { runs, step in
            if let run = runs.last, run.amount == step.amount, Self.month(step.date) == Self.month(run.last) + 1 {
                runs[runs.count - 1] = .init(
                    first: run.first, last: step.date, count: run.count + 1, amount: run.amount)
            } else {
                runs.append(.init(first: step.date, last: step.date, count: 1, amount: step.amount))
            }
        }
    }

    private static func month(_ date: FinancialDate) -> Int { date.year * 12 + date.month }
}
