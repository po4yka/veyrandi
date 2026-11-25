import Foundation
import VeyrandiCore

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
    private static let compactUnits: [Decimal] = [1000, 1_000_000, 1_000_000_000, 1_000_000_000_000]

    private static func exact(_ tick: Double) -> Decimal {
        tick.isFinite ? Decimal(tick).rounded(scale: 2) : 0
    }

    private static func compactDigits(_ value: Decimal) -> Int {
        let unit = compactUnits.last { abs(value) >= $0 } ?? 1
        return digits(value / unit)
    }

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
