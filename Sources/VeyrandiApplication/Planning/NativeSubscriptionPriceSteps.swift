public import VeyrandiCore

/// One step of the price line: the terms start on `start` and charge `amount` until the next step.
public struct NativeSubscriptionPriceStep: Hashable, Sendable, Identifiable {
    public let start: FinancialDate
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
            steps.append(.init(start: term.effective.start, amount: amount, isPlanned: term.effective.start > today))
        }
        return .init(currency: currency, steps: steps, today: today, end: last.effective.end)
    }

    /// The solid run: the steps that started on or before today, held until today or until the price ends, when
    /// that comes first. It is empty when every step starts after today.
    public var recorded: [NativeSubscriptionPricePoint] {
        guard let current = steps.last(where: { !$0.isPlanned }) else { return [] }
        let held = min(end, today)
        let past = steps.filter { !$0.isPlanned }.map { NativeSubscriptionPricePoint(day: $0.start, amount: $0.amount) }
        return current.start == held ? past : past + [.init(day: held, amount: current.amount)]
    }

    /// The dashed run: the price held from today, then the steps after today, held until the price ends. It is
    /// empty when the price ends today or before, because a price that no longer applies is not planned.
    public var planned: [NativeSubscriptionPricePoint] {
        guard end > today, let last = steps.last else { return [] }
        let later = steps.filter(\.isPlanned).map { NativeSubscriptionPricePoint(day: $0.start, amount: $0.amount) }
        let join = steps.last(where: { !$0.isPlanned }).map {
            [NativeSubscriptionPricePoint(day: today, amount: $0.amount)]
        }
        return (join ?? []) + later + [.init(day: end, amount: last.amount)]
    }

    /// The step that applies on `day`: the last one that started on or before it.
    public func step(onOrBefore day: FinancialDate) -> NativeSubscriptionPriceStep? {
        steps.last { $0.start <= day }
    }
}
