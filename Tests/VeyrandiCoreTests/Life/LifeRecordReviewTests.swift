import Testing
import VeyrandiCore

@Suite struct LifeRecordReviewTests {
    // F480
    @Test(arguments: [("0", true), ("1", true), ("10", false), ("1.01", false), ("-0.1", false)])
    func manualTaxRateIsAFraction(_ rate: String, _ valid: Bool) throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let make = {
            try ManualTaxRule(
                metadata: metadata, name: "User scenario", effective: FinancialDateRange(start: day, end: day),
                method: .rate(ExactDecimal(rate)))
        }
        if valid {
            _ = try make()
        } else {
            #expect(throws: DomainValidationError.outOfRange("fraction")) { try make() }
        }
    }

    @Test(arguments: [("0", true), ("1", true), ("10", false), ("1.01", false), ("-0.1", false)])
    func shoppingTaxRateIsAFraction(_ rate: String, _ valid: Bool) throws {
        let make = {
            try ShoppingPricing(quantity: ExactDecimal("1"), unitName: "pcs", userTaxRate: ExactDecimal(rate))
        }
        if valid {
            _ = try make()
        } else {
            #expect(throws: DomainValidationError.outOfRange("fraction")) { try make() }
        }
    }
}
