#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// The words and the trend points of the net worth history. Every amount comes from the amount formatter of
    /// the exact `Money` (`Localizer`, `NativeNetWorthHistorySpeech`, `NativeAmountAxisLabels`); the plotted
    /// `Double` never reaches a text.
    enum NativeNetWorthHistoryText {
        /// The spoken amount of a snapshot, or Unavailable for an incomplete one.
        static func spoken(_ row: NativeNetWorthHistory.Row, locale: Locale) -> String {
            NativeNetWorthHistorySpeech.amount(row.netWorth, estimated: row.isEstimated, locale: locale)
        }

        /// The day with its year, in the locale of the person.
        static func date(_ day: FinancialDate, locale: Locale) -> String {
            NativeFinancialDay.display(day)?.formatted(.dateTime.locale(locale).day().month().year()) ?? ""
        }

        /// The rows as the points of the trend line. A row without a value stays a point without a value, so the
        /// line breaks there.
        static func points(_ rows: [NativeNetWorthHistory.Row], locale: Locale) -> [NativeTrendPoint] {
            rows.map {
                NativeTrendPoint(
                    day: $0.date, value: $0.plotted, isCurrent: $0.isCurrent, spoken: spoken($0, locale: locale))
            }
        }

        /// The kind of a snapshot, for a row and for the readout of a selected mark.
        static func status(isCurrent: Bool, locale: Locale) -> String {
            Localizer(locale: locale)(isCurrent ? "Current period" : "Completed month end")
        }

        /// The first and the last day as one period, for the readout at rest.
        static func period(from first: FinancialDate, to last: FinancialDate, locale: Locale) -> String {
            guard let range = try? FinancialDateRange(start: first, end: last) else {
                return date(first, locale: locale)
            }
            return OverviewPresentation.period(range, locale: locale)
        }
    }
#endif
