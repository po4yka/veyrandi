import Foundation
import VeyrandiCore

struct NativeNotificationText {
    let locale: Locale

    func callAsFunction(_ value: String.LocalizationValue) -> String {
        String(localized: LocalizedStringResource(value, locale: locale, bundle: .atURL(Bundle.module.bundleURL)))
            .withSinglePeriods
    }
}
