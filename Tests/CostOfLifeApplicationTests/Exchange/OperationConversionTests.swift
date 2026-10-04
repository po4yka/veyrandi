import CostOfLifeApplication
import CostOfLifeCore
import Testing

@Suite("Operation conversion")
struct OperationConversionTests {
    @Test("Offline manual conversion returns the amount and accepted basis")
    func manualConversion() throws {
        let day = try FinancialDate(year: 2027, month: 1, day: 2)
        let result = try OperationConversion.manual(Money("100", currency: .usd), to: .gel, rate: "2.71", date: day)
        #expect(result.money == (try Money("271", currency: .gel)))
        let basis = try #require(result.exchangeRate)
        #expect(basis.provenance.manualOverride)
        #expect(basis.provenance.date == day)
        #expect(basis.pair == CurrencyPair(source: .usd, destination: .gel))
        #expect(try OperationConversion.preview(Money("100", currency: .usd), using: basis) == result)
    }
}

extension OperationConversionTests {
    @Test("Destination precision uses half-even rounding for signed movements")
    func destinationRounding() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        let yen = try Currency(code: "JPY", minorUnits: 0)
        for (source, expected) in [("1", "2"), ("3", "8"), ("-1", "-2"), ("-3", "-8")] {
            let result = try OperationConversion.manual(Money(source, currency: .usd), to: yen, rate: "2.5", date: day)
            #expect(result.money == (try Money(expected, currency: yen)))
            #expect(result.quantization.wasRounded)
            #expect(result.quantization.policy.scale == 0)
        }
        let dinar = try Currency(code: "KWD", minorUnits: 3)
        let precise = try OperationConversion.manual(Money("10", currency: .usd), to: dinar, rate: "0.30645", date: day)
        #expect(precise.money == (try Money("3.064", currency: dinar)))
    }

    @Test("Invalid source amounts and zero rounded movements are rejected")
    func invalidAmounts() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        for text in ["0", "0.001", "-0.001"] {
            #expect(throws: (any Error).self) {
                try OperationConversion.manual(Money(text, currency: .usd), to: .gel, rate: "2", date: day)
            }
        }
        for text in ["0.01", "-0.01"] {
            #expect(throws: DomainValidationError.invalidValue("zero money movement")) {
                try OperationConversion.manual(Money(text, currency: .usd), to: .eur, rate: "0.1", date: day)
            }
        }
        let basis = try ExchangeRateBasis.manual(pair: .init(source: .usd, destination: .eur), rate: "1", date: day)
        #expect(throws: DomainValidationError.currencyMismatch) {
            try OperationConversion.preview(Money("1", currency: .gel), using: basis)
        }
    }

    @Test("Manual conversion does not change a provider basis or prior preview")
    func independentEvidence() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        let provider = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.1"),
            provenance: .init(source: "Synthetic provider", date: day))
        let amount = try Money("10", currency: .eur)
        let original = try OperationConversion.preview(amount, using: provider)
        let manual = try OperationConversion.manual(amount, to: .usd, rate: "1.2", date: day)
        #expect(original.money == (try Money("11", currency: .usd)))
        #expect(manual.money == (try Money("12", currency: .usd)))
        #expect(original.exchangeRate == provider)
        #expect(!provider.provenance.manualOverride)
        #expect(try OperationConversion.preview(amount, using: provider) == original)
    }
}
