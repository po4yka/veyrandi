import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCashBudgetAssignmentTests {
    @Test func explicitPeriodAndSourcePrepareExactReceivedCashWithoutMovement() throws {
        let fixture = try NativeEntryFixture()
        let cash = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let basis = try CalculationReadBasis(
            spaceID: fixture.space, principal: .init(), storeID: UUID(), storeGeneration: cash.generation,
            accessRevision: .init(spaceID: fixture.space, generation: .initial))
        let read = try FinancialEngineRead(ledger: cash, basis: basis)
        var owner = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 13))
        owner.name = "Food"; owner.category = .named("Groceries"); owner.currency = .eur; owner.cycle = .weeks(1)
        let saved = try NativeCashBudgetPreparation.prepare(
            owner, read: read, deviceID: fixture.device, at: fixture.instant)
        let book = try cash.applying(saved.command, at: fixture.instant).book
        let currentBasis = try CalculationReadBasis(
            spaceID: fixture.space, principal: basis.principal, storeID: basis.storeID,
            storeGeneration: book.generation,
            accessRevision: basis.accessRevision)
        let current = try FinancialEngineRead(ledger: book, basis: currentBasis)
        var input = NativeCashBudgetAssignmentInput(
            budget: saved.source, period: saved.source.plan.periods[1], cutoff: fixture.day, timeZoneIdentifier: "UTC")
        #expect(input.source == nil)
        input.source = .pool
        let prepared = try NativeCashBudgetAssignmentPreparation.prepare(
            input, amount: Money("100", currency: .eur), read: current, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.review.allocation.period == input.period.definition.dates)
        #expect(prepared.review.allocation.target == input.budget.plan.fundingTarget)
        #expect(prepared.review.allocation.assignment.source == .pool)
        #expect(prepared.review.basis == current.basis)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.planning.allocations == [prepared.review.allocation])
        #expect(accepted.events == cash.events)
        #expect(accepted.openings == cash.openings)
        input.source = nil
        #expect(throws: DomainValidationError.missingReference("funding source")) {
            try NativeCashBudgetAssignmentPreparation.prepare(
                input, amount: Money("100", currency: .eur), read: current, deviceID: fixture.device,
                at: fixture.instant)
        }
    }
}
