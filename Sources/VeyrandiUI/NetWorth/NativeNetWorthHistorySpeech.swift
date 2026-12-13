import Foundation
import VeyrandiCore

enum NativeNetWorthHistorySpeech {
    static func amount(_ money: Money?, estimated: Bool, locale: Locale) -> String {
        let localizer = Localizer(locale: locale)
        guard let money else { return localizer("Unavailable") }
        let value = localizer.spokenMoney(money)
        return estimated ? localizer("About \(value)") : value
    }
}
