import Foundation
import Testing
import VeyrandiCore

struct DebtPayoffValidationTests {
    private func evaluate(
        _ fixture: DebtFixture, fees: [Int: String] = [:], dates: [Int] = [2, 4], budgets: [Int] = [2, 4],
        cutoff: Int = 0
    ) throws -> FinancialCalculationResult<DebtPayoffOutcome> {
        let input = try fixture.input(policy: DebtCalculationPolicy(accrual: .interestFree))
        let feesByDate = try Dictionary(
            uniqueKeysWithValues: fees.map { (try fixture.day($0.key), try Money($0.value, currency: .usd)) })
        let loan = try DebtPayoffLoan(input: input, minimum: Money("0", currency: .usd), feesByDate: feesByDate)
        let zero = try Money("0", currency: .usd)
        let request = try DebtPayoffRequest(
            loans: [loan], dates: dates.map { try fixture.day($0) },
            budgets: Dictionary(uniqueKeysWithValues: budgets.map { (try fixture.day($0), zero) }))
        let context = try fixture.context(cutoff: fixture.day(cutoff))
        return try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
    }

    @Test func feeOnOrBeforeTheCutoffThrows() throws {
        let fixture = try DebtFixture(principal: "100")
        #expect(throws: DomainValidationError.self) { try evaluate(fixture, fees: [1: "5"], cutoff: 1) }
        #expect(throws: DomainValidationError.self) { try evaluate(fixture, fees: [0: "5"], cutoff: 1) }
    }

    @Test func feeAfterTheLastRequestDateThrows() throws {
        let fixture = try DebtFixture(principal: "100")
        #expect(throws: DomainValidationError.self) { try evaluate(fixture, fees: [5: "5"]) }
    }

    @Test func budgetOutsideTheRequestDatesThrows() throws {
        let fixture = try DebtFixture(principal: "100")
        #expect(throws: DomainValidationError.self) { try evaluate(fixture, budgets: [2, 3, 4]) }
    }

    @Test func feeInsideTheWindowAndBudgetsOnRequestDatesStayValid() throws {
        let fixture = try DebtFixture(principal: "100")
        let result = try evaluate(fixture, fees: [3: "5", 4: "1"])
        #expect(result.value?.remaining[fixture.reference] == (try Money("106", currency: .usd)))
    }

    @Test func trashedLoanThrowsAnErrorThatNamesTheDebt() throws {
        let fixture = try DebtFixture(principal: "100", state: .trashedNow)
        let error = try #require(throws: DomainValidationError.self) { try evaluate(fixture) }
        guard case .invalidValue(let message) = error else {
            Issue.record("expected invalidValue, got \(error)")
            return
        }
        #expect(message.contains(fixture.debt.id.rawValue.uuidString))
    }

    @Test func loanOpenedAfterTheCutoffThrowsAnErrorThatNamesTheDebt() throws {
        let fixture = try DebtFixture(principal: "100")
        let input = try fixture.input(opened: 3, policy: DebtCalculationPolicy(accrual: .interestFree))
        let loan = try DebtPayoffLoan(input: input, minimum: Money("0", currency: .usd))
        let zero = try Money("0", currency: .usd)
        let date = try fixture.day(5)
        let request = DebtPayoffRequest(loans: [loan], dates: [date], budgets: [date: zero])
        let context = try fixture.context(cutoff: fixture.day(1))
        let error = try #require(throws: DomainValidationError.self) {
            try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        }
        guard case .invalidValue(let message) = error else {
            Issue.record("expected invalidValue, got \(error)")
            return
        }
        #expect(message.contains(fixture.debt.id.rawValue.uuidString))
    }
}
