#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativePortfolioText {
        static func percent(_ fraction: ExactDecimal, locale: Locale) -> String {
            OverviewPresentation.percentage(fraction.decimalValue * 100, locale: locale, digits: 0...4)
        }
        static func percent(_ fraction: ExactRational, locale: Locale) -> String {
            guard let value = NativePercentFraction.roundedPercent(fraction) else { return "—" }
            return OverviewPresentation.percentage(value.decimalValue, locale: locale, digits: 0...1)
        }
    }
#endif
