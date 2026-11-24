#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// The net result of each month of a root month row, as caption text. The values come from the report engine
    /// that Overview uses, so a caption and the Overview figure of the same month agree.
    enum RootMonthResults {
        struct Input: Hashable, Sendable {
            let read: FinancialEngineRead
            let reportingCurrency: Currency
            let rates: [ExchangeRateBasis]
            let today: FinancialDate
            let months: [NativeStoryMonth]
            let locale: Locale

            static func == (lhs: Self, rhs: Self) -> Bool {
                lhs.read.basis == rhs.read.basis && lhs.reportingCurrency == rhs.reportingCurrency
                    && lhs.rates == rhs.rates && lhs.today == rhs.today && lhs.months == rhs.months
                    && lhs.locale == rhs.locale
            }

            func hash(into hasher: inout Hasher) {
                hasher.combine(read.basis)
                hasher.combine(reportingCurrency)
                hasher.combine(today)
                hasher.combine(months)
            }

            /// Income minus expense of each month in the reporting currency. A month has no entry when it has no
            /// income, expense, or refund record, or when one of those amounts has no accepted value in that
            /// currency. A result of zero has no sign. The month of today shows its result to date and states that
            /// the month is in progress.
            func captions() -> [NativeStoryMonth: String] {
                let localizer = Localizer(locale: locale)
                var captions: [NativeStoryMonth: String] = [:]
                for month in months where !Task.isCancelled {
                    guard let period = try? month.period,
                        let query = try? NativeOverviewQuery(
                            period: period, today: today, reportingCurrency: reportingCurrency, rates: rates,
                            valuationInstant: Date(), timeZone: .current),
                        let report = try? NativeOverviewProjection.report(read: read, query: query, period: period),
                        let summary = try? NativeDifferenceProjection.summary(report, hidden: false),
                        case .loaded(let totals) = summary.phase, totals.missingRates == nil,
                        totals.income != nil || totals.expense != nil
                    else { continue }
                    // The estimate rule of the Overview figure: an older rate, a converted amount, or a rounded
                    // total on a side that the month has.
                    let rows = report.value?.rows ?? []
                    let incomeEstimated =
                        totals.income.map { side in
                            side.isEstimated
                                || rows.contains { $0.income && $0.original.currency != reportingCurrency }
                                || OverviewPresentation.wasRounded(report.value?.totals.income)
                        } ?? false
                    let expenseEstimated =
                        totals.expense.map { side in
                            side.isEstimated
                                || rows.contains {
                                    ($0.expense || $0.refund) && $0.original.currency != reportingCurrency
                                }
                                || OverviewPresentation.wasRounded(report.value?.totals.netSpending)
                        } ?? false
                    let estimated = incomeEstimated || expenseEstimated
                    let result =
                        (estimated ? "\u{2248}\u{00A0}" : "") + localizer.money(totals.difference, signed: true)
                    captions[month] =
                        month == NativeStoryMonth(containing: today)
                        ? result + " · " + localizer("in progress") : result
                }
                return captions
            }
        }
    }
#endif
