import Foundation
import VeyrandiCore

/// The texts around the radial plan that do not need a view: the ring amounts, and the category names of the audio
/// graph. A shown amount comes from an exact decimal, never from the `Double` that places a ring.
enum NativeRadialPlanText {
    /// The exact amounts of the three rings, the inner ring first. The ring step is 1, 2, 2.5, or 5 times a power
    /// of ten and at least 1, so every ring amount is a multiple of one half and the halves below hold it exactly.
    /// A plan too large for that has no ring amounts instead of an inexact one.
    static func ringAmounts(largest: Double) -> [ExactDecimal] {
        let step = NativeRadialPlanGeometry.ringStep(largest: largest)
        return (1...3).compactMap { ring in
            let halves = (step * Double(ring) * 2).rounded()
            guard halves.isFinite, halves < 1e15 else { return nil }
            let count = Int64(halves)
            return try? ExactDecimal(count.isMultiple(of: 2) ? "\(count / 2)" : "\(count / 2).5")
        }
    }

    /// A ring amount in the currency format of the locale. A whole amount shows no fraction, so the scale stays
    /// light; an amount with a fraction keeps the minor units of the currency, or its own digits when there are
    /// more.
    static func ringText(_ amount: ExactDecimal, currency: Currency, locale: Locale) -> String {
        let digits = amount.canonicalString.split(separator: ".", omittingEmptySubsequences: false).dropFirst().first
        let scale = digits.map { max(currency.minorUnits, $0.count) } ?? 0
        let style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
            .precision(.fractionLength(scale))
        return amount.decimalValue.formatted(style)
    }

    /// Category names that differ from each other. A name that repeats takes its number of occurrence, so two
    /// subscriptions with one name stay two categories in the audio graph.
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
