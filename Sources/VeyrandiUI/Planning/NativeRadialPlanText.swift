import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeRadialPlanText {
    static func ringAmounts(largest: Double) -> [ExactDecimal] {
        let step = NativeRadialPlanGeometry.ringStep(largest: largest)
        return (1...3).compactMap { ring in
            let halves = (step * Double(ring) * 2).rounded()
            guard halves.isFinite, halves < 1e15 else { return nil }
            let count = Int64(halves)
            return ExactDecimal.ifValid(count.isMultiple(of: 2) ? "\(count / 2)" : "\(count / 2).5")
        }
    }

    static func ringText(_ amount: ExactDecimal, currency: Currency, locale: Locale) -> String {
        let digits = amount.canonicalString.split(separator: ".", omittingEmptySubsequences: false).dropFirst().first
        let scale = digits.map { max(currency.minorUnits, $0.count) } ?? 0
        let style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
            .precision(.fractionLength(scale))
        return amount.decimalValue.formatted(style)
    }

    static func categories(_ names: [String]) -> [String] {
        var seen = Set<String>()
        return names.map { name in
            var label = name
            var count = 1
            while !seen.insert(label).inserted {
                count += 1
                label = "\(name) (\(count))"
            }
            return label
        }
    }
}
