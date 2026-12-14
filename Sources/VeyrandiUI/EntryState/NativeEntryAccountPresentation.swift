public import Foundation
public import VeyrandiCore

public enum NativeEntryAccountPresentation {
    public static func label(name: String, currency: Currency, hidden: Bool, locale: Locale) -> String {
        let projected = hidden ? Localizer(locale: locale)("Account") : name
        return "\(projected) · \(currency.code)"
    }
}
