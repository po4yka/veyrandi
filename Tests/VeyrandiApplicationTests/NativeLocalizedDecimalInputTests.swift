import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalizedDecimalInputTests {
    @Test(arguments: [
        ("en_US", "1,234.567890", "1234.56789"), ("ru_RU", "1 234,567890", "1234.56789"),
        ("ru_RU", "−1\u{202F}234,567890", "-1234.56789"), ("en_US", "0.00001", "0.00001"),
    ])
    func quantityAndUnitPriceRetainTheirDeclaredExactScale(locale: String, text: String, canonical: String) throws {
        let value = try NativeLocalizedDecimalInput.parse(text, maximumFractionDigits: 6, localeIdentifier: locale)
        #expect(value == (try ExactDecimal(canonical)))
    }
    @Test func maximumScaleAndSignificantDigitsAreBoundedByExactDecimal() throws {
        let value = try NativeLocalizedDecimalInput.parse(
            "0." + String(repeating: "1", count: 38), maximumFractionDigits: 38, localeIdentifier: "en_US")
        #expect(value == (try ExactDecimal("0." + String(repeating: "1", count: 38))))
        for (text, scale) in [("1.001", 2), ("1", -1), ("1", 129), (String(repeating: "9", count: 39), 0)] {
            #expect(throws: DomainValidationError.self) {
                try NativeLocalizedDecimalInput.parse(text, maximumFractionDigits: scale, localeIdentifier: "en_US")
            }
        }
    }
    @Test(arguments: ["", "1.", "+12.00", "1e3", "１２", "12,34.56", "1.234,56", "1 234.56"])
    func malformedAndIncompleteInputNeverChangesMagnitude(_ text: String) {
        #expect(throws: DomainValidationError.self) {
            try NativeLocalizedDecimalInput.parse(text, maximumFractionDigits: 8, localeIdentifier: "en_US")
        }
    }
    @Test func russianInputUsesItsActualSeparators() {
        for text in ["1234.56", "1,234.56", "12 34,56", "1,"] {
            #expect(throws: DomainValidationError.self) {
                try NativeLocalizedDecimalInput.parse(text, maximumFractionDigits: 8, localeIdentifier: "ru_RU")
            }
        }
    }
    @Test func smallestSupportedOriginalPriceRetains128FractionPlacesAndRejects129() throws {
        let canonical = "0." + String(repeating: "0", count: 127) + "1"
        let value = try NativeLocalizedDecimalInput.parse(
            canonical, maximumFractionDigits: 128, localeIdentifier: "en_US")
        #expect(value == (try ExactDecimal(canonical)))
        #expect(throws: DomainValidationError.self) {
            try NativeLocalizedDecimalInput.parse(
                "0." + String(repeating: "0", count: 128) + "1", maximumFractionDigits: 128, localeIdentifier: "en_US")
        }
        #expect(throws: DomainValidationError.self) {
            try NativeLocalizedDecimalInput.parse("1", maximumFractionDigits: 129, localeIdentifier: "en_US")
        }
    }

}
