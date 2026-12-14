import Foundation
import Testing
import VeyrandiCore

struct FundingProposalBoundaryTests {
    @Test func noMoneyIsSuggestedWhileAShortageExists() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis, cash: "100", assigned: "150")
        let original = try #require(records.allocations.first)
        let first = try #require(records.units.first)
        let sourced = try FundingAllocation(
            id: original.id, metadata: metadata, target: original.target,
            assignment: FundingAssignment(
                money: original.assignment.money,
                source: .accountUnit(ScopedReference(spaceID: basis.spaceID, id: first.id))))
        records.allocations = [sourced]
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

extension FundingProposalBoundaryTests {
    @Test func priorityDecidesProposalOrderBeforeAnyReserve() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis, cash: "100", assigned: "1")
        records.allocations = []
        let hundred = try Money("100", currency: .eur)
        let reserved = try FundingTarget(
            metadata: metadata, name: "Reserved",
            definition: FundingDefinition(
                purpose: .plan, target: hundred, priority: 0, minimumReserve: Money("10", currency: .eur)))
        let urgent = try FundingTarget(
            metadata: metadata, name: "Urgent",
            definition: FundingDefinition(purpose: .plan, target: hundred, priority: 100))
        records.targets = [reserved, urgent]
        let run = try fundingRun(basis: basis, records: records)
        func reference(_ target: FundingTarget) -> ScopedReference<FundingTarget> {
            ScopedReference(spaceID: basis.spaceID, id: target.id)
        }

        let plan = try FundingEngine.propose(
            run: run,
            requests: [
                FundingRequest(target: reference(reserved), money: hundred),
                FundingRequest(target: reference(urgent), money: hundred),
            ], currentReadBasis: basis)
        #expect(plan.proposals.map(\.request.target) == [reference(urgent), reference(reserved)])
        #expect(plan.proposals.map(\.suggested) == [hundred, Money(.zero, currency: .eur)])
    }

    @Test func equalPriorityUsesExplicitOrderThenIdentity() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis, cash: "100", assigned: "1")
        records.allocations = []
        let hundred = try Money("100", currency: .eur)
        func target(_ id: String) throws -> FundingTarget {
            try FundingTarget(
                id: EntityID(#require(UUID(uuidString: id))), metadata: metadata, name: id,
                definition: FundingDefinition(purpose: .plan, target: hundred, priority: 5))
        }
        let low = try target("00000000-0000-0000-0000-000000000001")
        let high = try target("00000000-0000-0000-0000-000000000002")
        records.targets = [high, low]
        let run = try fundingRun(basis: basis, records: records)
        func reference(_ target: FundingTarget) -> ScopedReference<FundingTarget> {
            ScopedReference(spaceID: basis.spaceID, id: target.id)
        }

        let byIdentity = try FundingEngine.propose(
            run: run,
            requests: [
                FundingRequest(target: reference(high), money: hundred),
                FundingRequest(target: reference(low), money: hundred),
            ], currentReadBasis: basis)
        #expect(byIdentity.proposals.map(\.request.target) == [reference(low), reference(high)])

        let byOrder = try FundingEngine.propose(
            run: run,
            requests: [
                FundingRequest(target: reference(low), money: hundred, order: 2),
                FundingRequest(target: reference(high), money: hundred, order: 1),
            ], currentReadBasis: basis)
        #expect(byOrder.proposals.map(\.request.target) == [reference(high), reference(low)])
    }
}

extension FundingProposalBoundaryTests {
    @Test func shortageIsTheUncoverableAmountWithoutPartialFunding() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "70", assigned: "1")
        records.allocations = []
        let target = try #require(records.targets.first)
        let reference = ScopedReference(spaceID: basis.spaceID, id: target.id)
        let run = try fundingRun(basis: basis, records: records)

        let tooLarge = try FundingEngine.propose(
            run: run, requests: [FundingRequest(target: reference, money: Money("80", currency: .eur))],
            currentReadBasis: basis)
        let large = try #require(tooLarge.proposals.first)
        #expect(large.suggested.isZero)
        #expect(large.assignment == nil)
        #expect(large.shortage == (try Money("10", currency: .eur)))

        let fits = try FundingEngine.propose(
            run: run, requests: [FundingRequest(target: reference, money: Money("30", currency: .eur))],
            currentReadBasis: basis)
        let small = try #require(fits.proposals.first)
        #expect(small.suggested == (try Money("30", currency: .eur)))
        #expect(small.shortage.isZero)
    }

    @Test func subMinorCapacityFloorsTheShortage() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "100.01", assigned: "1")
        records.allocations = []
        let unit = try #require(records.units.first)
        let balance = ScopedReference(spaceID: basis.spaceID, id: unit.id)
        let dollarUnit = try AccountUnit(
            id: unit.id, metadata: unit.metadata, account: unit.account, currency: .usd)
        records.units = [dollarUnit]
        records.balances[balance] = .anchored(try Money("100.01", currency: .usd))
        let halfRate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
        records.rates = [halfRate]
        let target = try #require(records.targets.first)
        let reference = ScopedReference(spaceID: basis.spaceID, id: target.id)
        let run = try fundingRun(basis: basis, records: records)

        let sixty = try FundingEngine.propose(
            run: run, requests: [FundingRequest(target: reference, money: Money("60", currency: .eur))],
            currentReadBasis: basis)
        #expect(try #require(sixty.proposals.first).shortage == (try Money("10", currency: .eur)))

        let partial = try FundingEngine.propose(
            run: run,
            requests: [FundingRequest(target: reference, money: Money("50.01", currency: .eur), allowPartial: true)],
            currentReadBasis: basis)
        let proposal = try #require(partial.proposals.first)
        #expect(proposal.suggested == (try Money("50", currency: .eur)))
        #expect(proposal.shortage == (try Money("0.01", currency: .eur)))

        let whole = try FundingEngine.propose(
            run: run, requests: [FundingRequest(target: reference, money: Money("50.01", currency: .eur))],
            currentReadBasis: basis)
        let rejected = try #require(whole.proposals.first)
        #expect(rejected.suggested.isZero)
        #expect(rejected.shortage == (try Money("0.01", currency: .eur)))
    }
}

extension FundingProposalBoundaryTests {
    @Test func missingTargetCurrencyRateStillProposesWithoutAnEstimate() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis, cash: "500", assigned: "1")
        records.allocations = []
        let target = try FundingTarget(
            metadata: metadata, name: "Dollars",
            definition: FundingDefinition(purpose: .plan, target: Money("600", currency: .usd)))
        records.targets = [target]
        let toReporting = try ExchangeRateBasis(
            pair: CurrencyPair(source: .gel, destination: .eur), rate: ExactDecimal("0.35"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
        records.rates = [toReporting]
        let run = try fundingRun(basis: basis, records: records)
        let reference = ScopedReference(spaceID: basis.spaceID, id: target.id)

        let plan = try FundingEngine.propose(
            run: run, requests: [FundingRequest(target: reference, money: Money("100", currency: .gel))],
            currentReadBasis: basis)
        let assignment = try #require(plan.proposals.first?.assignment)
        #expect(assignment.money == (try Money("100", currency: .gel)))
        #expect(assignment.targetEstimate == nil)
        #expect(assignment.exchangeRate == nil)
        _ = try acceptAll(plan, run: run, basis: basis)

        let direct = try ExchangeRateBasis(
            pair: CurrencyPair(source: .gel, destination: .usd), rate: ExactDecimal("0.4"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
        records.rates = [toReporting, direct]
        let rated = try fundingRun(basis: basis, records: records)
        let withEstimate = try FundingEngine.propose(
            run: rated, requests: [FundingRequest(target: reference, money: Money("100", currency: .gel))],
            currentReadBasis: basis)
        let estimated = try #require(withEstimate.proposals.first?.assignment)
        #expect(estimated.targetEstimate == (try Money("40", currency: .usd)))
        #expect(estimated.exchangeRate == direct)
    }
}

private func acceptAll(_ plan: FundingPlan, run: FundingRun, basis: CalculationReadBasis) throws -> FundingRead {
    var mutation = FundingMutation()
    for proposal in plan.proposals {
        guard let assignment = proposal.assignment else { continue }
        mutation.allocations.append(
            try FundingAllocation(
                metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
                target: proposal.request.target,
                assignment: assignment))
    }
    return try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
}
