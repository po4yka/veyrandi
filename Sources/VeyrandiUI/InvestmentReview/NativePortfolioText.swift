#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativePortfolioText {
        static func percent(_ fraction: ExactDecimal, locale: Locale) -> String {
            (fraction.decimalValue * 100).formatted(.number.locale(locale).precision(.fractionLength(0...4))) + "%"
        }
        static func percent(_ fraction: ExactRational, locale: Locale) -> String {
            guard let value = NativePercentFraction.roundedPercent(fraction) else { return "—" }
            return value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...1))) + "%"
        }
    }
#endif
