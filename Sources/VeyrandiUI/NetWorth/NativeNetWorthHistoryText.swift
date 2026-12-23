#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeNetWorthHistoryText {
        static func spoken(_ row: NativeNetWorthHistory.Row, locale: Locale) -> String {
            NativeNetWorthHistorySpeech.amount(row.netWorth, estimated: row.estimates.netWorth, locale: locale)
        }

        static func spokenSnapshot(_ row: NativeNetWorthHistory.Row, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            let parts = [
                date(row.date, locale: locale), spoken(row, locale: locale),
                localizer("Assets") + " "
                    + NativeNetWorthHistorySpeech.amount(row.assets, estimated: row.estimates.assets, locale: locale),
                localizer("Liabilities") + " "
                    + NativeNetWorthHistorySpeech.amount(
                        row.liabilities, estimated: row.estimates.liabilities, locale: locale),
            ]
            return parts.joined(separator: ", ")
        }

        static func date(_ day: FinancialDate, locale: Locale) -> String {
            NativeFinancialDay.display(day)?.formatted(.dateTime.shown(in: locale).day().month().year()) ?? ""
        }

        static func status(isCurrent: Bool, isSaved: Bool = false, locale: Locale) -> String {
            let key: String.LocalizationValue =
                isCurrent ? "Current period" : isSaved ? "Saved month end" : "Completed month end"
            return Localizer(locale: locale)(key)
        }

        static func period(from first: FinancialDate, to last: FinancialDate, locale: Locale) -> String {
            guard let range = FinancialDateRange.ifValid(start: first, end: last) else {
                return date(first, locale: locale)
            }
            return OverviewPresentation.period(range, locale: locale)
        }
    }
#endif
