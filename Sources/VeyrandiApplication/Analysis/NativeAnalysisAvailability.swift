public import VeyrandiCore

extension NativeSpendingRequest {
    public static func earliestStartIfAvailable(cutoff: FinancialDate) -> FinancialDate? {
        do { return try earliestStart(cutoff: cutoff) } catch { return nil }
    }
}

extension NativeConversationApply {
    public static func balanceEffectsIfAvailable(
        of change: NativeConversationChange, record: NativeAnalysisRecord, book: LedgerBook
    ) -> [NativeBalanceEffect]? {
        do { return try balanceEffects(of: change, record: record, book: book) } catch { return nil }
    }
}
