public import VeyrandiCore

public struct NativeGoalRowFigure: Hashable, Sendable {
    public let saved: Money?
    public let target: Money
    public let percent: ExactDecimal?
    public let isEstimated: Bool

    public init(saved: Money?, target: Money, percent: ExactDecimal?, isEstimated: Bool) {
        self.saved = saved; self.target = target; self.percent = percent; self.isEstimated = isEstimated
    }
}

extension NativeGoalAnalysis {
    public static func rowFigures(
        read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis]
    ) -> [EntityID<SavingsGoal>: NativeGoalRowFigure] {
        var figures: [EntityID<SavingsGoal>: NativeGoalRowFigure] = [:]
        for goal in read.ledger.planning.goals where goal.metadata.state.isActive {
            if let figure = rowFigure(goalID: goal.id, read: read, cutoff: cutoff, rates: rates) {
                figures[goal.id] = figure
            }
        }
        return figures
    }

    static func rowFigure(
        goalID: EntityID<SavingsGoal>, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis]
    ) -> NativeGoalRowFigure? {
        guard let goal = read.ledger.planning.goals.first(where: { $0.id == goalID }),
            let target = read.ledger.planning.targets.first(where: { $0.id == goal.target.id })?.definition.target
        else { return nil }
        guard let evaluation = evaluateIfAvailable(goalID: goalID, read: read, cutoff: cutoff, rates: rates),
            evaluation.progress.coverage == .complete,
            let funded = evaluation.progress.value?.funded,
            let saved = NativeMoneyDisplay.displayAmountIfAvailable(funded),
            let percent = evaluation.compactPercentIfAvailable()
        else { return .init(saved: nil, target: target, percent: nil, isEstimated: false) }
        return .init(
            saved: saved.money, target: target, percent: percent,
            isEstimated: evaluation.isEstimated || saved.quantization.wasRounded)
    }
}
