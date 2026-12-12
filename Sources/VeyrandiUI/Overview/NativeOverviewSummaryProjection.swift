#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeOverviewSnapshot {
        func differenceSummary(
            hidden: Bool, locale: Locale, lifeTime: NativeLifeTime? = nil
        ) throws -> DifferenceSummary {
            let base = try NativeDifferenceProjection.summary(report, hidden: hidden)
            guard case let .loaded(totals) = base.phase, let reportValue = report.value else { return base }
            let largest = largestShares(locale: locale)
            let future = query.period.start > query.today
            let covered = future ? query.period.end : min(query.period.end, query.today)
            let end = NativeFinancialDay.display(max(query.period.start, covered)) ?? base.period.end
            return .init(
                period: .init(
                    start: base.period.start, end: end, calendar: base.period.calendar,
                    timing: future ? .future : base.period.timing
                ),
                currency: base.currency, isHidden: hidden,
                phase: .loaded(
                    .init(
                        difference: totals.difference,
                        income: totals.income.map { .init(amount: $0.amount, isEstimated: incomeEstimated) },
                        expense: totals.expense.map { .init(amount: $0.amount, isEstimated: expenseEstimated) },
                        largest: largest, missingRates: totals.missingRates,
                        life: hidden ? nil : lifeTime.map { lifeTotals($0, report: reportValue, locale: locale) }
                    )
                )
            )
        }

        private func lifeTotals(_ time: NativeLifeTime, report: FinancialReport, locale: Locale)
            -> DifferenceTotals.Life
        {
            let life = NativeLifeTimeReportParts(report: report)
            let completeIncome = life.incomeComplete
            let completeExpense = life.expenseComplete
            let flow = time.flow(life.parts)
            let figures = FigureRenderer(selected: true, lifeTime: time, hidden: false, locale: locale)
            let values = figures.values([
                FigureEntry(hours: completeIncome ? flow.income : nil, money: report.totals.income.value, as: .income),
                FigureEntry(
                    hours: completeExpense ? flow.expense : nil, money: report.totals.netSpending.value, as: .level),
                FigureEntry(
                    hours: completeIncome && completeExpense ? flow.difference : nil,
                    money: report.totals.savings.value, as: .change),
            ])
            return .init(
                income: values?[0], expense: values?[1], difference: values?[2],
                largest: values == nil ? [] : lifeShares(flow, figures: figures),
                categoryHours: values == nil ? [:] : flow.categories)
        }

        private func lifeShares(_ flow: NativeLifeTimeFlow, figures: FigureRenderer) -> [DifferenceTotals.LifeShare] {
            let locale = figures.locale
            let top = flow.largest
            let shares = top.compactMap { id -> DifferenceTotals.LifeShare? in
                guard let category = categories.first(where: { $0.categoryID == id && !$0.isOther }),
                    let value = figures.values([
                        FigureEntry(hours: flow.categories[id], money: category.amount.value, as: .level)
                    ])?.first
                else { return nil }
                let kind: SummaryChip.Kind =
                    id.map { .category($0, color: OverviewColors.category(category)) } ?? .uncategorized
                return .init(
                    chip: .init(
                        kind: kind, name: category.name ?? Localizer(locale: locale)("Uncategorized"),
                        glyph: category.icon?.rawValue),
                    value: value, isEstimated: category.isEstimated)
            }
            guard shares.count == top.count else { return [] }
            return shares.sorted { $0.chip.name.localizedStandardCompare($1.chip.name) == .orderedAscending }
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
                        amount: money, isEstimated: category.isEstimated
                    )
                }
                .sorted { $0.chip.name.localizedStandardCompare($1.chip.name) == .orderedAscending }
        }
    }

    extension NativeOverviewSnapshot {
        func overviewDifferenceSummary(hidden: Bool, locale: Locale) -> DifferenceSummary? {
            do {
                return try differenceSummary(hidden: hidden, locale: locale)
            } catch {
                NativeFailureLog.record("overview difference summary", error)
                return nil
            }
        }

        var incomeEstimated: Bool {
            incomeUsesConversion || OverviewPresentation.wasRounded(report.value?.totals.income)
        }

        var expenseEstimated: Bool {
            expenseUsesConversion || OverviewPresentation.wasRounded(report.value?.totals.netSpending)
        }

        func usesSimpleOverview(blocks: [DashboardBlock]?) -> Bool {
            guard blocks == NativeOverviewState.defaultBlocks, query.period.contains(query.today),
                let value = report.value, value.flowTotalsComplete
            else { return false }
            let activity = value.rows
            guard let first = activity.first else { return true }
            return activity.allSatisfy { $0.event == first.event }
        }

        func overviewEstimate(_ quantity: ExactQuantity?) -> Bool {
            reportUsesConversion || OverviewPresentation.wasRounded(quantity)
        }
    }
#endif
