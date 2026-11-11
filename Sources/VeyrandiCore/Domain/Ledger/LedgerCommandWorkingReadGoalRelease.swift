import Foundation

extension LedgerCommandWorkingRead {
    /// Accepts one released use of a goal assignment through the funding engine, so a protected or minimum-reserve
    /// release still needs its confirmation.
    mutating func acceptGoalRelease(_ review: ReviewedGoalRelease, at instant: Date) throws {
        try review.requireCurrentDay(at: instant)
        guard review.basis.storeGeneration == sourceBook.generation else { throw DomainValidationError.conflict }
        guard !uses.contains(where: { $0.id == review.use.id }) else {
            throw DomainValidationError.invalidState("funding use is immutable")
        }
        try sourceBook.requireGoalRelease(review)
        let value = review.use
        let use = try FundingUse(
            id: value.id, metadata: rebasedMetadata(value.metadata, previous: nil, at: instant),
            allocation: value.allocation, money: value.money, kind: value.kind, reason: value.reason)
        var records = FundingRecords()
        records.targets = sourceBook.planning.targets; records.allocations = sourceBook.planning.allocations
        records.uses = sourceBook.planning.uses; records.reassignments = sourceBook.planning.reassignments
        let captured = try FinancialEngineRead(ledger: sourceBook, basis: review.basis).fundingRead(
            cutoff: review.cutoff, reportingCurrency: review.currency, records: records)
        let run = try FundingEngine.evaluate(read: captured, currentReadBasis: review.basis)
        var mutation = FundingMutation(); mutation.uses = [use]
        // One confirmation covers a protected assignment and a reduction below the goal minimum reserve.
        if case .released(confirmedProtectedRelease: true) = use.kind,
            let goal = sourceBook.planning.goals.first(where: { $0.id == review.goal.id })
        {
            mutation.confirmedReserveReductions = [goal.target]
        }
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: review.basis)
        guard accepted.basis.storeGeneration == (try sourceBook.generation.advanced()) else {
            throw DomainValidationError.conflict
        }
        uses = accepted.records.uses
    }
}
