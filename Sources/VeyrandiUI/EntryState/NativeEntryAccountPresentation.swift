public import Foundation
public import VeyrandiCore
import VeyrandiPresentation

public enum NativeEntryAccountPresentation {
    public static func label(name: String, currency: Currency, hidden: Bool, locale: Locale) -> String {
        let projected = NativeNameMask.name(name, hidden: hidden)
        return "\(projected) · \(currency.code)"
    }
}
