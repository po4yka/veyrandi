import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

struct NativeAmountAxisWholeUnitLabelsTests {
    private func labels(values: [Double], includeZero: Bool, locale: Locale) -> [String] {
        let ticks = NativeChartGeometry.axis(values: values, includeZero: includeZero).ticks
        let format = NativeAmountAxisLabels(ticks: ticks, currency: .eur, locale: locale, notation: .wholeUnits)
        return ticks.map { format($0) }
    }

    @Test func aWholeUnitStepKeepsEveryLabelWhole() {
        #expect(
            labels(values: [1950, 2000], includeZero: false, locale: englishLocale)
                == ["€1,940", "€1,960", "€1,980", "€2,000"])
        #expect(
            labels(values: [2000, 2000], includeZero: false, locale: englishLocale) == ["€1,999", "€2,000", "€2,001"])
        #expect(
            labels(values: [300, -120], includeZero: true, locale: englishLocale)
                == ["\u{2212}€200", "€0", "€200", "€400"])
    }

    @Test func aStepOfTwoAndAHalfGivesEveryLabelTwoDecimals() {
        #expect(
            labels(values: [92, 100], includeZero: false, locale: englishLocale)
                == ["€90.00", "€92.50", "€95.00", "€97.50", "€100.00"])
        #expect(
            labels(values: [100, 107], includeZero: false, locale: englishLocale)
                == ["€100.00", "€102.50", "€105.00", "€107.50"])
    }

    @Test func theZeroLineChangesTheStepAndSoTheDigits() {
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
