import Foundation
import Testing
import VeyrandiCore

extension DebtCalculationTests {
    @Test func trashedDebtWithABrokenActualLinkDoesNotFailThePortfolio() throws {
        let active = try DebtFixture(principal: "100")
        let trashed = try DebtFixture(principal: "50", state: .trashedNow, space: active.metadata.spaceID)
        let policy = DebtCalculationPolicy(accrual: .interestFree)
        // The payment links to an event that is not among the input events.
        let orphan = try trashed.payment(principal: "50", on: 2)
        let broken = try trashed.input(settlements: [orphan.settlement], events: [], policy: policy)
        let context = try active.context(cutoff: active.day(5))
        let result = try DebtEngine.evaluatePortfolio(
            [active.input(policy: policy), broken], context: context, currentBasis: context.basis)
        #expect(result.value?[active.reference]?.principal.value == (try exact("100")))
        #expect(result.value?[trashed.reference] == nil)
        #expect(result.gaps == ["inactive debt: \(trashed.debt.id.rawValue.uuidString)"])
    }

    @Test func eachInactiveDebtKeepsItsOwnGap() throws {
        let first = try DebtFixture(state: .trashedNow)
        let second = try DebtFixture(state: .trashedNow, space: first.metadata.spaceID)
        let policy = DebtCalculationPolicy(accrual: .interestFree)
        let context = try first.context(cutoff: first.day(5))
        let result = try DebtEngine.evaluatePortfolio(
            [first.input(policy: policy), second.input(policy: policy)], context: context, currentBasis: context.basis)
        #expect(
            Set(result.gaps) == [
                "inactive debt: \(first.debt.id.rawValue.uuidString)",
                "inactive debt: \(second.debt.id.rawValue.uuidString)",
            ])
        #expect(result.gaps.count == 2)
    }

    @Test func inactiveDebtStillFailsScopeChecks() throws {
        let trashed = try DebtFixture(state: .trashedNow)
        let otherSpace = SpaceID()
        let foreignTerm = try DebtTerms(
            metadata: RecordMetadata(spaceID: otherSpace),
            debt: ScopedReference(spaceID: otherSpace, id: trashed.debt.id),
            effective: FinancialDateRange(start: trashed.day(0), end: trashed.day(10)), annualRate: ExactDecimal("0.1"))
        let input = try trashed.input(terms: [foreignTerm])
        #expect(throws: DomainValidationError.scopeMismatch) { try trashed.evaluate(input, cutoff: 5) }
    }
}
