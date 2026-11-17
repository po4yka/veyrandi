#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The complete month totals that the hero arc shows.
    struct NativeOverviewHeroTotals {
        let income: Money
        let spending: Money
        let incomeEstimated: Bool
        let spendingEstimated: Bool
        /// The spending as a part of the income, for the arc geometry only. Spending with no income, or more
        /// spending than income, lights the whole arc.
        var spentShare: Double {
            let income = OverviewPresentation.geometry(income)
            let spending = OverviewPresentation.geometry(spending)
            return income > 0 ? min(1, spending / income) : (spending > 0 ? 1 : 0)
        }
    }

    /// The income and spending of the hero. The arc shows the spending as a part of the income; the names show under
    /// its two ends. A press and hold on the arc or the names, or a sentence without the amounts, shows the exact
    /// amounts. In the halo form the summary button under the arch keeps its own press and menu. The tick shows
    /// today's place in a period in progress. A tap opens the detail, as the summary does.
    ///
    /// The halo form draws the arc around `inner`, the caption and the figure, so that the two are one object. It
    /// shows without totals too: an arc with no light is a month with no complete totals. The band form draws the
    /// arc alone and shows only with totals.
    struct NativeOverviewHeroFlow<Inner: View>: View {
        let flow: NativeOverviewHeroTotals?
        let query: NativeOverviewQuery
        let mood: LumenMood
        /// The sentence does not give the amounts, so they always show.
        let amounts: Bool
        let form: LumenArcForm
        let onOpen: () -> Void
        @ViewBuilder let inner: Inner
        /// A press and hold on the arc shows the exact amounts until the finger lifts.
        @State private var held = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .caption) private var legendDot: CGFloat = 8

        /// Today's day and the day count of the period, only while the period contains today. A date count only.
        private var periodDay: (day: Int, days: Int)? {
            let period = query.period
            let days = period.start.days(to: period.end) + 1
            guard flow != nil, period.contains(query.today), days > 1 else { return nil }
            return (period.start.days(to: query.today) + 1, days)
        }

        var body: some View {
            let day = periodDay
            let arc = LumenHeroArc(
                spentShare: flow?.spentShare ?? 0, today: day.map { Double($0.day) / Double($0.days) }, mood: mood,
                form: form, refill: query.period)
            return VStack(alignment: .leading, spacing: 8) {
                if form == .halo {
                    inner.background { touch(arc) }
                    touch(names(day))
                } else {
                    touch(
                        VStack(alignment: .leading, spacing: 8) {
                            arc
                            names(day)
                        })
                }
            }
            .nativeResultHaptic(.selection, when: held)
        }

        /// The names under the arc, or their height without totals, so the hero keeps its height when the totals
        /// come or go.
        @ViewBuilder private func names(_ day: (day: Int, days: Int)?) -> some View {
            if let flow {
                VStack(alignment: .leading, spacing: 8) { labels(flow, day: day) }
            } else {
                legendItem(.spending).hidden()
            }
        }

        /// The touch area of the flow: a tap opens the detail, and a press and hold shows the exact amounts.
        /// The summary button already speaks the totals; this area repeats them for sight and touch only.
        private func touch(_ area: some View) -> some View {
            area
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                // A tap before the long press keeps the page scroll free when a swipe starts on the arc.
                .onTapGesture { onOpen() }
                .onLongPressGesture(minimumDuration: 0.25) {
                    held = flow != nil
                } onPressingChanged: { pressing in
                    if !pressing { held = false }
                }
                .accessibilityHidden(true)
        }

        @ViewBuilder private func labels(_ flow: NativeOverviewHeroTotals, day: (day: Int, days: Int)?) -> some View {
            let reveals = amounts || held
            if textSize.isAccessibilitySize {
                // At an accessibility text size the stacked amounts are tall, and the sentence above already
                // says them, so only the names show; a sentence without them shows the amounts.
                if amounts { flowAmounts(flow) } else { flowLegend(day: nil) }
                if let day { dayText(day) }
            } else {
                ZStack(alignment: .topLeading) {
                    flowAmounts(flow).opacity(reveals ? 1 : 0)
                    flowLegend(day: day).opacity(reveals ? 0 : 1)
                }
                .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: reveals)
                // The legend carries the day; amounts that always show take its place, so the day goes under.
                if amounts, let day { dayText(day) }
            }
        }

        /// The color of the head of the lit part of the arc: the spending.
        private var lit: Color { mood.arc(tint: Lumen.tint(palette))[1] }

        /// The names of the two parts of the arc at its two ends, with today's day between them when it fits.
        private func flowLegend(day: (day: Int, days: Int)?) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack {
                    legendItem(.spending)
                    Spacer(minLength: 12)
                    if let day {
                        dayText(day).fixedSize()
                        Spacer(minLength: 12)
                    }
                    legendItem(.income)
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        legendItem(.spending)
                        Spacer(minLength: 12)
                        legendItem(.income)
                    }
                    if let day { dayText(day) }
                }
            }
        }

        private func legendItem(_ side: LumenHeroSide) -> some View {
            HStack(spacing: 6) {
                legendDot(side)
                Text(side == .income ? "Income" : "Spent", bundle: .module)
                    .font(.subheadline.weight(.medium)).foregroundStyle(Lumen.secondaryInk)
            }
        }

        /// The spending dot is lit, as its part of the arc; the income dot is a ring in the track ink, so the two
        /// differ in shape and not only in color.
        @ViewBuilder private func legendDot(_ side: LumenHeroSide) -> some View {
            if side == .spending {
                Circle().fill(lit).frame(width: legendDot, height: legendDot)
            } else {
                Circle().strokeBorder(Lumen.secondaryInk, lineWidth: 1.5).frame(width: legendDot, height: legendDot)
            }
        }

        private func flowAmounts(_ flow: NativeOverviewHeroTotals) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    flowSide(.spending, money: flow.spending, estimated: flow.spendingEstimated)
                    Spacer(minLength: 12)
                    flowSide(.income, money: flow.income, estimated: flow.incomeEstimated)
                }
                VStack(alignment: .leading, spacing: 6) {
                    flowSide(.spending, money: flow.spending, estimated: flow.spendingEstimated)
                    flowSide(.income, money: flow.income, estimated: flow.incomeEstimated)
                }
            }
        }

        /// The name and the amount of one part. At an accessibility text size the amount goes under the name, so the
        /// figure keeps its full width.
        private func flowSide(_ side: LumenHeroSide, money: Money, estimated: Bool) -> some View {
            let name = HStack(alignment: .firstTextBaseline, spacing: 6) {
                legendDot(side)
                Text(side == .income ? "Income" : "Spent", bundle: .module)
                    .font(.subheadline.weight(.medium)).foregroundStyle(Lumen.secondaryInk)
            }
            let amount = LumenMoneyText(money: money, size: .row, estimated: estimated)
            return Group {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        name
                        amount
                    }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        name
                        amount
                    }
                }
            }
        }

        private func dayText(_ day: (day: Int, days: Int)) -> some View {
            Text("Day \(day.day) of \(day.days)", bundle: .module)
                .font(.caption.weight(.medium))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(Lumen.secondaryInk)
        }
    }
#endif
