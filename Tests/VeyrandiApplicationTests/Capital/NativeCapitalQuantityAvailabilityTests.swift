import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCapitalQuantityAvailabilityTests {
    private let huge = "99999999999999999999999999999999999999"

    private func euros(_ text: String) throws -> ExactQuantity {
        MoneyCalculations.quantity(try Money(text, currency: .eur))
    }

    private func third() throws -> ExactQuantity {
        ExactQuantity(
            value: try ExactRational(numerator: .one, denominator: ExactDecimal(integer: 3)), unit: .money(.eur))
    }

    private func hugeWithFraction(unit: NumericUnit) throws -> ExactQuantity {
        let whole = ExactRational(try ExactDecimal(huge))
        let part = try ExactRational(numerator: .one, denominator: ExactDecimal(integer: 3))
        return ExactQuantity(value: try whole.adding(part), unit: unit)
    }

    @Test func quantizedMoneyRoundsToTheCurrencyScale() throws {
        #expect(try #require(third().quantizedMoney).money == (try Money("0.33", currency: .eur)))
        #expect(try #require(euros("12.5").quantizedMoney).money == (try Money("12.50", currency: .eur)))
    }

    @Test func quantizedMoneyIsNilForOtherUnitsAndOverflow() throws {
        let scalar = ExactQuantity(value: ExactRational(.one), unit: .scalar)
        #expect(scalar.quantizedMoney == nil)
        #expect(try hugeWithFraction(unit: .money(.eur)).quantizedMoney == nil)
    }

    @Test func finiteQuantizedMoneyKeepsAnExactAmount() throws {
        #expect(try #require(euros("12.34").finiteQuantizedMoney).money == (try Money("12.34", currency: .eur)))
    }

    @Test func finiteQuantizedMoneyIsNilForOtherUnitsAndRepeatingFractions() throws {
        let scalar = ExactQuantity(value: ExactRational(.one), unit: .scalar)
        #expect(scalar.finiteQuantizedMoney == nil)
        #expect(try third().finiteQuantizedMoney == nil)
    }

    @Test(arguments: [("12.5", "0.125"), ("0", "0"), ("-100", "-1")])
    func percentBecomesAFraction(percent: String, fraction: String) throws {
        let value = try #require(NativePercentFraction.value(percent: try ExactDecimal(percent)))
        #expect(value == (try ExactDecimal(fraction)))
    }

    @Test func roundedPercentUsesOneFractionDigit() throws {
        let rational = try ExactRational(numerator: ExactDecimal("1"), denominator: ExactDecimal("3"))
        #expect(NativePercentFraction.roundedPercent(rational) == (try ExactDecimal("33.3")))
    }

    @Test func roundedPercentIsNilWhenTheResultOverflows() throws {
        let rational = try hugeWithFraction(unit: .scalar).value
        #expect(NativePercentFraction.roundedPercent(rational) == nil)
    }

    @Test(arguments: [("12", "0.12"), ("0", "0"), ("7,5", "0.075")])
    func debtRateInputReadsPercent(text: String, expected: String) throws {
        #expect(NativeDebtRateInput.value(text, localeIdentifier: "ru_RU") == (try ExactDecimal(expected)))
    }

    @Test(arguments: ["", "abc", "-5", "1.2.3"])
    func debtRateInputIsNilForInvalidText(text: String) {
        #expect(NativeDebtRateInput.value(text, localeIdentifier: "en_US") == nil)
    }

    @Test func entryRateInputParsesPositiveRates() throws {
        #expect(NativeEntryRateInput.value("1.25", locale: .init(identifier: "en_US")) == (try ExactDecimal("1.25")))
        #expect(NativeEntryRateInput.value(" 2,5 ", locale: .init(identifier: "ru_RU")) == (try ExactDecimal("2.5")))
    }

    @Test(arguments: ["", "0", "x", "1.2.3", "-1"])
    func entryRateInputIsNilForOtherText(text: String) {
        #expect(NativeEntryRateInput.value(text, locale: .init(identifier: "en_US")) == nil)
    }
}
