#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeDifferenceProjection {
        static func summaryIfAvailable(
            _ result: FinancialCalculationResult<FinancialReport>, hidden: Bool
        ) -> DifferenceSummary? {
            do { return try summary(result, hidden: hidden) } catch { return nil }
        }
    }

    extension NativeOverviewSnapshot {
        func differenceSummary(hidden: Bool, locale: Locale) -> DifferenceSummary? {
            guard let base = NativeDifferenceProjection.summaryIfAvailable(report, hidden: hidden) else { return nil }
            guard case let .loaded(totals) = base.phase else { return base }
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
                        income: totals.income.map {
                            .init(
                                amount: $0.amount,
                                isEstimated: $0.isEstimated
                                    || report.value?.rows.contains {
                                        $0.income && $0.original.currency != query.reportingCurrency
                                    } == true || OverviewPresentation.wasRounded(report.value?.totals.income))
                        },
                        expense: totals.expense.map {
                            .init(
                                amount: $0.amount,
                                isEstimated: $0.isEstimated
                                    || report.value?.rows.contains {
                                        ($0.expense || $0.refund) && $0.original.currency != query.reportingCurrency
                                    } == true || OverviewPresentation.wasRounded(report.value?.totals.netSpending))
                        },
                        largest: largest, missingRates: totals.missingRates
                    )
                )
            )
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
