import Foundation
import VeyrandiCore

/// The spoken amount of a net worth snapshot: the exact amount in words, the word About before an estimate, and
/// Unavailable for an incomplete snapshot. The plotted `Double` never reaches this text.
enum NativeNetWorthHistorySpeech {
    static func amount(_ money: Money?, estimated: Bool, locale: Locale) -> String {
        let localizer = Localizer(locale: locale)
        guard let money else { return localizer("Unavailable") }
        let value = localizer.spokenMoney(money)
        return estimated ? localizer("About \(value)") : value
    }
}
