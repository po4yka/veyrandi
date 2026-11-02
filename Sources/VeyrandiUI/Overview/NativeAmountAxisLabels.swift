import Foundation
import VeyrandiCore

/// The gridline labels of one amount axis in one currency (DESIGN.md section 5, the trend-line rule). The ticks
/// are the even steps of `NativeChartGeometry.axis`, so each is a decimal of at most two fraction digits and the
/// label comes from that exact decimal, not from the plotted `Double`. A negative sign is the minus sign.
///
/// The compact notation, for the net worth history, uses the compact notation of the locale (5.5K, 5,5 тыс.) with
/// exactly the fraction digits that the tick set needs, so no label is rounded and no two ticks share a label. A set
/// that would need more than two digits in the compact unit, such as 1025, uses whole units without the compact
/// notation. The whole-unit notation, for the balance history (the mockup `recAcctHistoryTick`), writes whole units
/// of the currency, with the currency sign in the order of the locale; one axis keeps one precision, so every label
/// has no decimals when every tick is a whole unit and two decimals otherwise (the step 2.5 of a plot that is less
/// than about ten units tall).
struct NativeAmountAxisLabels {
    enum Notation: Sendable {
        case compact
        case wholeUnits
    }

    private let style: Decimal.FormatStyle.Currency

    init(ticks: [Double], currency: Currency, locale: Locale, notation: Notation = .compact) {
        let values = ticks.map(Self.exact)
        let base = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
        switch notation {
        case .compact:
            let compactDigits = values.map(Self.compactDigits).max() ?? 0
            if compactDigits <= Self.maximumCompactDigits {
                style = base.notation(.compactName).precision(.fractionLength(0...compactDigits))
            } else {
                style = base.precision(.fractionLength(0...(values.map(Self.digits).max() ?? 0)))
            }
        case .wholeUnits:
            style = base.precision(.fractionLength(values.allSatisfy { Self.digits($0) == 0 } ? 0 : 2))
        }
    }

    func callAsFunction(_ tick: Double) -> String {
        Self.exact(tick).formatted(style).replacingOccurrences(of: "-", with: "\u{2212}")
    }

    private static let maximumCompactDigits = 2
    /// The compact units of the notation: thousand, million, billion, and trillion.
    private static let compactUnits: [Decimal] = [1000, 1_000_000, 1_000_000_000, 1_000_000_000_000]

    private static func exact(_ tick: Double) -> Decimal {
        tick.isFinite ? Decimal(tick).rounded(scale: 2) : 0
    }

    /// The fraction digits that the value needs in the compact unit that the notation picks for its size.
    private static func compactDigits(_ value: Decimal) -> Int {
        let unit = compactUnits.last { abs(value) >= $0 } ?? 1
        return digits(value / unit)
    }

    /// The fraction digits that show the value exactly, at most six.
    private static func digits(_ value: Decimal) -> Int {
        (0...6).first { value.rounded(scale: $0) == value } ?? 6
    }
}

extension Decimal {
    fileprivate func rounded(scale: Int) -> Decimal {
        var source = self
        var result = Decimal()
        NSDecimalRound(&result, &source, scale, .plain)
        return result
    }
}
