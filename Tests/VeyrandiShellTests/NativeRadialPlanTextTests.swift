import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

/// The texts around the radial plan: the exact ring amounts and their format, and the unique category names of the
/// audio graph.
struct NativeRadialPlanTextTests {
    @Test(
        "The ring amounts are exact decimals of the ring step",
        arguments: [
            // 36.89 / 3 = 12.3 rounds up to the step 20.
            (36.89, ["20", "40", "60"]),
            // 7 / 3 = 2.33 rounds up to the step 2.5, so the rings are 2.5, 5, and 7.5.
            (7.0, ["2.5", "5", "7.5"]),
            // 286.92 / 3 = 95.6 rounds up to 100.
            (286.92, ["100", "200", "300"]),
            // 150.37 / 3 = 50.12 is above 50, so it rounds up to the step 100.
            (150.37, ["100", "200", "300"]),
            // 60 / 3 = 20 is a step already, so the outer ring is exactly 60.
            (60.0, ["20", "40", "60"]),
            // Nothing planned keeps a whole-unit step.
            (0.0, ["1", "2", "3"]),
            // 14 / 3 = 4.67 rounds up to 5, so the rings are 5, 10, and 15.
            (14.0, ["5", "10", "15"]),
            // 80 / 3 = 26.7 rounds up to 50 (25 is below 26.7), so the rings are 50, 100, and 150.
            (80.0, ["50", "100", "150"]),
            // 70 / 3 = 23.3 rounds up to 25, so the rings are 25, 50, and 75.
            (70.0, ["25", "50", "75"]),
        ])
    func ringAmountsAreExact(largest: Double, expected: [String]) throws {
        let amounts = NativeRadialPlanText.ringAmounts(largest: largest)
        #expect(amounts == (try expected.map { try ExactDecimal($0) }))
    }

    @Test func aHugePlanDrawsNoRingAmountsInsteadOfAnInexactOne() {
        #expect(NativeRadialPlanText.ringAmounts(largest: 1e20).isEmpty)
    }

    @Test(
        "A ring amount keeps a fraction only when it has one",
        arguments: [("2.5", "€2.50"), ("5", "€5"), ("7.5", "€7.50"), ("100", "€100"), ("1250", "€1,250")])
    func ringTextTrimsAWholeFraction(amount: String, expected: String) throws {
        let text = NativeRadialPlanText.ringText(try ExactDecimal(amount), currency: .eur, locale: englishLocale)
        #expect(text == expected)
    }

    @Test func aRingAmountOfACurrencyWithoutMinorUnitsStillShowsItsFraction() throws {
        let yen = try Currency(code: "JPY")
        let text = NativeRadialPlanText.ringText(try ExactDecimal("2.5"), currency: yen, locale: englishLocale)
        #expect(text == "¥2.5")
    }

    @Test func aRussianRingAmountUsesTheDecimalCommaOfTheLanguage() throws {
        let text = NativeRadialPlanText.ringText(try ExactDecimal("7.5"), currency: .eur, locale: russianLocale)
        #expect(text.contains("7,50"))
        #expect(text.contains("€"))
    }

    @Test func repeatedSubscriptionNamesGetUniqueCategories() {
        let names = ["Netflix", "Music", "Netflix", "Netflix"]
        #expect(NativeRadialPlanText.categories(names) == ["Netflix", "Music", "Netflix (2)", "Netflix (3)"])
        // Unique names stay as they are.
        #expect(NativeRadialPlanText.categories(["Cloud", "Music"]) == ["Cloud", "Music"])
        // A name that looks like a suffix still ends up unique.
        let tricky = NativeRadialPlanText.categories(["A", "A", "A (2)"])
        #expect(Set(tricky).count == 3)
        #expect(tricky.first == "A")
        #expect(NativeRadialPlanText.categories([]).isEmpty)
    }
}
