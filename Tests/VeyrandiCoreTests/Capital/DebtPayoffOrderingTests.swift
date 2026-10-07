import Testing
import VeyrandiCore

extension DebtPayoffCalculationTests {
    @Test func avalancheIgnoresTheNominalRateOfAnInterestFreeLoan() throws {
        let free = try DebtFixture(principal: "100")
        let bearing = try DebtFixture(principal: "100", space: free.metadata.spaceID)
        let freeInput = try free.input(
            terms: [free.terms("0.30", from: 0, to: 1)], policy: DebtCalculationPolicy(accrual: .interestFree))
        let bearingInput = try bearing.input(terms: [bearing.terms("0.10", from: 0, to: 1)])
        let zero = try Money("0", currency: .usd)
        let date = try free.day(1)
        let request = try DebtPayoffRequest(
            loans: [
                DebtPayoffLoan(input: freeInput, minimum: zero), DebtPayoffLoan(input: bearingInput, minimum: zero),
            ], dates: [date], budgets: [date: Money("50", currency: .usd)])
        let context = try free.context(cutoff: free.day(0))
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        // The extra 50 pays the 0.10 loan: one day of interest 0.027, then principal. The free loan is untouched.
        #expect(result.value?.remaining[bearing.reference] == (try Money("50.03", currency: .usd)))
        #expect(result.value?.remaining[free.reference] == (try Money("100", currency: .usd)))
    }
}
