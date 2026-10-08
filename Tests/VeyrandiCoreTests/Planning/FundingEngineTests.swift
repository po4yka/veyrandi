import Foundation
import Testing
import VeyrandiCore

struct FundingEngineTests {
    @Test func acceptedAssignmentAdvancesOneReadGeneration() throws {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis)
        let target = try #require(records.targets.first)
        let read = try FundingRead(basis: basis, cutoff: executionDay(), reportingCurrency: .eur, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        var mutation = FundingMutation()
        let allocation = try FundingAllocation(
            metadata: RecordMetadata(spaceID: basis.spaceID),
            target: ScopedReference(spaceID: basis.spaceID, id: target.id),
            assignment: FundingAssignment(money: Money("200", currency: .eur)))
        mutation.allocations = [allocation]
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        #expect(accepted.basis.storeGeneration == (try basis.storeGeneration.advanced()))
        #expect(accepted.records.allocations.count == 2)
        #expect(run.read.records.allocations.count == 1)
    }
    @Test func partialProposalShowsShortageWithoutChangingRead() throws {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis)
        let target = try #require(records.targets.first)
        let read = try FundingRead(basis: basis, cutoff: executionDay(), reportingCurrency: .eur, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        let request = try FundingRequest(
            target: ScopedReference(spaceID: basis.spaceID, id: target.id), money: Money("250", currency: .eur),
            allowPartial: true)
        let plan = try FundingEngine.propose(run: run, requests: [request], currentReadBasis: basis)
        let proposal = try #require(plan.proposals.first)
        #expect(proposal.suggested == (try Money("200", currency: .eur)))
        #expect(proposal.shortage == (try Money("50", currency: .eur)))
        #expect(run.read.records.allocations == records.allocations)
    }
    @Test func effectiveUsesReleaseBackingOnce() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "70", assigned: "50")
        let allocation = try #require(records.allocations.first)
        let use = try FundingUse(
            metadata: RecordMetadata(spaceID: basis.spaceID),
            allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
            money: Money("10", currency: .eur), kind: .released(confirmedProtectedRelease: true))
        records.uses = [use]
        let read = try FundingRead(basis: basis, cutoff: executionDay(), reportingCurrency: .eur, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        #expect(run.assigned == (try Money("40", currency: .eur)))
        #expect(run.unassigned == (try Money("30", currency: .eur)))
    }
    @Test func emptyReadHasNoAvailableCash() throws {
        let basis = try executionBasis()
        let read = try FundingRead(
            basis: basis, cutoff: executionDay(), reportingCurrency: .eur)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        #expect(run.isComplete)
        #expect(run.available.isZero)
    }

    @Test func signedEligibleBalancesAreNettedBeforeClamping() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        let account = try Account(metadata: metadata, name: "Cash", type: .bank)
        let first = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
        let secondAccount = try Account(metadata: metadata, name: "Overdrawn", type: .cash)
        let second = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: secondAccount.id), currency: .eur)
        var records = FundingRecords()
        records.accounts = [account, secondAccount]
        records.units = [first, second]
        records.balances = [
            ScopedReference(spaceID: basis.spaceID, id: first.id): .anchored(try Money("100", currency: .eur)),
            ScopedReference(spaceID: basis.spaceID, id: second.id): .anchored(try Money("-30", currency: .eur)),
        ]
        let read = try FundingRead(
            basis: basis, cutoff: executionDay(), reportingCurrency: .eur, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        #expect(run.available == (try Money("70", currency: .eur)))
        #expect(run.deficit.isZero)
    }
}

extension FundingEngineTests {
    @Test func manyAccountsAllocationsAndUsesKeepExactTotalsAndGaps() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        var records = try fundedRecords(basis: basis, cash: "0", assigned: "1")
        records.allocations = []
        let target = ScopedReference(spaceID: basis.spaceID, id: try #require(records.targets.first).id)
        var sources: [ScopedReference<AccountUnit>] = []
        for index in 0...500 {
            let account = try Account(metadata: metadata, name: "Account \(index)", type: .bank)
            let unit = try AccountUnit(
                metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
            let reference = ScopedReference(spaceID: basis.spaceID, id: unit.id)
            records.accounts.append(account)
            records.units.append(unit)
            guard index < 500 else { sources.append(reference); continue }
            records.balances[reference] = .anchored(try Money("10", currency: .eur))
            let allocation = try FundingAllocation(
                metadata: metadata, target: target,
                assignment: FundingAssignment(money: Money("8", currency: .eur), source: .accountUnit(reference)))
            records.allocations.append(allocation)
            for _ in 0..<3 {
                records.uses.append(
                    try FundingUse(
                        metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
                        money: Money("1", currency: .eur), kind: .released(confirmedProtectedRelease: false)))
            }
        }
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.backing.count == 501)
        #expect(run.assigned == (try Money("2500", currency: .eur)))
        #expect(run.available == (try Money("5000", currency: .eur)))
        #expect(run.unassigned == (try Money("2500", currency: .eur)))
        #expect(run.outstanding.count == 500)
        let five = try Money("5", currency: .eur)
        #expect(run.outstanding.values.allSatisfy { $0 == five })
        #expect(run.shortage.isZero)
        #expect(run.gaps == [.balance(try #require(sources.first))])
    }
}

func executionBasis(spaceID: SpaceID = SpaceID()) throws -> CalculationReadBasis {
    try CalculationReadBasis(
        spaceID: spaceID, principal: EntityID(), storeID: UUID(), storeGeneration: .initial,
        accessRevision: AccessRevision(spaceID: spaceID, generation: .initial))
}

func executionDay(_ day: Int = 4) throws -> FinancialDate { try FinancialDate(year: 2026, month: 10, day: day) }

func fundedRecords(
    basis: CalculationReadBasis, cash: String = "500", assigned: String = "300"
) throws -> FundingRecords {
    let metadata = try RecordMetadata(spaceID: basis.spaceID)
    let account = try Account(metadata: metadata, name: "Bank", type: .bank)
    let unit = try AccountUnit(
        metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
    let target = try FundingTarget(
        metadata: metadata, name: "Trip",
        definition: FundingDefinition(purpose: .plan, target: Money("600", currency: .eur)))
    let allocation = try FundingAllocation(
        metadata: metadata, target: ScopedReference(spaceID: basis.spaceID, id: target.id),
        assignment: FundingAssignment(money: Money(assigned, currency: .eur)))
    var records = FundingRecords()
    records.accounts = [account]
    records.units = [unit]
    let reference = ScopedReference(spaceID: basis.spaceID, id: unit.id)
    records.balances = [reference: .anchored(try Money(cash, currency: .eur))]
    records.targets = [target]
    records.allocations = [allocation]
    return records
}
