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
                guard !Task.isCancelled, !months.isEmpty else { return [:] }
                let reports: FinancialReportEngine.MonthlyReports
                do {
                    let context = try FinancialCalculationContext(
                        basis: read.basis, cutoff: today, reportingCurrency: reportingCurrency, rates: rates)
                    reports = try FinancialReportEngine.MonthlyReports(
                        source: .init(context: context, ledger: read.ledger))
                } catch {
                    NativeFailureLog.record("root month captions context", error)
                    return [:]
                }
                let localizer = Localizer(locale: locale)
                var captions: [NativeStoryMonth: String] = [:]
                for month in months {
                    if Task.isCancelled { return [:] }
                    captions[month] = caption(for: month, reports: reports, localizer: localizer)
                }
                return captions
            }

            private func caption(
                for month: NativeStoryMonth, reports: FinancialReportEngine.MonthlyReports, localizer: Localizer
            ) -> String? {
                do {
                    guard let report = try reports.report(in: try month.period) else { return nil }
                    let summary = try NativeDifferenceProjection.summary(report, hidden: false)
                    guard case .loaded(let totals) = summary.phase, totals.missingRates == nil,
                        totals.income != nil || totals.expense != nil
                    else { return nil }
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
                    return month == NativeStoryMonth(containing: today)
                        ? result + " · " + localizer("in progress") : result
                } catch {
                    NativeFailureLog.record("root month caption", error)
                    return nil
                }
            }
        }
    }
#endif
