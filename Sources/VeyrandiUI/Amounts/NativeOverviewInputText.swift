#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeOverviewInputText {
        static func number(_ value: ExactDecimal, locale: Locale) -> String {
            value.decimalValue.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...128)))
        }
    }
#endif
