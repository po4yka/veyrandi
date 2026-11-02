import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

/// The gridline labels of an amount axis. Every label is the exact tick in the compact notation of the locale: a
/// step of 500 gives 5K, 5.5K, 6K, and 6.5K, a step of 250 needs two fraction digits, and a set that would need
/// more than two digits in the compact unit uses whole units. The Russian labels hold the no-break space that
/// ICU puts before the unit and before the currency sign. A negative tick takes the minus sign.
struct NativeAmountAxisLabelsTests {
    struct Row: CustomTestStringConvertible, Sendable {
        let name: String
        let ticks: [Double]
        let english: [String]
        let russian: [String]
        var testDescription: String { name }
    }

    static let rows: [Row] = [
        Row(
            name: "A step of 500 shows the half thousands",
            ticks: [5000, 5500, 6000, 6500],
            english: ["€5K", "€5.5K", "€6K", "€6.5K"],
            russian: ["5\u{A0}тыс.\u{A0}€", "5,5\u{A0}тыс.\u{A0}€", "6\u{A0}тыс.\u{A0}€", "6,5\u{A0}тыс.\u{A0}€"]),
        Row(
            name: "A step of 2500 from zero",
            ticks: [0, 2500, 5000, 7500],
            english: ["€0", "€2.5K", "€5K", "€7.5K"],
            russian: ["0\u{A0}€", "2,5\u{A0}тыс.\u{A0}€", "5\u{A0}тыс.\u{A0}€", "7,5\u{A0}тыс.\u{A0}€"]),
        Row(
            name: "A step of 2500 above 100 thousand",
            ticks: [100_000, 102_500, 105_000],
            english: ["€100K", "€102.5K", "€105K"],
            russian: ["100\u{A0}тыс.\u{A0}€", "102,5\u{A0}тыс.\u{A0}€", "105\u{A0}тыс.\u{A0}€"]),
        Row(
            name: "A step of 250 needs two fraction digits",
            ticks: [1000, 1250, 1500, 1750],
            english: ["€1K", "€1.25K", "€1.5K", "€1.75K"],
            russian: ["1\u{A0}тыс.\u{A0}€", "1,25\u{A0}тыс.\u{A0}€", "1,5\u{A0}тыс.\u{A0}€", "1,75\u{A0}тыс.\u{A0}€"]),
        Row(
            name: "Negative ticks take the minus sign",
            ticks: [-1500, -1000, -500, 0],
            english: ["\u{2212}€1.5K", "\u{2212}€1K", "\u{2212}€500", "€0"],
            russian: ["\u{2212}1,5\u{A0}тыс.\u{A0}€", "\u{2212}1\u{A0}тыс.\u{A0}€", "\u{2212}500\u{A0}€", "0\u{A0}€"]),
        Row(
            name: "A step of 25 above a thousand uses whole units",
            ticks: [1000, 1025, 1050],
            english: ["€1,000", "€1,025", "€1,050"],
            russian: ["1\u{A0}000\u{A0}€", "1\u{A0}025\u{A0}€", "1\u{A0}050\u{A0}€"]),
        Row(
            name: "The even thousands of the net worth axis",
            ticks: [6000, 8000, 10000, 12000],
            english: ["€6K", "€8K", "€10K", "€12K"],
            russian: ["6\u{A0}тыс.\u{A0}€", "8\u{A0}тыс.\u{A0}€", "10\u{A0}тыс.\u{A0}€", "12\u{A0}тыс.\u{A0}€"]),
        Row(
            name: "Millions",
            ticks: [1_000_000, 1_500_000, 2_000_000],
            english: ["€1M", "€1.5M", "€2M"],
            russian: ["1\u{A0}млн\u{A0}€", "1,5\u{A0}млн\u{A0}€", "2\u{A0}млн\u{A0}€"]),
        Row(
            name: "Small amounts keep their half units",
            ticks: [2.5, 5, 7.5],
            english: ["€2.5", "€5", "€7.5"],
            russian: ["2,5\u{A0}€", "5\u{A0}€", "7,5\u{A0}€"]),
    ]

    private func labels(_ ticks: [Double], locale: Locale) -> [String] {
        let format = NativeAmountAxisLabels(ticks: ticks, currency: .eur, locale: locale)
        return ticks.map { format($0) }
    }

    @Test("A tick set shows exact labels in English", arguments: rows)
    func englishLabelsAreExact(row: Row) {
        #expect(labels(row.ticks, locale: englishLocale) == row.english)
    }

    @Test("A tick set shows exact labels in Russian", arguments: rows)
    func russianLabelsAreExact(row: Row) {
        #expect(labels(row.ticks, locale: russianLocale) == row.russian)
    }

    @Test("No two ticks of a set share a label", arguments: rows)
    func labelsAreDistinct(row: Row) {
        for locale in [englishLocale, russianLocale] {
            let shown = labels(row.ticks, locale: locale)
            #expect(Set(shown).count == shown.count)
        }
    }

    @Test func theTicksOfAnAxisThatSpansAboutNineHundredAreDistinctHalfThousands() {
        // The span 5400...6300 is 900, so the step is 500 and the ticks are 5000, 5500, 6000, and 6500.
        let axis = NativeChartGeometry.axis(values: [5400, 5700, 6300])
        #expect(axis.ticks == [5000, 5500, 6000, 6500])
        #expect(labels(axis.ticks, locale: englishLocale) == ["€5K", "€5.5K", "€6K", "€6.5K"])
    }
}
