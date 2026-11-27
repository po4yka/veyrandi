#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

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

            func captions() -> [NativeStoryMonth: String] {
                guard !Task.isCancelled, !months.isEmpty,
                    let context = try? FinancialCalculationContext(
                        basis: read.basis, cutoff: today, reportingCurrency: reportingCurrency, rates: rates),
                    let reports = try? FinancialReportEngine.MonthlyReports(
                        source: .init(context: context, ledger: read.ledger))
                else { return [:] }
                let localizer = Localizer(locale: locale)
                var captions: [NativeStoryMonth: String] = [:]
                for month in months {
                    if Task.isCancelled { return [:] }
                    guard let period = try? month.period,
                        let report = try? reports.report(in: period),
                        let summary = try? NativeDifferenceProjection.summary(report, hidden: false),
                        case .loaded(let totals) = summary.phase, totals.missingRates == nil,
                        totals.income != nil || totals.expense != nil
                    else { continue }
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
