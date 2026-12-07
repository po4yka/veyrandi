#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeOverviewSnapshot {
        func differenceSummary(
            hidden: Bool, locale: Locale, figures: FigureRenderer? = nil
        ) throws -> DifferenceSummary {
            let base = try NativeDifferenceProjection.summary(report, hidden: hidden)
            guard case let .loaded(totals) = base.phase, let reportValue = report.value else { return base }
            let largest = largestShares(locale: locale)
            let future = query.period.start > query.today
            let covered = future ? query.period.end : min(query.period.end, query.today)
            let end = NativeFinancialDay.display(max(query.period.start, covered)) ?? base.period.end
            let income: DifferenceTotals.Side? = totals.income.map {
                .init(
                    amount: $0.amount,
                    isEstimated: $0.isEstimated
                        || reportValue.rows.contains {
                            $0.income && $0.original.currency != query.reportingCurrency
                        } || OverviewPresentation.wasRounded(reportValue.totals.income))
            }
            let expense: DifferenceTotals.Side? = totals.expense.map {
                .init(
                    amount: $0.amount,
                    isEstimated: $0.isEstimated
                        || reportValue.rows.contains {
                            ($0.expense || $0.refund) && $0.original.currency != query.reportingCurrency
                        } || OverviewPresentation.wasRounded(reportValue.totals.netSpending))
            }
            return .init(
                period: .init(
                    start: base.period.start, end: end, calendar: base.period.calendar,
                    timing: future ? .future : base.period.timing
                ),
                currency: base.currency, isHidden: hidden,
                phase: .loaded(
                    .init(
                        difference: totals.difference, income: income, expense: expense,
                        largest: largest, missingRates: totals.missingRates,
                        life: hidden
                            ? nil
                            : figures.flatMap {
                                lifeTotals($0, report: reportValue, income: income, expense: expense)
                            }
                    )
                )
            )
        }

        private func lifeTotals(
            _ figures: FigureRenderer, report: FinancialReport, income: DifferenceTotals.Side?,
            expense: DifferenceTotals.Side?
        ) -> DifferenceTotals.Life? {
            let life = NativeLifeTimeReportParts(report: report)
            guard let flow = figures.measure({ $0.flow(life.parts) }) else { return nil }
            let top = flow.largest.compactMap { id in
                categories.first { $0.categoryID == id && !$0.isOther }.map { (id, $0) }
            }
            guard top.count == flow.largest.count else { return nil }
            let estimated = income?.isEstimated == true || expense?.isEstimated == true
            let entries =
                [
                    FigureEntry(
                        hours: life.incomeComplete ? flow.income : nil, money: report.totals.income.value,
                        as: .level, estimated: income?.isEstimated == true),
                    FigureEntry(
                        hours: life.expenseComplete ? flow.expense : nil, money: report.totals.netSpending.value,
                        as: .level, estimated: expense?.isEstimated == true),
                    FigureEntry(
                        hours: life.incomeComplete && life.expenseComplete ? flow.difference : nil,
                        money: report.totals.savings.value, as: .change, estimated: estimated),
                ]
                + top.map { id, category in
                    FigureEntry(
                        hours: flow.categories[id], money: category.amount.value, as: .level,
                        estimated: category.isEstimated, phrase: true)
                }
            guard let times = figures.times(entries) else { return nil }
            let shares = zip(top, times.dropFirst(3)).map { item, time in
                let (id, category) = item
                let kind: SummaryChip.Kind =
                    id.map { .category($0, color: OverviewColors.category(category)) } ?? .uncategorized
                let name = category.name ?? figures.localizer("Uncategorized")
                return DifferenceTotals.LifeShare(
                    chip: .init(kind: kind, name: name, glyph: category.icon?.rawValue), value: time)
            }
            return .init(
                income: times[0], expense: times[1], difference: times[2],
                largest: shares.sorted { $0.chip.name.localizedStandardCompare($1.chip.name) == .orderedAscending },
                categoryHours: flow.categories)
        }

        private func largestShares(locale: Locale) -> [DifferenceTotals.Share] {
            guard categories.allSatisfy(\.complete), let first = categories.first,
                first.amount.value.isPositive
            else { return [] }
            return categories.filter { $0.amount.value == first.amount.value }
                .compactMap { category -> DifferenceTotals.Share? in
                    guard let money = OverviewPresentation.money(category.amount) else { return nil }
                    let kind: SummaryChip.Kind =
                        category.categoryID.map {
                            .category($0, color: OverviewColors.category(category))
                        } ?? .uncategorized
                    return .init(
                        chip: .init(
                            kind: kind,
                            name: category.name ?? Localizer(locale: locale)("Uncategorized"),
                            glyph: category.icon?.rawValue
                        ),
                        amount: money
                    )
                }
                .sorted { $0.chip.name.localizedStandardCompare($1.chip.name) == .orderedAscending }
        }
    }
#endif
