public import Foundation
public import VeyrandiCore

/// Projects a saved default account before visible and spoken output; selection remains a typed reference.
public enum NativeEntryAccountPresentation {
    public static func label(name: String, currency: Currency, hidden: Bool, locale: Locale) -> String {
        let projected = hidden ? Localizer(locale: locale)("Account") : name
        return "\(projected) · \(currency.code)"
    }
}
