public import VeyrandiCore

/// One step of the price line: the terms start on `start` and charge `amount` through `end`.
public struct NativeSubscriptionPriceStep: Hashable, Sendable, Identifiable {
    public let start: FinancialDate
    /// The last day of the term. A day after it that the next term does not cover has no price.
    public let end: FinancialDate
    public let amount: Money
    /// The step starts after today, so its price is planned and the line is dashed from there.
    public let isPlanned: Bool

    public var id: FinancialDate { start }
}

/// A vertex of a price run: the price holds from `day` until the next vertex.
public struct NativeSubscriptionPricePoint: Hashable, Sendable {
    public let day: FinancialDate
    public let amount: Money
}

/// The price of one subscription over time as steps in one currency (DESIGN.md section 5, owner decision of
/// 2026-10-11, price history). It is absent with fewer than two priced terms or with mixed currencies.
public struct NativeSubscriptionPriceSteps: Hashable, Sendable {
    public let currency: Currency
    public let steps: [NativeSubscriptionPriceStep]
    public let today: FinancialDate
    /// The last day on which the final price applies: the end of the last priced term.
    public let end: FinancialDate

    /// The steps of the priced terms by start day, or `nil` when fewer than two terms have a price in one
    /// currency. An unknown price is never drawn as a value, so one unknown price removes the chart.
    public static func make(plan: SubscriptionPlan, today: FinancialDate) -> NativeSubscriptionPriceSteps? {
        let terms = plan.terms.filter { $0.metadata.state.hasFinancialEffect }
            .sorted { $0.effective.start < $1.effective.start }
        guard terms.count >= 2, let currency = terms.first?.currency, let last = terms.last,
            terms.allSatisfy({ $0.currency == currency })
        else { return nil }
        var steps: [NativeSubscriptionPriceStep] = []
        for term in terms {
            guard let amount = term.charge.target else { return nil }
            steps.append(
                .init(
                    start: term.effective.start, end: term.effective.end, amount: amount,
                    isPlanned: term.effective.start > today))
        }
        return .init(currency: currency, steps: steps, today: today, end: last.effective.end)
    }

    /// The runs of the whole line. Terms that follow each other without an uncovered day share one run; a day
    /// that no term covers ends the run on the last day of its term and starts the next run on the next term's
    /// first day, so no price is drawn or held where none applies. Each run ends with a vertex on its last day.
    private var runs: [[NativeSubscriptionPricePoint]] {
        var runs: [[NativeSubscriptionPricePoint]] = []
        var current: [NativeSubscriptionPricePoint] = []
        for (index, step) in steps.enumerated() {
            current.append(.init(day: step.start, amount: step.amount))
            let next = steps.indices.contains(index + 1) ? steps[index + 1] : nil
            let covered = next.flatMap { next in (try? step.end.adding(days: 1)).map { $0 >= next.start } } ?? false
            if !covered {
                current.append(.init(day: step.end, amount: step.amount))
                runs.append(current)
                current = []
            }
        }
        return runs
    }

    /// The solid runs: the steps that started on or before today, each held until today or until its run ends,
    /// when that comes first. Empty when every step starts after today.
    public var recorded: [[NativeSubscriptionPricePoint]] {
        runs.compactMap { run in
            guard let last = run.last, let held = run.last(where: { $0.day <= today }) else { return nil }
            let past = run.filter { $0.day <= today }
            let until = min(last.day, today)
            return held.day == until ? past : past + [.init(day: until, amount: held.amount)]
        }
    }

    /// The dashed runs: the price held from today, then the steps after today, each run held until it ends. A run
    /// that ends today or before has no planned part, because a price that no longer applies is not planned.
    public var planned: [[NativeSubscriptionPricePoint]] {
        runs.compactMap { run in
            guard let last = run.last, last.day > today else { return nil }
            let later = run.filter { $0.day > today }
            let join = run.last(where: { $0.day <= today }).map {
                [NativeSubscriptionPricePoint(day: today, amount: $0.amount)]
            }
            return (join ?? []) + later
        }
    }

    /// The step that applies on `day`: the last one that started on or before it, when its term still covers the
    /// day. A day that no term covers has no step.
    public func step(onOrBefore day: FinancialDate) -> NativeSubscriptionPriceStep? {
        steps.last { $0.start <= day }.flatMap { day <= $0.end ? $0 : nil }
    }
}
