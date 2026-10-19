import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

/// The whole-unit labels of an amount axis, as the balance history draws them (the mockup `recAcctHistoryTick`):
/// whole units of the currency, with the currency sign in the order of the locale and the minus sign U+2212 for a
/// negative value. The gridlines come from the even step of `NativeChartGeometry.axis`; the expected gridlines below
/// are calculated by hand from that rule (a span divided by 3.2, then the next of 1, 2, 2.5, and 5 times a power of
/// ten, at least one whole unit). One axis keeps one precision: no decimals when every gridline is a whole unit,
/// otherwise two decimals on every label.
struct NativeAmountAxisWholeUnitLabelsTests {
    private func labels(values: [Double], includeZero: Bool, locale: Locale) -> [String] {
        let ticks = NativeChartGeometry.axis(values: values, includeZero: includeZero).ticks
        let format = NativeAmountAxisLabels(ticks: ticks, currency: .eur, locale: locale, notation: .wholeUnits)
        return ticks.map { format($0) }
    }

    @Test func aWholeUnitStepKeepsEveryLabelWhole() {
        // 1950 to 2000 is 50 units: 50 / 3.2 = 15.6, so the step is 20 and the gridlines are 1940, 1960, 1980, 2000.
        #expect(
            labels(values: [1950, 2000], includeZero: false, locale: englishLocale)
                == ["€1,940", "€1,960", "€1,980", "€2,000"])
        // A flat series has the gridlines 1999, 2000, and 2001.
        #expect(
            labels(values: [2000, 2000], includeZero: false, locale: englishLocale) == ["€1,999", "€2,000", "€2,001"])
        // The overdrawn plot of 300 to -120 with its zero line: 420 / 3.2 = 131, so the step is 200 and the
        // gridlines are -200, 0, 200, and 400.
        #expect(
            labels(values: [300, -120], includeZero: true, locale: englishLocale)
                == ["\u{2212}€200", "€0", "€200", "€400"])
    }

    @Test func aStepOfTwoAndAHalfGivesEveryLabelTwoDecimals() {
        // 92 to 100 is 8 units: 8 / 3.2 = 2.5, so the step is 2.5 and the gridlines are 90, 92.5, 95, 97.5, 100.
        #expect(
            labels(values: [92, 100], includeZero: false, locale: englishLocale)
                == ["€90.00", "€92.50", "€95.00", "€97.50", "€100.00"])
        // 100 to 107 is 7 units: the step is 2.5 and the gridlines are 100, 102.5, 105, and 107.5.
        #expect(
            labels(values: [100, 107], includeZero: false, locale: englishLocale)
                == ["€100.00", "€102.50", "€105.00", "€107.50"])
    }

    @Test func theZeroLineChangesTheStepAndSoTheDigits() {
        // With zero in the domain, 100 to 107 spans 107 units: 107 / 3.2 = 33, so the step is 50.
        #expect(
            labels(values: [100, 107], includeZero: true, locale: englishLocale) == ["€0", "€50", "€100", "€150"])
    }

    @Test func aNegativeLabelUsesTheMinusSign() {
        for locale in [englishLocale, russianLocale] {
            let negative = labels(values: [300, -120], includeZero: true, locale: locale)[0]
            #expect(negative.contains("\u{2212}"), "\(locale.identifier): \(negative)")
            #expect(!negative.contains("-"), "\(locale.identifier): \(negative)")
            #expect(negative.contains("200") && negative.contains("€"), "\(locale.identifier): \(negative)")
        }
    }

    @Test func theCurrencySignFollowsTheOrderOfTheLocale() {
        let russian = labels(values: [1950, 2000], includeZero: false, locale: russianLocale)
        #expect(russian == ["1\u{A0}940\u{A0}€", "1\u{A0}960\u{A0}€", "1\u{A0}980\u{A0}€", "2\u{A0}000\u{A0}€"])
    }

    @Test func noTwoGridlinesOfAnAxisShareALabel() {
        for values in [[1950.0, 2000], [92, 100], [100, 107], [2000, 2000]] {
            for locale in [englishLocale, russianLocale] {
                let shown = labels(values: values, includeZero: false, locale: locale)
                #expect(Set(shown).count == shown.count, "\(values) \(locale.identifier): \(shown)")
            }
        }
    }
}
