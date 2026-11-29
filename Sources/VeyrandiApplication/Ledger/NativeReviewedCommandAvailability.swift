public import VeyrandiCore

extension NativeInvestmentRetainedPreparation {
    public static func openingIfAvailable(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeInvestmentOpeningPrepared? {
        do { return try opening(retained, read: read) } catch { return nil }
    }

    public static func tradeIfAvailable(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeInvestmentTradePrepared? {
        do { return try trade(retained, read: read) } catch { return nil }
    }
}

extension NativeInvestmentReversalPreparation {
    public static func retainedIfAvailable(
        _ command: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeInvestmentReversalPrepared? {
        do { return try retained(command, read: read) } catch { return nil }
    }
}

extension NativeInvestmentActionPreparation {
    public static func retainedIfAvailable(
        _ command: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeInvestmentActionPrepared? {
        do { return try retained(command, read: read) } catch { return nil }
    }
}

extension NativeActionReversalPreparation {
    public static func retainedIfAvailable(
        _ command: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeActionReversalPrepared? {
        do { return try retained(command, read: read) } catch { return nil }
    }
}

extension NativeSubscriptionPreparation {
    public static func calculationIfAvailable(
        _ plan: SubscriptionPlan, read: FinancialEngineRead, cutoff: FinancialDate
    ) -> FinancialCalculationResult<SubscriptionCostCalculation>? {
        do { return try evaluate(plan, read: read, cutoff: cutoff) } catch { return nil }
    }
}

extension NativeOccurrenceCommands {
    public static func undoApprovalCommandIfAvailable(
        _ approval: NativeOccurrenceApproval, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) -> LedgerCommand? {
        do { return try undoApproval(approval, read: read, stamp: stamp).command } catch { return nil }
    }
}
