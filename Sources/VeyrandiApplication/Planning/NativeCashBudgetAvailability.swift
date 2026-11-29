public import VeyrandiCore

extension NativeCashBudgetSource {
    public static func ifValid(
        plan: BudgetPlan, target: FundingTarget, category: VeyrandiCore.Category
    ) -> NativeCashBudgetSource? {
        do { return try NativeCashBudgetSource(plan: plan, target: target, category: category) } catch { return nil }
    }
}

extension NativeCashBudgetInput {
    public static func editingIfAvailable(_ source: NativeCashBudgetSource) -> NativeCashBudgetInput? {
        do { return try NativeCashBudgetInput(editing: source) } catch { return nil }
    }

    public func startingFreshReviewIfAvailable() -> NativeCashBudgetInput? {
        do { return try startingFreshReview() } catch { return nil }
    }
}

extension NativeCashBudgetMoveInput {
    public func startingFreshReviewIfAvailable(
        read: FinancialEngineRead, cutoff: FinancialDate, timeZoneIdentifier: String
    ) -> NativeCashBudgetMoveInput? {
        do {
            return try startingFreshReview(read: read, cutoff: cutoff, timeZoneIdentifier: timeZoneIdentifier)
        } catch { return nil }
    }
}

extension NativeCashBudgetMovePreparation {
    public static func previewIfAvailable(
        _ input: NativeCashBudgetMoveInput, amount: Money, read: FinancialEngineRead
    ) -> NativeCashBudgetMovePreview? {
        do { return try preview(input, amount: amount, read: read) } catch { return nil }
    }
}

extension NativeCashBudgetProposalInput {
    public static func ifAvailable(
        currency: Currency, read: FinancialEngineRead, cutoff: FinancialDate, timeZoneIdentifier: String
    ) -> NativeCashBudgetProposalInput? {
        do {
            return try NativeCashBudgetProposalInput(
                currency: currency, read: read, cutoff: cutoff, timeZoneIdentifier: timeZoneIdentifier)
        } catch { return nil }
    }
}

extension NativeCashBudgetProposalPreparation {
    public static func previewIfAvailable(
        _ input: NativeCashBudgetProposalInput, read: FinancialEngineRead
    ) -> [NativeCashBudgetProposalRow]? {
        do { return try preview(input, read: read) } catch { return nil }
    }
}

extension NativeCashBudgetFunding {
    public static func runIfAvailable(
        currency: Currency, read: FinancialEngineRead, cutoff: FinancialDate
    ) -> FundingRun? {
        do { return try run(currency: currency, read: read, cutoff: cutoff) } catch { return nil }
    }
}

extension NativeCashBudgetPool {
    public static func makeIfAvailable(run: FundingRun, book: LedgerBook) -> NativeCashBudgetPool? {
        do { return try make(run: run, book: book) } catch { return nil }
    }
}

extension FundingAllocation {
    public func remainingIfAvailable(after uses: [FundingUse]) -> Money? {
        do { return try remaining(after: uses) } catch { return nil }
    }
}
