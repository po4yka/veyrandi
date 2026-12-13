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
            let income = totals.income.map { DifferenceTotals.Side(amount: $0.amount, isEstimated: incomeEstimated) }
            let expense = totals.expense.map { DifferenceTotals.Side(amount: $0.amount, isEstimated: expenseEstimated) }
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
            var top: [(EntityID<VeyrandiCore.Category>?, NativeOverviewCategory)] = []
            var weights: [EntityID<VeyrandiCore.Category>?: ExactRational] = [:]
            guard
                let times = figures.block({ basis in
                    let flow = basis.flow(life.parts)
                    let ranked = categories.count > 1 ? flow.largest : []
                    top = ranked.compactMap { id in
                        categories.first { $0.categoryID == id && !$0.isOther }.map { (id, $0) }
                    }
                    guard top.count == ranked.count else { return nil }
                    weights = flow.categories
                    return FigureBlock(entries: lifeEntries(flow, life, report: report, sides: (income, expense), top))
                })
            else { return nil }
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
                categoryHours: weights)
        }

        private func lifeEntries(
            _ flow: NativeLifeTimeFlow, _ life: NativeLifeTimeReportParts, report: FinancialReport,
            sides: (income: DifferenceTotals.Side?, expense: DifferenceTotals.Side?),
            _ top: [(EntityID<VeyrandiCore.Category>?, NativeOverviewCategory)]
        ) -> [FigureEntry] {
            let (income, expense) = sides
            let estimated = income?.isEstimated == true || expense?.isEstimated == true
            let totals = [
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
            let tie = top.contains { $0.1.isEstimated }
            return totals
                + top.map { id, category in
                    FigureEntry(
                        hours: flow.categories[id], money: category.amount.value, as: .level, estimated: tie,
                        phrase: true)
                }
        }

        private func largestShares(locale: Locale) -> [DifferenceTotals.Share] {
            guard categories.count > 1, categories.allSatisfy(\.complete), let first = categories.first,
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

        func usesDefaultOverview(blocks: [DashboardBlock]?) -> Bool {
            blocks == NativeOverviewState.defaultBlocks && query.period.end >= query.today && report.value != nil
        }

        func usesSimpleOverview(blocks: [DashboardBlock]?) -> Bool {
            usesDefaultOverview(blocks: blocks) && (query.period.start > query.today || !Self.hasSpendingTrend(days))
        }

        func capitalBlocks(hidden: Bool) -> [DashboardBlockKind] {
            if hidden {
                let positions = capital.assets + capital.liabilities
                let split = positions.count > 1 || positions.contains { $0.kind != .account }
                return split ? [.liabilities, .assets] : []
            }
            var blocks: [DashboardBlockKind] = capital.liabilities.isEmpty ? [] : [.liabilities]
            let assets = capital.assets
            if assets.count > 1 || assets.contains(where: { $0.kind != .account }) || capital.assetTotal == nil {
                blocks.append(.assets)
            }
            return blocks
        }

        var hasWeeklyContext: Bool {
            week.change != nil || Self.hasSpendingTrend(week.days)
        }

        private static func hasSpendingTrend(_ days: [NativeOverviewDay]) -> Bool {
            days.lazy.filter { $0.canSelect && $0.complete && !$0.netSpending.value.isZero }.prefix(2).count == 2
        }

        var needsFlowSummary: Bool {
            guard let value = report.value, value.flowTotalsComplete else { return true }
            return !value.totals.income.value.isZero && !value.totals.netSpending.value.isZero
        }

        func overviewEstimate(_ quantity: ExactQuantity?) -> Bool {
            reportUsesConversion || OverviewPresentation.wasRounded(quantity)
        }

        var readoutEstimates: NativeOverviewReadoutTime.Estimates {
            .init(
                expense: expenseEstimated, income: incomeEstimated,
                average: expenseUsesConversion
                    || OverviewPresentation.wasRounded(report.value?.totals.averageDailySpending),
                difference: overviewEstimate(report.value?.totals.savings))
        }
    }
#endif
