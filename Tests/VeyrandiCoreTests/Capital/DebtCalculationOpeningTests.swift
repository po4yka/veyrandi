import Foundation
import Testing
import VeyrandiCore

extension DebtCalculationTests {
    @Test func debtOpenedAfterTheCutoffReturnsANotYetOpenGap() throws {
        let fixture = try DebtFixture()
        let input = try fixture.input(opened: 10, policy: DebtCalculationPolicy(accrual: .interestFree))
        let result = try fixture.evaluate(input, cutoff: 5)
        #expect(result.value == nil)
        #expect(result.gaps == ["debt not yet open: \(fixture.debt.id.rawValue.uuidString)"])
    }

    @Test func portfolioKeepsOtherDebtsWhenOneOpensAfterTheCutoff() throws {
        let open = try DebtFixture(principal: "100")
        let later = try DebtFixture(principal: "50", space: open.metadata.spaceID)
        let policy = DebtCalculationPolicy(accrual: .interestFree)
        let inputs = try [open.input(policy: policy), later.input(opened: 10, policy: policy)]
        let context = try open.context(cutoff: open.day(5))
        let result = try DebtEngine.evaluatePortfolio(inputs, context: context, currentBasis: context.basis)
        #expect(result.value?[open.reference]?.principal.value == (try exact("100")))
        #expect(result.value?[later.reference] == nil)
        #expect(result.gaps == ["debt not yet open: \(later.debt.id.rawValue.uuidString)"])
    }

    @Test func elapsedDayHorizonStillFails() throws {
        let fixture = try DebtFixture()
        let input = try fixture.input(policy: DebtCalculationPolicy(accrual: .interestFree))
        #expect(throws: DomainValidationError.outOfRange("debt horizon")) {
            try fixture.evaluate(input, cutoff: 36601)
        }
        #expect(try fixture.evaluate(input, cutoff: 36600).value != nil)
    }
}
