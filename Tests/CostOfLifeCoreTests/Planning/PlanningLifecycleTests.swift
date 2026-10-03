import CostOfLifeCore
import Foundation
import Testing

struct PlanningLifecycleTests {
    let states: [LifecycleState] = [.active, .archived, .trashed(removedAt: Date(timeIntervalSince1970: 10))]

    @Test func archivedCoverageCountsButTrashDoesNot() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let obligation = try Obligation(
            metadata: metadata,
            terms: ObligationTerms(
                direction: .payable, due: Money("900", currency: .eur),
                dueDate: FinancialDate(year: 2026, month: 10, day: 3)))
        for state in states {
            let child = try RecordMetadata(spaceID: space, createdAt: metadata.createdAt, state: state)
            let coverage = try PaidCoverage(
                metadata: child, obligation: ScopedReference(spaceID: space, id: obligation.id),
                actualComponent: ScopedReference(spaceID: space, id: EntityID()),
                amounts: CoverageAmounts(
                    obligationMoney: Money("300", currency: .eur), actualMoney: Money("300", currency: .eur)))
            let expected = try Money(state.hasFinancialEffect ? "600" : "900", currency: .eur)
            #expect(try obligation.remaining(after: [coverage]) == expected)
        }
    }

    @Test func archivedAssignmentsAndUsesCountButTrashDoesNot() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let pool = try FundingAvailability(spaceID: space, netEligibleCash: Money("500", currency: .eur))
        for state in states {
            let child = try RecordMetadata(spaceID: space, createdAt: metadata.createdAt, state: state)
            let allocation = try FundingAllocation(
                metadata: child, target: ScopedReference(spaceID: space, id: EntityID()),
                assignment: FundingAssignment(money: Money("300", currency: .eur)))
            let expected = try Money(state.hasFinancialEffect ? "200" : "500", currency: .eur)
            #expect(try pool.unassigned(after: [allocation]) == expected)
            let activeAllocation = try FundingAllocation(
                metadata: metadata, target: allocation.target, assignment: allocation.assignment)
            let use = try FundingUse(
                metadata: child, allocation: ScopedReference(spaceID: space, id: activeAllocation.id),
                money: Money("100", currency: .eur), kind: .released(confirmedProtectedRelease: true))
            let remainder = try Money(state.hasFinancialEffect ? "200" : "300", currency: .eur)
            #expect(try activeAllocation.remaining(after: [use]) == remainder)
        }
    }

    @Test func trashedPlanLinksDoNotConsumeAnotherActualShare() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let trash = try RecordMetadata(
            spaceID: space, createdAt: metadata.createdAt, state: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
        let actual = ScopedReference<EventComponent>(spaceID: space, id: EntityID())
        let first = try PlanActualLink(
            metadata: metadata, cost: ScopedReference(spaceID: space, id: EntityID()), actual: actual,
            share: Money("60", currency: .eur))
        let removed = try PlanActualLink(
            metadata: trash, cost: first.cost, actual: actual, share: Money("60", currency: .eur))
        try PlanActualLink.validate([first, removed], actual: actual, available: Money("60", currency: .eur))
    }
}
