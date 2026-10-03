import CostOfLifeCore
import Testing

struct AssetModelTests {
    @Test func unknownCostAndQuoteStayAbsent() throws {
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let basis = try PositionBasis(quantity: ExactDecimal("2.5"), asOf: date)
        #expect(basis.cost == nil)
        #expect(basis.quantity == (try ExactDecimal("2.5")))
    }

    @Test func ownershipOutsideUnitIntervalIsRejected() throws {
        #expect(throws: DomainValidationError.self) {
            try PositionBasis(
                quantity: .one, ownership: ExactDecimal("1.1"), asOf: FinancialDate(year: 2026, month: 10, day: 3))
        }
    }
}
