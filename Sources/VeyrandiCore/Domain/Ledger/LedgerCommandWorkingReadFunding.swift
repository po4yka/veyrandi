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
        // A linked goal transfer earlier in this command adds its cash to the read; nothing else can.
        let cashBook = events == sourceBook.events ? sourceBook : try provisionalCashBook()
        var records = FundingRecords()
        records.targets = sourceBook.planning.targets; records.allocations = sourceBook.planning.allocations
        records.uses = sourceBook.planning.uses; records.reassignments = sourceBook.planning.reassignments
        let captured = try FinancialEngineRead(ledger: cashBook, basis: review.basis).fundingRead(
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
        if isLinkedGoalTransfer(command) { return }
        if command.operations.contains(where: {
            switch $0 {
            case .receivedCashAssignment, .reviewedFundingUse, .reviewedFundingProposal, .reviewedFundingMove,
                .reviewedGoalRelease:
                true
            default: false
            }
        }) {
            guard command.operations.count == 1 else {
                throw DomainValidationError.invalidValue("funding mutation requires separate review")
            }
        }
    }
}

extension LedgerCommandWorkingRead {
    /// The source book with the events of this command, at the same generation, for the cash read of a linked goal
    /// transfer.
    func provisionalCashBook() throws -> LedgerBook {
        try LedgerBook(
            spaceID: spaceID, generation: sourceBook.generation, accounts: sourceBook.accounts,
            units: sourceBook.units, openings: sourceBook.openings, events: events,
            catalog: sourceBook.catalog, planning: sourceBook.planning, capital: sourceBook.capital,
            execution: sourceBook.execution)
    }
}

extension LedgerBook {
    /// Exactly one transfer event and one received-cash assignment: the event moves the assigned amount from another
    /// unit of the same currency into the unit that backs the assignment, with no other component or movement.
    func isLinkedGoalTransfer(_ command: LedgerCommand) -> Bool {
        guard command.operations.count == 2, case .event(let event) = command.operations[0],
            case .receivedCashAssignment(let review) = command.operations[1],
            case .accountUnit(let destination) = review.allocation.assignment.source,
            event.components.count == 1, event.components[0].purpose == .transferPrincipal,
            event.movements.count == 2, !events.contains(where: { $0.id == event.id })
        else { return false }
        let money = review.allocation.assignment.money
        let incoming = event.movements.first { $0.amount.isPositive }
        let outgoing = event.movements.first { $0.amount.isNegative }
        guard let incoming, let outgoing,
            incoming.accountUnit.id == destination.id, outgoing.accountUnit.id != destination.id,
            incoming.amount == money, outgoing.amount == (try? money.negated()), event.components[0].amount == money,
            event.dates.financialDate == review.cutoff
        else { return false }
        return true
    }
}
