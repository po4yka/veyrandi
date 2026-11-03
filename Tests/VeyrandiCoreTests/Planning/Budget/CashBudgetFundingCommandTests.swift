import Foundation
import Testing
import VeyrandiCore

@Suite("Cash budget funding commands")
struct CashBudgetFundingCommandTests {
    /// A two-period cash budget funded from envelope target `funded`, with a second envelope target `other`.
    private struct Scenario {
        let fixture: BudgetEnvelopeFixture
        let funded: FundingTarget
        let other: FundingTarget
        let plan: BudgetPlan
        let book: LedgerBook

        /// `period` selects the budget period that the allocation of 100.00 funds.
        init(fundedPeriod period: Int) throws {
            fixture = try BudgetEnvelopeFixture(mode: .cashAssignment)
            funded = try FundingTarget(
                metadata: fixture.metadata, name: "Household", definition: .init(purpose: .envelope))
            other = try FundingTarget(
                metadata: fixture.metadata, name: "Holiday", definition: .init(purpose: .envelope))
            let target = ScopedReference<FundingTarget>(spaceID: fixture.space, id: funded.id)
            plan = try BudgetPlan.make(
                budget: fixture.budget, schedule: fixture.schedule(limit: nil), fundingTarget: target)
            let allocation = try FundingAllocation(
                metadata: fixture.metadata, target: target,
                assignment: .init(money: fixture.money("100")), period: plan.periods[period].definition.dates)
            book = try LedgerBook(
                spaceID: fixture.space, catalog: .init(categories: fixture.categories),
                planning: .init(budgets: [plan], targets: [funded, other], allocations: [allocation]))
        }

        func reference(_ target: FundingTarget) -> ScopedReference<FundingTarget> {
            .init(spaceID: fixture.space, id: target.id)
        }

        /// Applies the same budget with a schedule of `days` and the given funding target.
        func apply(days: Int = 27, target: FundingTarget? = nil, digest: String) throws -> LedgerBook {
            let next = try BudgetPlan.make(
                budget: plan.budget, schedule: fixture.schedule(limit: nil, days: days), retaining: plan,
                fundingTarget: reference(target ?? funded))
            let command = try LedgerCommand(
                identity: .init(
                    payloadDigest: digest,
                    expectedRevisions: [.init(target: .budget(fixture.reference), revision: .initial)]),
                operations: [.budget(next)], authorDeviceID: UUID())
            return try book.applying(command, at: fixture.instant).book
        }
    }

    @Test("A cash budget cannot move to another funding target without review")
    func retargetNeedsReview() throws {
        let scenario = try Scenario(fundedPeriod: 0)
        #expect(throws: DomainValidationError.invalidState("cash budget target requires review")) {
            try scenario.apply(target: scenario.other, digest: "retarget")
        }
        let kept = try scenario.apply(digest: "same target")
        let saved = try #require(kept.planning.budgets.first)
        #expect(saved.fundingTarget == scenario.reference(scenario.funded))
        #expect(saved.budget.metadata.revision == Revision(1))
    }

    @Test("A schedule change cannot drop a period that holds a funding allocation")
    func fundedPeriodIsKept() throws {
        let scenario = try Scenario(fundedPeriod: 1)
        #expect(throws: DomainValidationError.invalidState("funded budget period requires review")) {
            try scenario.apply(days: 13, digest: "shorter")
        }
    }

    @Test("A schedule change can drop a period without funding and keeps the funded one")
    func unfundedPeriodCanBeDropped() throws {
        let scenario = try Scenario(fundedPeriod: 0)
        let shorter = try scenario.apply(days: 13, digest: "shorter")
        let saved = try #require(shorter.planning.budgets.first)
        #expect(saved.periods.map(\.id) == [scenario.plan.periods[0].id])
        #expect(saved.periods[0].definition.dates == scenario.plan.periods[0].definition.dates)
        #expect(scenario.plan.periods.count == 2)
    }
}
