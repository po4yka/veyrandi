import Foundation
import VeyrandiApplication
import VeyrandiCore

extension NativeEntryArithmetic {
    static func value(_ text: String, _ currency: Currency, _ locale: Locale) -> ExactDecimal? {
        do {
            return try evaluate(
                text, maximumFractionDigits: currency.minorUnits, localeIdentifier: locale.identifier)
        } catch {
            return nil
        }
    }
}
