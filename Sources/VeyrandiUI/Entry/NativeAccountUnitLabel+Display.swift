import Foundation
import VeyrandiApplication
import VeyrandiCore

extension NativeAccountUnitLabel {
    static func displayText(
        for reference: ScopedReference<AccountUnit>, in book: LedgerBook, hidden: Bool, locale: Locale
    ) -> String {
        do {
            return try text(for: reference, in: book, hidden: hidden, locale: locale)
        } catch {
            NativeFailureLog.record("account unit label", error)
            return Localizer(locale: locale)("Unavailable")
        }
    }
}
