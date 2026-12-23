public import Foundation
public import VeyrandiCore

public struct NativeEntryBudgetOutcome: Hashable, Sendable {
    public let end: FinancialDate
    public let remaining: NativeBudgetFigure
    public let over: NativeBudgetFigure?
}

public struct NativeEntryBudgetProjection: Sendable {
    let read: FinancialEngineRead
    let today: FinancialDate
    let rates: [ExchangeRateBasis]
    let deviceID: UUID
    let instant: Date

    public init(
        read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis], deviceID: UUID, instant: Date
    ) {
        self.read = read
        self.today = today
        self.rates = rates
        self.deviceID = deviceID
        self.instant = instant
    }

    public func evaluate(_ draft: NativeEntryDraft, amounts: NativeEntryAmounts) throws -> NativeEntryBudgetOutcome? {
        guard draft.kind == .expense, draft.prepared == nil else { return nil }
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: amounts, read: read, deviceID: deviceID, instant: instant)
        let book = try read.ledger.applying(prepared.command, at: instant).book
        guard let event = book.events.first(where: { $0.id == draft.eventID }) else { return nil }
        let projected = try read.projecting(book)
        let components = Set(event.components.map(\.id))
        let cutoff = max(today, draft.date)
        for plan in book.planning.budgets
        where plan.budget.metadata.state.isActive && plan.budget.definition.mode == .expenseLimit {
            guard let period = NativeBudgetPace.currentPeriod(in: plan, today: draft.date),
                period.definition.dates.contains(draft.date), period.definition.dates.end >= today,
                try !components.isDisjoint(
                    with: NativeBudgetPace.countedComponents(
                        plan: plan, period: period, read: projected, today: cutoff, rates: rates))
            else { continue }
            guard let calculation = try calculation(of: period, in: plan, read: projected, cutoff: cutoff),
                try period.definition.dates.start <= today
                    || self.calculation(of: period, in: plan, read: projected, cutoff: today) != nil,
                let remaining = calculation.remainingFigure
            else { return nil }
            let over =
                remaining.exact.value.isNegative
                ? NativeBudgetFigure(try remaining.exact.negated(), converted: remaining.isEstimated) : nil
            return .init(end: period.definition.dates.end, remaining: remaining, over: over)
        }
        return nil
    }

    private func calculation(
        of period: BudgetPeriod, in plan: BudgetPlan, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> BudgetPeriodCalculation? {
        try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: cutoff, rates: rates)
            .calculation.value?.first { $0.period == period.id && $0.isComplete }
    }
}
