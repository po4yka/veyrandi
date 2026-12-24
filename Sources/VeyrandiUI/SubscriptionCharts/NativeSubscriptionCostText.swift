#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionCostText {
        let locale: Locale
        var figures: FigureRenderer?
        var today: FinancialDate?

        private var plan: NativeSubscriptionPlanText { .init(locale: locale, converted: { time($0) }) }
        private var phrases: NativeSubscriptionCostPhrases { .init(locale: locale) }

        func localized(_ value: String.LocalizationValue) -> String { phrases.localized(value) }

        private func time(_ money: Money, estimated: Bool = false) -> (shown: String, spoken: String)? {
            figures?.text(money, on: today, as: .cost, estimated: estimated)
        }

        func amount(_ money: Money, estimated: Bool = false) -> String {
            time(money, estimated: estimated)?.shown ?? phrases.amount(money, estimated: estimated)
        }

        func spoken(_ money: Money, estimated: Bool = false) -> String {
            time(money, estimated: estimated)?.spoken
                ?? OverviewPresentation.spoken(money, estimated: estimated, locale: locale)
        }

        func quantized(_ quantity: ExactQuantity) -> String? {
            OverviewPresentation.money(quantity).map {
                amount($0, estimated: OverviewPresentation.wasRounded(quantity))
            }
        }

        func monthMark(_ tile: NativeSubscriptionCalendarTile) -> String { plan.monthMark(tile.month.start) }

        func wholeAmount(_ tile: NativeSubscriptionCalendarTile) -> String {
            time(tile.wholeAmount)?.shown
                ?? NativeRadialPlanText.ringText(
                    tile.wholeAmount.amount, currency: tile.wholeAmount.currency, locale: locale)
        }

        func tileLabel(_ tile: NativeSubscriptionCalendarTile, focus: NativeSubscriptionPlanRow? = nil) -> String {
            [focus?.name, plan.monthLabel(tile.month)].compactMap(\.self).joined(separator: ", ")
        }

        func tileValue(_ tile: NativeSubscriptionCalendarTile, focus: NativeSubscriptionPlanRow? = nil) -> String {
            [
                focus != nil
                    ? nil
                    : tile.month.largestCharge.map {
                        phrases.localized("Largest charge: \($0.name), \(spoken($0.amount))")
                    },
                tile.isAboveAverage ? phrases.localized("Above the average month") : nil,
            ]
            .compactMap(\.self).joined(separator: ". ").withSinglePeriods
        }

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

        func whatIfHeadline(_ result: NativeSubscriptionWhatIf, spoken: Bool = false) -> String {
            guard result.isActive else { return phrases.whatIfPrompt }
            let say = { (money: Money) in spoken ? time(money)?.spoken ?? amount(money) : amount(money) }
            return phrases.whatIfHeadline(
                saving: say(result.saving), perMonth: OverviewPresentation.money(result.savingPerMonth).map(say))
        }

        func whatIfLabel(_ result: NativeSubscriptionWhatIf) -> String {
            phrases.whatIfLabel(
                current: spoken(result.current), remaining: spoken(result.remaining), saving: spoken(result.saving))
        }
    }
#endif
