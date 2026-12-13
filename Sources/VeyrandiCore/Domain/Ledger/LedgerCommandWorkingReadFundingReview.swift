import Foundation

extension LedgerCommandWorkingRead {
    mutating func acceptFundingProposal(_ review: ReviewedFundingProposal, at instant: Date) throws {
        try requireReviewDay(review.cutoff, timeZone: review.timeZoneIdentifier, at: instant)
        guard review.basis.storeGeneration == sourceBook.generation else { throw DomainValidationError.conflict }
        guard !review.allocations.contains(where: { value in allocations.contains { $0.id == value.id } }) else {
            throw DomainValidationError.invalidState("funding proposal allocation is immutable")
        }
        var mutation = FundingMutation()
        mutation.allocations = try review.allocations.map { try rebased($0, at: instant) }
        let accepted = try acceptFunding(
            mutation, basis: review.basis, cutoff: review.cutoff, currency: review.currency)
        allocations = accepted.allocations
    }

    mutating func acceptFundingMove(_ review: ReviewedFundingMove, at instant: Date) throws {
        try requireReviewDay(review.cutoff, timeZone: review.timeZoneIdentifier, at: instant)
        guard review.basis.storeGeneration == sourceBook.generation else { throw DomainValidationError.conflict }
        guard !uses.contains(where: { $0.id == review.use.id }),
            !allocations.contains(where: { $0.id == review.destination.id })
        else { throw DomainValidationError.invalidState("funding move is immutable") }
        try sourceBook.requireFundingMove(review)
        var mutation = FundingMutation()
        let value = review.use
        mutation.uses = [
            try FundingUse(
                id: value.id, metadata: revisionRules.rebasedMetadata(value.metadata, previous: nil, at: instant),
                allocation: value.allocation, money: value.money, kind: value.kind, reason: value.reason)
        ]
        mutation.allocations = [try rebased(review.destination, at: instant)]
        mutation.reassignments = [.init(use: value.id, destination: review.destination.id)]
        let accepted = try acceptFunding(
            mutation, basis: review.basis, cutoff: review.cutoff, currency: review.currency)
        allocations = accepted.allocations; uses = accepted.uses; reassignments = accepted.reassignments
    }

    private func rebased(_ value: FundingAllocation, at instant: Date) throws -> FundingAllocation {
        try FundingAllocation(
            id: value.id, metadata: revisionRules.rebasedMetadata(value.metadata, previous: nil, at: instant),
            target: value.target, assignment: value.assignment, period: value.period)
    }

    private func acceptFunding(
        _ mutation: FundingMutation, basis: CalculationReadBasis, cutoff: FinancialDate, currency: Currency
    ) throws -> FundingRecords {
        var records = FundingRecords()
        records.targets = sourceBook.planning.targets; records.allocations = sourceBook.planning.allocations
        records.uses = sourceBook.planning.uses; records.reassignments = sourceBook.planning.reassignments
        let captured = try FinancialEngineRead(ledger: sourceBook, basis: basis).fundingRead(
            cutoff: cutoff, reportingCurrency: currency, records: records)
        let run = try FundingEngine.evaluate(read: captured, currentReadBasis: basis)
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        guard accepted.basis.storeGeneration == (try sourceBook.generation.advanced()) else {
            throw DomainValidationError.conflict
        }
        return accepted.records
    }

    private func requireReviewDay(_ cutoff: FinancialDate, timeZone: String, at instant: Date) throws {
        guard let today = try DomainTimeZone.day(of: instant, in: timeZone) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        guard today == cutoff else { throw DomainValidationError.invalidState("funding review date changed") }
    }
}

extension LedgerBook {
    func requireFundingMove(_ review: ReviewedFundingMove) throws {
        guard let source = planning.budgets.first(where: { $0.budget.id == review.sourceBudget.id }),
            let destination = planning.budgets.first(where: { $0.budget.id == review.destinationBudget.id }),
            source.budget.metadata.state.isActive, destination.budget.metadata.state.isActive,
            source.budget.definition.mode == .cashAssignment, destination.budget.definition.mode == .cashAssignment,
            source.budget.definition.currency == review.currency,
            destination.budget.definition.currency == review.currency,
            let sourcePeriod = source.periods.first(where: { $0.id == review.sourcePeriod.id }),
            let destinationPeriod = destination.periods.first(where: { $0.id == review.destinationPeriod.id }),
            sourcePeriod.metadata.state.isActive, destinationPeriod.metadata.state.isActive,
            let allocation = planning.allocations.first(where: { $0.id == review.use.allocation.id }),
            allocation.metadata.state.isActive, allocation.target == source.fundingTarget,
            allocation.period == sourcePeriod.definition.dates,
            review.destination.target == destination.fundingTarget,
            review.destination.period == destinationPeriod.definition.dates
        else { throw DomainValidationError.conflict }
    }
}
