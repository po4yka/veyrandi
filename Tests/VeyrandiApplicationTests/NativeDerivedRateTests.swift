import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeDerivedRateTests {
    @Test(arguments: [
        ("100", "EUR", "16234", "JPY", "162.34"),
        ("16234", "JPY", "100", "EUR", "0.006159911297"),
        ("100", "EUR", "32.157", "KWD", "0.32157"),
        ("0.001", "KWD", "1", "JPY", "1000"),
        ("3", "JPY", "0.010", "KWD", "0.003333333333"),
        ("0.01", "EUR", "1000000000000000000", "JPY", "100000000000000000000"),
        ("0.03", "EUR", "1000000000000000000", "JPY", "33333333333333333333.333333333333"),
    ])
    func theRateGivesTheReceivedAmountAgain(
        sent: String, source: String, received: String, destination: String, expected: String
    ) throws {
        let amount = try Money(sent, currency: Currency(code: source))
        let result = try Money(received, currency: Currency(code: destination))
        let date = try FinancialDate(year: 2026, month: 9, day: 24)
        let rate = try #require(try NativeDerivedRate.basis(from: amount, to: result, on: date, source: "Test"))
        #expect(try MoneyCalculations.converted(amount, using: rate).money == result)
        #expect(rate.rate.canonicalString == expected)
    }

    @Test(arguments: ["0", "-1"]) func anAmountThatIsNotPositiveHasNoRate(received: String) throws {
        let amount = try Money("35", currency: .eur)
        let result = try Money(received, currency: .gel)
        let date = try FinancialDate(year: 2026, month: 9, day: 24)
        #expect(throws: (any Error).self) {
            try NativeDerivedRate.basis(from: amount, to: result, on: date, source: "Test")
        }
    }
}
