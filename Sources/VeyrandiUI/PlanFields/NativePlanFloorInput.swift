import Foundation
import VeyrandiCore

struct NativePlanFloorInput: Hashable {
    private let saved: Money?
    private let initial: String
    var text: String

    init(_ saved: Money?, locale: Locale) {
        self.saved = saved
        initial = saved.map { LocalizedMoneyInput.text($0, locale: locale) } ?? "0"
        text = initial
    }

    func currency(reporting: Currency) -> Currency { saved?.currency ?? reporting }

    func value(reporting: Currency, locale: Locale) -> Money? {
        if let saved, text == initial { return saved }
        return LocalizedMoneyInput.money(text, currency: currency(reporting: reporting), locale: locale)
    }
}
