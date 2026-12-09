import Foundation
import Testing
import VeyrandiCore

struct FundingAcceptedUseTests {
    @Test func protectedReleaseNeedsConfirmationAndConfirmedReassignmentConservesBacking() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis)
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let existing = try #require(records.allocations.first)
        let original = try FundingAllocation(
            id: existing.id, metadata: metadata, target: existing.target,
            assignment: FundingAssignment(money: existing.assignment.money, protected: true))
        records.allocations = [original]
        let destinationTarget = try FundingTarget(
            metadata: metadata, name: "Other", definition: FundingDefinition(purpose: .goal))
        records.targets.append(destinationTarget)
        let targetReference = ScopedReference(spaceID: basis.spaceID, id: destinationTarget.id)
        let run = try fundingRun(basis: basis, records: records)
        let unconfirmed = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: original.id),
            money: Money("100", currency: .eur), kind: .released(confirmedProtectedRelease: false))
        var release = FundingMutation()
        release.uses = [unconfirmed]
        #expect(throws: DomainValidationError.self) {
            try FundingEngine.accept(run: run, mutation: release, currentReadBasis: basis)
        }
        let use = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: original.id),
            money: Money("100", currency: .eur), kind: .reassigned(targetReference, confirmedProtectedRelease: true))
        let destination = try FundingAllocation(
            metadata: metadata, target: targetReference,
            assignment: FundingAssignment(money: Money("100", currency: .eur), protected: true))
        var mutation = FundingMutation()
        mutation.uses = [use]
        mutation.allocations = [destination]
        mutation.reassignments = [FundingReassignment(use: use.id, destination: destination.id)]
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        let next = try FundingEngine.evaluate(read: accepted, currentReadBasis: accepted.basis)
        #expect(next.assigned == (try Money("300", currency: .eur)))
        #expect(next.unassigned == (try Money("200", currency: .eur)))
    }

    @Test func futureConsumptionRetainsTodaysAssignmentAndActualCapsAreShared() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis)
        let unit = try #require(records.units.first)
        let allocation = try #require(records.allocations.first)
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .eur))
        let reference = ScopedReference(spaceID: basis.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: Money("-100", currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata,
            dates: DateRoles(financialDate: executionDay(6), recordedAt: Date(timeIntervalSince1970: 0)),
            content: LedgerEventContent(components: [component], movements: [movement]))
        records.events = [event]
        let use = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
            money: Money("60", currency: .eur), kind: .consumed(reference))
        records.uses = [use]
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.assigned == (try Money("300", currency: .eur)))
        let duplicateShare = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
            money: Money("60", currency: .eur), kind: .consumed(reference))
        records.uses.append(duplicateShare)
        #expect(try fundingRun(basis: basis, records: records).inactiveConsumption == [reference])
    }

    @Test func priorityThenOrderDeterministicallySharesFinitePoolAndKeepsReserve() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "500", assigned: "400")
        let first = try #require(records.targets.first)
        let priority = try FundingTarget(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            name: "Priority",
            definition: FundingDefinition(purpose: .protectedReserve, priority: 10))
        records.targets.append(priority)
        let firstRequest = try FundingRequest(
            target: ScopedReference(spaceID: basis.spaceID, id: first.id), money: Money("80", currency: .eur),
            allowPartial: true)
        let priorityRequest = try FundingRequest(
            target: ScopedReference(spaceID: basis.spaceID, id: priority.id), money: Money("80", currency: .eur),
            allowPartial: true)
        let run = try fundingRun(basis: basis, records: records)
        let plan = try FundingEngine.propose(
            run: run, requests: [firstRequest, priorityRequest], currentReadBasis: basis,
            minimumPoolReserve: Money("10", currency: .eur))
        let reverse = try FundingEngine.propose(
            run: run, requests: [priorityRequest, firstRequest], currentReadBasis: basis,
            minimumPoolReserve: Money("10", currency: .eur))
        #expect(plan == reverse)
        #expect(plan.proposals.map(\.suggested.amount.canonicalString) == ["80", "10"])
        #expect(plan.proposals.first?.request.target == priorityRequest.target)
    }
}
