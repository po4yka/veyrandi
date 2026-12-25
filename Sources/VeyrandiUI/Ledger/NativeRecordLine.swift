#if os(iOS)
    import Foundation
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativeRecordLine {
        static func text(
            _ name: String, _ date: FinancialDate, _ amount: Money, hidden: Bool, locale: Locale
        ) -> String {
            let style = Date.FormatStyle.dateTime.day().month(.abbreviated).year().shown(in: locale)
            let day = NativeFinancialDay.display(date)?.formatted(style) ?? ""
            if hidden { return [masked(name), day].joined(separator: " · ") }
            return [name, day, Localizer(locale: locale).money(amount)].joined(separator: " · ")
        }

        nonisolated static func masked(_ text: String) -> String {
            NativeNameMask.masked(text)
        }
    }
#endif
