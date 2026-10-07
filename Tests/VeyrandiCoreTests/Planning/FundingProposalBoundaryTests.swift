import Testing
import VeyrandiCore

struct FundingProposalBoundaryTests {
    @Test func noMoneyIsSuggestedWhileAShortageExists() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        var records = try fundedRecords(basis: basis, cash: "100", assigned: "150")
        let original = try #require(records.allocations.first)
        let first = try #require(records.units.first)
        records.allocations = [
            try FundingAllocation(
                id: original.id, metadata: metadata, target: original.target,
                assignment: FundingAssignment(
                    money: original.assignment.money,
                    source: .accountUnit(ScopedReference(spaceID: basis.spaceID, id: first.id))))
        ]
        let account = try Account(metadata: metadata, name: "Second", type: .cash)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
        records.accounts.append(account)
        records.units.append(unit)
        records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
            try Money("100", currency: .eur))
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.shortage == (try Money("50", currency: .eur)))

        let plan = try FundingEngine.propose(
            run: run, requests: [FundingRequest(target: original.target, money: Money("30", currency: .eur))],
            currentReadBasis: basis)
        let proposal = try #require(plan.proposals.first)
        #expect(proposal.suggested.isZero)
        #expect(proposal.assignment == nil)
        #expect(proposal.shortage == (try Money("30", currency: .eur)))
        _ = try acceptAll(plan, run: run, basis: basis)
    }
}

private func acceptAll(_ plan: FundingPlan, run: FundingRun, basis: CalculationReadBasis) throws -> FundingRead {
    var mutation = FundingMutation()
    for proposal in plan.proposals {
        guard let assignment = proposal.assignment else { continue }
        mutation.allocations.append(
            try FundingAllocation(
                metadata: RecordMetadata(spaceID: basis.spaceID), target: proposal.request.target,
                assignment: assignment))
    }
    return try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
}
