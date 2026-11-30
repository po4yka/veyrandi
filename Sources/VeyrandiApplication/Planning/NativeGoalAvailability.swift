public import VeyrandiCore

extension NativeGoalAnalysis {
    public static func evaluateIfAvailable(
        goalID: EntityID<SavingsGoal>, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis]
    ) -> NativeGoalEvaluation? {
        do { return try evaluate(goalID: goalID, read: read, cutoff: cutoff, rates: rates) } catch { return nil }
    }
}

extension NativeGoalEvaluation {
    public func compactPercentIfAvailable() -> ExactDecimal? {
        do { return try compactPercent() } catch { return nil }
    }
}

extension NativeGoalInput {
    public static func editingIfAvailable(_ source: NativeGoalSource) -> NativeGoalInput? {
        do { return try NativeGoalInput(editing: source) } catch { return nil }
    }

    public func startingFreshReviewIfAvailable() -> NativeGoalInput? {
        do { return try startingFreshReview() } catch { return nil }
    }
}
