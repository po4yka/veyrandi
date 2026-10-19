#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// The texts of the cost views in one place: the labels of the calendar tiles and the stream rows, the what-if
    /// headline, and the share rows. Every amount is the formatter text of the exact value; a
    /// planned value keeps the word planned, and a value that was rounded or converted carries the approximate sign.
    /// This type formats what needs the platform (dates, counts, percents, quantized amounts); the assembly of the
    /// phrases is `NativeSubscriptionCostPhrases`, which the host tests read.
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

        /// The amount of an exact quantity, quantized to the scale of its currency for display only; `nil` when the
        /// quantity is not money.
        func quantized(_ quantity: ExactQuantity) -> String? {
            OverviewPresentation.money(quantity).map {
                amount($0, estimated: OverviewPresentation.wasRounded(quantity))
            }
        }

        // MARK: Renewal calendar

        func monthMark(_ tile: NativeSubscriptionCalendarTile) -> String { plan.monthMark(tile.month.start) }

        /// The whole amount of a tile: no fraction, in the currency format of the locale.
        func wholeAmount(_ tile: NativeSubscriptionCalendarTile) -> String {
            NativeRadialPlanText.ringText(tile.wholeAmount.amount, currency: tile.wholeAmount.currency, locale: locale)
        }

        /// The tile says its month, the planned total with the exact amount, and the number of charges.
        func tileLabel(_ tile: NativeSubscriptionCalendarTile) -> String { plan.monthLabel(tile.month) }

        // MARK: Charge stream

        /// One sentence for a row: the name, the word planned, the number of charges, and the first and the last
        /// charge, then the price changes with their new prices and days.
        func streamLabel(_ row: NativeSubscriptionStreamRow) -> String {
            phrases.streamLabel(
                name: row.name, charges: plan.charges(row.charges.count), first: plan.day(row.first),
                last: plan.day(row.last),
                changes: row.priceChanges.map { .init(price: spoken($0.price), day: plan.day($0.day)) })
        }

        func monthAxisLabel(_ start: FinancialDate) -> String { plan.monthMark(start) }

        // MARK: Share of the month

        func shareTitle(_ row: NativeSubscriptionMonthShare.Row, month: FinancialDate) -> String {
            let name = plan.monthName(month)
            switch row.base {
            case .spending: return phrases.localized("Of \(name) spending")
            case .income: return phrases.localized("Of \(name) income")
            }
        }

        /// "Planned {part} of {base}": the planned average month and the recorded total, each with the approximate
        /// sign when it was rounded or converted.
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

        // MARK: What if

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
