#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeNetWorthHistoryText {
        static func spoken(_ row: NativeNetWorthHistory.Row, locale: Locale) -> String {
            NativeNetWorthHistorySpeech.amount(row.netWorth, estimated: row.isEstimated, locale: locale)
        }

        static func date(_ day: FinancialDate, locale: Locale) -> String {
            NativeFinancialDay.display(day)?.formatted(.dateTime.locale(locale).day().month().year()) ?? ""
        }

        static func points(_ rows: [NativeNetWorthHistory.Row], locale: Locale) -> [NativeTrendPoint] {
            rows.map {
                NativeTrendPoint(
                    day: $0.date, value: $0.plotted, isCurrent: $0.isCurrent, spoken: spoken($0, locale: locale))
            }
        }

        static func status(isCurrent: Bool, locale: Locale) -> String {
            Localizer(locale: locale)(isCurrent ? "Current period" : "Completed month end")
        }

        static func period(from first: FinancialDate, to last: FinancialDate, locale: Locale) -> String {
            guard let range = FinancialDateRange.ifValid(start: first, end: last) else {
                return date(first, locale: locale)
            }
            return OverviewPresentation.period(range, locale: locale)
        }
    }
#endif
