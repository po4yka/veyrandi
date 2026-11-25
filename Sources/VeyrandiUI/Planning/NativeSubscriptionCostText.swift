#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionCostText {
        let locale: Locale

        private var plan: NativeSubscriptionPlanText { .init(locale: locale) }
        private var phrases: NativeSubscriptionCostPhrases { .init(locale: locale) }

        func localized(_ value: String.LocalizationValue) -> String { phrases.localized(value) }

        func amount(_ money: Money, estimated: Bool = false) -> String {
            phrases.amount(money, estimated: estimated)
        }

        func spoken(_ money: Money, estimated: Bool = false) -> String {
            OverviewPresentation.spoken(money, estimated: estimated, locale: locale)
        }

        func quantized(_ quantity: ExactQuantity) -> String? {
            OverviewPresentation.money(quantity).map {
                amount($0, estimated: OverviewPresentation.wasRounded(quantity))
            }
        }

        func monthMark(_ tile: NativeSubscriptionCalendarTile) -> String { plan.monthMark(tile.month.start) }

        func wholeAmount(_ tile: NativeSubscriptionCalendarTile) -> String {
            NativeRadialPlanText.ringText(tile.wholeAmount.amount, currency: tile.wholeAmount.currency, locale: locale)
        }

        func tileLabel(_ tile: NativeSubscriptionCalendarTile) -> String { plan.monthLabel(tile.month) }

        func streamLabel(_ row: NativeSubscriptionStreamRow) -> String {
            phrases.streamLabel(
                name: row.name, charges: plan.charges(row.charges.count), first: plan.day(row.first),
                last: plan.day(row.last),
                changes: row.priceChanges.map { .init(price: spoken($0.price), day: plan.day($0.day)) })
        }

        func monthAxisLabel(_ start: FinancialDate) -> String { plan.monthMark(start) }

        func shareTitle(_ row: NativeSubscriptionMonthShare.Row, month: FinancialDate) -> String {
            let name = plan.monthName(month)
            switch row.base {
            case .spending: return phrases.localized("Of \(name) spending")
            case .income: return phrases.localized("Of \(name) income")
            }
        }

        func shareDetail(_ row: NativeSubscriptionMonthShare.Row) -> String {
            let unavailable = phrases.localized("Unavailable")
            let base = row.total
            let shown = OverviewPresentation.money(base).map {
                amount($0, estimated: row.totalIsEstimated || OverviewPresentation.wasRounded(base))
            }
            return phrases.shareDetail(part: quantized(row.part) ?? unavailable, base: shown ?? unavailable)
        }

        func percent(_ row: NativeSubscriptionMonthShare.Row) -> String {
            OverviewPresentation.percentage(row.percent, locale: locale, compact: true)
        }

        func whatIfHeadline(_ result: NativeSubscriptionWhatIf) -> String {
            guard result.isActive else { return phrases.whatIfPrompt }
            return phrases.whatIfHeadline(
                saving: result.saving, perMonth: OverviewPresentation.money(result.savingPerMonth))
        }

        func whatIfLabel(_ result: NativeSubscriptionWhatIf) -> String {
            phrases.whatIfLabel(
                current: spoken(result.current), remaining: spoken(result.remaining), saving: spoken(result.saving))
        }
    }
#endif
