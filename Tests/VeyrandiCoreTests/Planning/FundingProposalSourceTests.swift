import Foundation
import Testing
import VeyrandiCore

struct FundingProposalSourceTests {
    private func propose(
        _ requests: (SpaceID, FundingRecords) throws -> [FundingRequest]
    ) throws -> FundingPlan {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis, cash: "100", assigned: "1")
        let run = try fundingRun(basis: basis, records: records)
        return try FundingEngine.propose(
            run: run, requests: requests(basis.spaceID, records), currentReadBasis: basis)
    }

    @Test func requestForAnUnknownTargetIsRejected() throws {
        #expect(throws: DomainValidationError.missingReference("funding proposal target")) {
            try propose { space, _ in
                [
                    try FundingRequest(
                        target: .init(spaceID: space, id: EntityID<FundingTarget>()), money: Money("5", currency: .eur))
                ]
            }
        }
    }

    @Test func requestFromAnUnknownSourceUnitIsRejected() throws {
        #expect(throws: DomainValidationError.missingReference("eligible funding proposal source")) {
            try propose { space, records in
                let target = try #require(records.allocations.first).target
                return [
                    try FundingRequest(
                        target: target, money: Money("5", currency: .eur),
                        source: .accountUnit(.init(spaceID: space, id: EntityID<AccountUnit>())))
                ]
            }
        }
    }

    @Test func requestFromAForeignSpaceSourceIsRejected() throws {
        #expect(throws: DomainValidationError.scopeMismatch) {
            try propose { _, records in
                let target = try #require(records.allocations.first).target
                return [
                    try FundingRequest(
                        target: target, money: Money("5", currency: .eur),
                        source: .accountUnit(.init(spaceID: SpaceID(), id: EntityID<AccountUnit>())))
                ]
            }
        }
    }

    @Test func requestFromAUnitIsAssignedToThatUnit() throws {
        var source: ScopedReference<AccountUnit>?
        let plan = try propose { space, records in
            let target = try #require(records.allocations.first).target
            let unit = try #require(records.units.first)
            source = .init(spaceID: space, id: unit.id)
            return [
                try FundingRequest(
                    target: target, money: Money("30", currency: .eur), source: .accountUnit(try #require(source)))
            ]
        }
        let proposal = try #require(plan.proposals.first)
        #expect(proposal.suggested == (try Money("30", currency: .eur)))
        #expect(proposal.assignment?.source == .accountUnit(try #require(source)))
    }
}
