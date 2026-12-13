public import Foundation
public import VeyrandiCore

public enum NativeDraftProjection: Hashable, Sendable {
    case budget(NativeBudgetInput, NativeBudgetAmounts)
    case goal(NativeGoalInput, Money)
    case assignment(NativeGoalAssignmentInput, Money)

    public enum Result: Sendable {
        case reserve(NativeBudgetPace)
        case progress(percent: ExactDecimal, estimated: Bool)
    }

    public func evaluate(
        read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis], deviceID: UUID, at instant: Date
    ) throws -> Result? {
        switch self {
        case .budget(let input, let amounts):
            let trial = try NativeBudgetPreparation.trial(
                input, amounts: amounts, read: read, deviceID: deviceID, at: instant)
            let plan = trial.prepared.plan
            guard let period = NativeBudgetPace.currentPeriod(in: plan, today: today),
                period.definition.dates.contains(today)
            else { return nil }
            let pace = try NativeBudgetPace.make(
                plan: plan, period: period, read: projected(trial.book, from: read.basis), today: today, rates: rates)
            return pace.state == .ready ? .reserve(pace) : nil
        case .goal(let input, let amount):
            let trial = try NativeGoalPreparation.trial(
                input, amount: amount, read: read, deviceID: deviceID, at: instant)
            return try progress(
                input.goalID, read: projected(trial.book, from: read.basis), cutoff: today, rates: rates)
        case .assignment(let input, let amount):
            let trial = try NativeGoalAssignmentPreparation.trial(
                input, amount: amount, read: read, deviceID: deviceID, at: instant)
            return try progress(
                input.goal.goal.id, read: projected(trial.book, from: read.basis), cutoff: input.cutoff, rates: rates)
        }
    }

    private func projected(_ book: LedgerBook, from basis: CalculationReadBasis) throws -> FinancialEngineRead {
        try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
                storeGeneration: book.generation, accessRevision: basis.accessRevision))
    }

    private func progress(
        _ id: EntityID<SavingsGoal>, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis]
    ) throws -> Result? {
        let evaluation = try NativeGoalAnalysis.evaluate(goalID: id, read: read, cutoff: cutoff, rates: rates)
        guard let percent = try evaluation.compactPercent() else { return nil }
        return .progress(percent: percent, estimated: evaluation.isEstimated)
    }
}
