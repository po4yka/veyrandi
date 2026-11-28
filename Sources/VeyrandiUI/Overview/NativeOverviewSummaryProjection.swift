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
                        largest: largest, missingRates: totals.missingRates,
                        life: hidden ? nil : lifeTime.map { lifeTotals($0, report: reportValue, locale: locale) }
                    )
                )
            )
        }

        private func lifeTotals(_ time: NativeLifeTime, report: FinancialReport, locale: Locale)
            -> DifferenceTotals.Life
        {
            let refunds = NativeLifeTimeRefunds(events: report.read.source.ledger.events)
            var parts: [NativeLifeTimePart] = []
            var completeIncome = true
            var completeExpense = true
            for row in report.rows where row.income || row.expense || row.refund {
                if row.refund {
                    do {
                        let covered = try refunds.parts(
                            component: row.component.id, original: row.original, date: row.date,
                            share: row.share, category: row.category?.id, split: row.split?.id)
                        parts.append(contentsOf: covered)
                    } catch {
                        completeExpense = false
                    }
                } else if let part = NativeLifeTimePart(
                    kind: row.income ? .income : .expense, original: row.original, share: row.share,
                    date: row.date, category: row.category?.id)
                {
                    parts.append(part)
                } else if row.income {
                    completeIncome = false
                } else {
                    completeExpense = false
                }
            }
            let flow = time.flow(parts)
            return .init(
                income: completeIncome ? value(flow.income) : nil, expense: completeExpense ? value(flow.expense) : nil,
                difference: completeIncome && completeExpense ? value(flow.difference) : nil,
                largest: completeExpense ? lifeShares(flow, locale: locale) : [],
                categoryHours: completeExpense ? flow.categories : [:])
        }

        private func value(_ hours: ExactRational?) -> NativeLifeTimeValue? {
            NativeLifeTimeValue.shown(hours)
        }

        private func lifeShares(_ flow: NativeLifeTimeFlow, locale: Locale) -> [DifferenceTotals.LifeShare] {
            let top = flow.largest
            let shares = top.compactMap { id -> DifferenceTotals.LifeShare? in
                guard let category = categories.first(where: { $0.categoryID == id && !$0.isOther }),
                    let value = value(flow.categories[id])
                else { return nil }
                let kind: SummaryChip.Kind =
                    id.map { .category($0, color: OverviewColors.category(category)) } ?? .uncategorized
                return .init(
                    chip: .init(
                        kind: kind, name: category.name ?? Localizer(locale: locale)("Uncategorized"),
                        glyph: category.icon?.rawValue),
                    value: value)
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
                        amount: money
                    )
                }
                .sorted { $0.chip.name.localizedStandardCompare($1.chip.name) == .orderedAscending }
        }
    }
#endif
