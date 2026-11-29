import Testing
import VeyrandiCore

struct ReportFlowInterestTests {
    private func flow(_ amounts: [String]) throws -> ReportFlow {
        let base = try FinancialEngineFixture()
        let component = try EventComponent(
            metadata: base.metadata, purpose: .interest, amount: Money("10", currency: .usd))
        let movements = try amounts.map {
            try AccountMovement(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                unit: base.unit, amount: Money($0, currency: .usd))
        }
        return try ReportFlow.kind(component: component, movements: movements)
    }

    @Test func interestReceivedIsIncome() throws {
        let result = try flow(["10"])
        #expect(result.income && !result.expense && !result.refund)
    }

    @Test func interestPaidIsExpense() throws {
        let result = try flow(["-10"])
        #expect(!result.income && result.expense && !result.refund)
    }

    @Test func interestWithOpposingMovementsIsRejected() throws {
        #expect(throws: DomainValidationError.invalidValue("mixed interest direction")) { try flow(["10", "-10"]) }
    }
}
