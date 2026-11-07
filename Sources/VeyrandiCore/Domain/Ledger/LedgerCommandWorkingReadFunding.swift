import Foundation

extension LedgerCommandWorkingRead {
    mutating func acceptReceivedCash(_ review: ReceivedCashAssignment, at instant: Date) throws {
        try review.requireCurrentDay(at: instant)
        guard review.basis.storeGeneration == sourceBook.generation else { throw DomainValidationError.conflict }
        guard !allocations.contains(where: { $0.id == review.allocation.id }) else {
            throw DomainValidationError.invalidState("received-cash allocation is immutable")
        }
        let value = review.allocation
        let allocation = try FundingAllocation(
            id: value.id, metadata: rebasedMetadata(value.metadata, previous: nil, at: instant),
            target: value.target, assignment: value.assignment, period: value.period)
        var records = FundingRecords()
        records.targets = sourceBook.planning.targets; records.allocations = sourceBook.planning.allocations
        records.uses = sourceBook.planning.uses; records.reassignments = sourceBook.planning.reassignments
        let captured = try FinancialEngineRead(ledger: sourceBook, basis: review.basis).fundingRead(
            cutoff: review.cutoff, reportingCurrency: review.currency, records: records)
        let run = try FundingEngine.evaluate(read: captured, currentReadBasis: review.basis)
        var mutation = FundingMutation(); mutation.allocations = [allocation]
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: review.basis)
        let nextGeneration = try sourceBook.generation.advanced()
        guard accepted.basis.storeGeneration == nextGeneration else { throw DomainValidationError.conflict }
        allocations = accepted.records.allocations
    }
}

extension LedgerBook {
    /// A reviewed received-cash assignment reads the accepted cash snapshot, not new effects in its command.
    func requireReviewedFundingAlone(_ command: LedgerCommand) throws {
        let planUses = command.operations.filter {
            if case .reviewedPlanFundingUse = $0 { return true }
            return false
        }
        // One plan use can draw on several allocations, so plan uses travel together and with nothing else.
        guard planUses.isEmpty || planUses.count == command.operations.count else {
            throw DomainValidationError.invalidValue("funding mutation requires separate review")
        }
        if command.operations.contains(where: {
            switch $0 {
            case .receivedCashAssignment, .reviewedFundingUse, .reviewedFundingProposal, .reviewedFundingMove: true
            default: false
            }
        }) {
            guard command.operations.count == 1 else {
                throw DomainValidationError.invalidValue("funding mutation requires separate review")
            }
        }
    }
}
