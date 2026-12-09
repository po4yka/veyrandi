import Foundation
import Testing
import VeyrandiCore

struct FundingAcceptanceBoundaryTests {
    @Test func incompleteBackingIsNotReportedAsShortage() throws {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis, cash: "500", assigned: "300")
        let target = try #require(records.targets.first)
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.isComplete)
        let reference = ScopedReference(spaceID: basis.spaceID, id: target.id)

        var unrated = FundingMutation()
        let unratedAllocation = try FundingAllocation(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            target: reference,
            assignment: FundingAssignment(money: Money("10", currency: .usd)))
        unrated.allocations = [unratedAllocation]
        #expect(throws: DomainValidationError.invalidState("incomplete funding backing")) {
            try FundingEngine.accept(run: run, mutation: unrated, currentReadBasis: basis)
        }

        var oversized = FundingMutation()
        let oversizedAllocation = try FundingAllocation(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            target: reference,
            assignment: FundingAssignment(money: Money("250", currency: .eur)))
        oversized.allocations = [oversizedAllocation]
        #expect(throws: DomainValidationError.outOfRange("funding shortage")) {
            try FundingEngine.accept(run: run, mutation: oversized, currentReadBasis: basis)
        }
    }

    @Test func shortageRejectsReassignmentAndAllowsConfirmedRelease() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "50", assigned: "100")
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let unit = try #require(records.units.first)
        let stored = try #require(records.allocations.first)
        let sourced = try FundingAllocation(
            id: stored.id, metadata: metadata, target: stored.target,
            assignment: FundingAssignment(
                money: stored.assignment.money,
                source: .accountUnit(ScopedReference(spaceID: basis.spaceID, id: unit.id))))
        records.allocations = [sourced]
        let other = try FundingTarget(metadata: metadata, name: "Other", definition: FundingDefinition(purpose: .goal))
        records.targets.append(other)
        let otherReference = ScopedReference(spaceID: basis.spaceID, id: other.id)
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.shortage == (try Money("50", currency: .eur)))

        let moved = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: sourced.id),
            money: Money("10", currency: .eur), kind: .reassigned(otherReference, confirmedProtectedRelease: false))
        let destination = try FundingAllocation(
            metadata: metadata, target: otherReference,
            assignment: FundingAssignment(money: Money("10", currency: .eur), source: sourced.assignment.source))
        var reassignment = FundingMutation()
        reassignment.uses = [moved]
        reassignment.allocations = [destination]
        reassignment.reassignments = [FundingReassignment(use: moved.id, destination: destination.id)]
        #expect(throws: DomainValidationError.outOfRange("funding shortage")) {
            try FundingEngine.accept(run: run, mutation: reassignment, currentReadBasis: basis)
        }

        let released = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: sourced.id),
            money: Money("10", currency: .eur), kind: .released(confirmedProtectedRelease: true))
        var release = FundingMutation()
        release.uses = [released]
        let accepted = try FundingEngine.accept(run: run, mutation: release, currentReadBasis: basis)
        let next = try FundingEngine.evaluate(read: accepted, currentReadBasis: accepted.basis)
        #expect(next.shortage == (try Money("40", currency: .eur)))
    }
}

extension FundingAcceptanceBoundaryTests {
    @Test func reserveCheckValuesAllocationsAtTheReadRate() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis, cash: "500", assigned: "300")
        let reserve = try FundingTarget(
            metadata: metadata, name: "Reserve",
            definition: FundingDefinition(purpose: .goal, minimumReserve: Money("100", currency: .usd)))
        let reference = ScopedReference(spaceID: basis.spaceID, id: reserve.id)
        let retained = try rate(.eur, .usd, "1.5")
        let held = try FundingAllocation(
            metadata: metadata, target: reference,
            assignment: FundingAssignment(
                money: Money("90", currency: .eur), targetEstimate: Money("135", currency: .usd),
                exchangeRate: retained))
        records.targets.append(reserve)
        records.allocations.append(held)
        records.rates = [try rate(.eur, .usd, "1.2")]
        let run = try fundingRun(basis: basis, records: records)

        var release = FundingMutation()
        let releaseTen = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: held.id),
            money: Money("10", currency: .eur), kind: .released(confirmedProtectedRelease: true))
        release.uses = [releaseTen]
        #expect(throws: DomainValidationError.invalidState("minimum reserve release requires confirmation")) {
            try FundingEngine.accept(run: run, mutation: release, currentReadBasis: basis)
        }
    }

    @Test func retainedEstimateInAnotherCurrencyDoesNotBlockTheReserveCheck() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis, cash: "500", assigned: "300")
        let reserve = try FundingTarget(
            metadata: metadata, name: "Reserve",
            definition: FundingDefinition(purpose: .goal, minimumReserve: Money("100", currency: .usd)))
        let held = try FundingAllocation(
            metadata: metadata, target: ScopedReference(spaceID: basis.spaceID, id: reserve.id),
            assignment: FundingAssignment(
                money: Money("90", currency: .eur), targetEstimate: Money("9000", currency: .rub),
                exchangeRate: rate(.eur, .rub, "100")))
        records.targets.append(reserve)
        records.allocations.append(held)
        records.rates = [try rate(.eur, .usd, "1.2")]
        let run = try fundingRun(basis: basis, records: records)

        var release = FundingMutation()
        let releaseTwo = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: held.id),
            money: Money("2", currency: .eur), kind: .released(confirmedProtectedRelease: true))
        release.uses = [releaseTwo]
        _ = try FundingEngine.accept(run: run, mutation: release, currentReadBasis: basis)
    }

    @Test func untouchedReserveWithoutARateDoesNotBlockAnotherTarget() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis, cash: "500", assigned: "300")
        let first = try #require(records.targets.first)
        let reserve = try FundingTarget(
            metadata: metadata, name: "Reserve",
            definition: FundingDefinition(purpose: .goal, minimumReserve: Money("100", currency: .usd)))
        let reference = ScopedReference(spaceID: basis.spaceID, id: reserve.id)
        let gbp = try Currency(code: "GBP")
        let held = try FundingAllocation(
            metadata: metadata, target: reference,
            assignment: FundingAssignment(money: Money("50", currency: gbp)))
        records.targets.append(reserve)
        records.allocations.append(held)
        records.rates = [try rate(gbp, .eur, "1.2")]
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.isComplete)

        var other = FundingMutation()
        other.allocations = [
            try FundingAllocation(
                metadata: metadata, target: ScopedReference(spaceID: basis.spaceID, id: first.id),
                assignment: FundingAssignment(money: Money("10", currency: .eur)))
        ]
        _ = try FundingEngine.accept(run: run, mutation: other, currentReadBasis: basis)

        var release = FundingMutation()
        release.uses = [
            try FundingUse(
                metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: held.id),
                money: Money("10", currency: gbp), kind: .released(confirmedProtectedRelease: true))
        ]
        #expect(throws: DomainValidationError.currencyMismatch) {
            try FundingEngine.accept(run: run, mutation: release, currentReadBasis: basis)
        }
    }

    @Test func acceptanceRequiresAnActiveTargetForNewAllocationsAndReassignments() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let removed = LifecycleState.trashed(removedAt: Date(timeIntervalSince1970: 10))
        for state in [LifecycleState.archived, removed] {
            var records = try fundedRecords(basis: basis, cash: "500", assigned: "300")
            let inactive = try FundingTarget(
                metadata: RecordMetadata.fixture(
                    spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: state), name: "Closed",
                definition: FundingDefinition(purpose: .goal))
            let reference = ScopedReference(spaceID: basis.spaceID, id: inactive.id)
            records.targets.append(inactive)
            let stored = try #require(records.allocations.first)
            let run = try fundingRun(basis: basis, records: records)

            var added = FundingMutation()
            let closedAllocation = try FundingAllocation(
                metadata: metadata, target: reference,
                assignment: FundingAssignment(money: Money("50", currency: .eur)))
            added.allocations = [closedAllocation]
            #expect(throws: DomainValidationError.invalidState("inactive funding target")) {
                try FundingEngine.accept(run: run, mutation: added, currentReadBasis: basis)
            }

            let moved = try FundingUse(
                metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: stored.id),
                money: Money("50", currency: .eur), kind: .reassigned(reference, confirmedProtectedRelease: false))
            let destination = try FundingAllocation(
                metadata: metadata, target: reference, assignment: FundingAssignment(money: Money("50", currency: .eur))
            )
            var reassignment = FundingMutation()
            reassignment.uses = [moved]
            reassignment.allocations = [destination]
            reassignment.reassignments = [FundingReassignment(use: moved.id, destination: destination.id)]
            #expect(throws: DomainValidationError.invalidState("inactive funding target")) {
                try FundingEngine.accept(run: run, mutation: reassignment, currentReadBasis: basis)
            }
        }
    }

    @Test func acceptanceRejectsAnUnknownTarget() throws {
        let basis = try executionBasis()
        let run = try fundingRun(basis: basis, records: fundedRecords(basis: basis))
        var mutation = FundingMutation()
        let orphanAllocation = try FundingAllocation(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            target: ScopedReference(spaceID: basis.spaceID, id: EntityID()),
            assignment: FundingAssignment(money: Money("10", currency: .eur)))
        mutation.allocations = [orphanAllocation]
        #expect(throws: DomainValidationError.missingReference("funding target")) {
            try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        }
    }

    private func rate(_ source: Currency, _ destination: Currency, _ value: String) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: CurrencyPair(source: source, destination: destination), rate: ExactDecimal(value),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
    }
}
