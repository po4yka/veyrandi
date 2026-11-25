public import VeyrandiCore

public struct NativeSubscriptionPriceStep: Hashable, Sendable, Identifiable {
    public let start: FinancialDate
    public let end: FinancialDate
    public let amount: Money
    public let isPlanned: Bool

    public var id: FinancialDate { start }
}

public struct NativeSubscriptionPricePoint: Hashable, Sendable {
    public let day: FinancialDate
    public let amount: Money
}

public struct NativeSubscriptionPriceSteps: Hashable, Sendable {
    public let currency: Currency
    public let steps: [NativeSubscriptionPriceStep]
    public let today: FinancialDate
    public let end: FinancialDate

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

    public var recorded: [[NativeSubscriptionPricePoint]] {
        runs.compactMap { run in
            guard let last = run.last, let held = run.last(where: { $0.day <= today }) else { return nil }
            let past = run.filter { $0.day <= today }
            let until = min(last.day, today)
            return held.day == until ? past : past + [.init(day: until, amount: held.amount)]
        }
    }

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

    public func step(onOrBefore day: FinancialDate) -> NativeSubscriptionPriceStep? {
        steps.last { $0.start <= day }.flatMap { day <= $0.end ? $0 : nil }
    }
}
