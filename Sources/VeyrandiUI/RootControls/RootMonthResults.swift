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
            var basis: NativeLifeTime?

            static func == (lhs: Self, rhs: Self) -> Bool {
                lhs.read.basis == rhs.read.basis && lhs.reportingCurrency == rhs.reportingCurrency
                    && lhs.rates == rhs.rates && lhs.today == rhs.today && lhs.months == rhs.months
                    && lhs.locale == rhs.locale
                    && lhs.basis == rhs.basis
            }

            func hash(into hasher: inout Hasher) {
                hasher.combine(read.basis)
                hasher.combine(reportingCurrency)
                hasher.combine(today)
                hasher.combine(months)
                hasher.combine(basis)
            }

            func captions() -> [NativeStoryMonth: String] {
                guard !Task.isCancelled, !months.isEmpty else { return [:] }
                do {
                    let context = try FinancialCalculationContext(
                        basis: read.basis, cutoff: today, reportingCurrency: reportingCurrency, rates: rates)
                    let reports = try FinancialReportEngine.MonthlyReports(
                        source: .init(context: context, ledger: read.ledger))
                    let localizer = Localizer(locale: locale)
                    var captions: [NativeStoryMonth: String] = [:]
                    for month in months {
                        if Task.isCancelled { return [:] }
                        do {
                            captions[month] = try caption(for: month, reports: reports, localizer: localizer)
                        } catch {
                            continue
                        }
                    }
                    return captions
                } catch {
                    return [:]
                }
            }

            private func time(report: FinancialCalculationResult<FinancialReport>, localizer: Localizer) -> String? {
                guard let basis, let value = report.value else { return nil }
                let parts = NativeLifeTimeReportParts(report: value)
                guard parts.incomeComplete, parts.expenseComplete else { return nil }
                let figures = FigureRenderer(selected: true, lifeTime: basis, hidden: false, locale: localizer.locale)
                let entry = FigureEntry(
                    hours: basis.flow(parts.parts).difference, money: value.totals.savings.value, as: .change)
                return figures.text(entry)?.shown
            }

            private func caption(
                for month: NativeStoryMonth, reports: FinancialReportEngine.MonthlyReports, localizer: Localizer
            ) throws -> String? {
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
                let shown =
                    time(report: report, localizer: localizer) ?? localizer.money(totals.difference, signed: true)
                let result = (estimated ? "\u{2248}\u{00A0}" : "") + shown
                return month == NativeStoryMonth(containing: today)
                    ? result + " · " + localizer("in progress") : result
            }
        }
    }
#endif
