#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeOverviewSnapshot {
        func differenceSummary(
            hidden: Bool, locale: Locale, lifeTime: NativeLifeTime? = nil, book: LedgerBook? = nil
        ) throws -> DifferenceSummary {
            let base = try NativeDifferenceProjection.summary(report, hidden: hidden)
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
                        largest: largest, missingRates: totals.missingRates,
                        life: hidden ? nil : lifeTime.map { lifeTotals($0, book: book, locale: locale) }
                    )
                )
            )
        }

        private func lifeTotals(_ time: NativeLifeTime, book: LedgerBook?, locale: Locale) -> DifferenceTotals.Life {
            var dates: [EntityID<EventComponent>: FinancialDate] = [:]
            for event in book?.events ?? [] {
                for component in event.components { dates[component.id] = event.dates.financialDate }
            }
            var purchases: [EntityID<EventComponent>: FinancialDate] = [:]
            for link in book?.events.flatMap(\.content.annotations.refundLinks) ?? [] {
                if let purchase = link.purchase, let date = dates[purchase.id] { purchases[link.refund.id] = date }
            }
            let parts = (report.value?.rows ?? []).compactMap { row -> NativeLifeTimePart? in
                guard row.income || row.expense || row.refund,
                    let original = row.original.isNegative ? try? row.original.negated() : row.original,
                    let amount = try? ExactRational(original.amount).multiplied(by: row.share)
                else { return nil }
                let date = row.refund ? purchases[row.component.id] ?? row.date : row.date
                return .init(
                    kind: row.income ? .income : row.refund ? .refund : .expense, amount: amount,
                    currency: row.original.currency, date: date, category: row.category?.id)
            }
            let flow = time.flow(parts)
            return .init(
                income: value(flow.income), expense: value(flow.expense), difference: value(flow.difference),
                largest: lifeShares(flow, locale: locale))
        }

        private func value(_ hours: ExactRational?) -> NativeLifeTimeValue? {
            hours.flatMap { try? NativeLifeTimeValue(hours: $0) }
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
