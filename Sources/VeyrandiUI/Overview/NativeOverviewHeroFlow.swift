#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The complete month totals that the hero current shows.
    struct NativeOverviewHeroTotals {
        let income: Money
        let spending: Money
        let incomeEstimated: Bool
        let spendingEstimated: Bool
        /// The categories of the spending with their colors, as the Categories strip groups them; empty when a
        /// share is not known. The threads that go out take these colors.
        var spent: [LumenHeroPart] = []
        /// The spending as a part of the income, for the speed of the current only. Spending with no income is
        /// more than the income.
        var pace: Double {
            let income = OverviewPresentation.geometry(income)
            let spending = OverviewPresentation.geometry(spending)
            return income > 0 ? spending / income : (spending > 0 ? 1.5 : 0)
        }
        /// The threads of the difference, for the geometry of the current only.
        var litThreads: Int {
            LumenHeroThreads.lit(
                income: OverviewPresentation.geometry(income), spending: OverviewPresentation.geometry(spending))
        }
    }

    /// The income and spending of the hero. The current shows the difference as its lit threads; the names show
    /// under its two ends, the income at the leading end. A press and hold on the current or the names, or a
    /// sentence without the amounts, shows the exact amounts. A tap opens the detail, as the summary does.
    ///
    /// The current shows without totals too, with no light: a month with no complete totals. The hero keeps its
    /// height when the totals come or go.
    struct NativeOverviewHeroFlow: View {
        let flow: NativeOverviewHeroTotals?
        let query: NativeOverviewQuery
        let mood: LumenMood
        /// The sentence does not give the amounts, so they always show.
        let amounts: Bool
        let onOpen: () -> Void
        /// A press and hold on the current shows the exact amounts until the finger lifts.
        @State private var held = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        /// Today's day and the day count of the period, only while the period contains today. A date count only.
        private var periodDay: (day: Int, days: Int)? {
            let period = query.period
            let days = period.start.days(to: period.end) + 1
            guard flow != nil, period.contains(query.today), days > 1 else { return nil }
            return (period.start.days(to: query.today) + 1, days)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenHeroCurrent(
                    lit: flow?.litThreads ?? 0, mood: flow == nil ? .neutral : mood, pace: flow?.pace ?? 0,
                    spent: flow?.spent ?? [], pressed: held, refill: query.period
                )
                // The summary button speaks the totals; the drawing repeats them for sight only.
                .accessibilityHidden(true)
                if let flow {
                    VStack(alignment: .leading, spacing: 8) { labels(flow, day: periodDay) }
                } else {
                    // The height of the names, so the hero keeps its height when the totals come or go.
                    name(.income).hidden()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            // A tap before the long press keeps the page scroll free when a swipe starts on the current.
            .onTapGesture { onOpen() }
            .onLongPressGesture(minimumDuration: 0.25) {
                held = flow != nil
            } onPressingChanged: { pressing in
                if !pressing { held = false }
            }
            .nativeResultHaptic(.selection, when: held)
        }

        @ViewBuilder private func labels(_ flow: NativeOverviewHeroTotals, day: (day: Int, days: Int)?) -> some View {
            let reveals = amounts || held
            if textSize.isAccessibilitySize {
                // At an accessibility text size the stacked amounts are tall, and the sentence above already
                // says them, so only the names show; a sentence without them shows the amounts.
                if amounts { flowAmounts(flow) } else { flowNames(day: nil) }
                if let day { dayText(day) }
            } else {
                ZStack(alignment: .topLeading) {
                    // Each text on the screen has its accessibility element; the layer that does not show has none.
                    flowAmounts(flow).opacity(reveals ? 1 : 0).accessibilityHidden(!reveals)
                    flowNames(day: day).opacity(reveals ? 0 : 1).accessibilityHidden(reveals)
                }
                .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: reveals)
                // The names carry the day; amounts that always show take its place, so the day goes under.
                if amounts, let day { dayText(day) }
            }
        }

        /// The names of the two ends of the current, with today's day between them when it fits.
        private func flowNames(day: (day: Int, days: Int)?) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack {
                    name(.income)
                    Spacer(minLength: 12)
                    if let day {
                        dayText(day).fixedSize()
                        Spacer(minLength: 12)
                    }
                    name(.spending)
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        name(.income)
                        Spacer(minLength: 12)
                        name(.spending)
                    }
                    if let day { dayText(day) }
                }
            }
            // One VoiceOver stop for the names: the summary button already speaks their totals.
            .accessibilityElement(children: .combine)
        }

        /// The place of a name tells its end of the current, so a name needs no mark.
        private func name(_ side: LumenHeroSide) -> some View {
            Text(side == .income ? "Income" : "Spent", bundle: .module)
                .font(.subheadline.weight(.medium)).foregroundStyle(Lumen.secondaryInk)
        }

        private func flowAmounts(_ flow: NativeOverviewHeroTotals) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    flowSide(.income, money: flow.income, estimated: flow.incomeEstimated)
                    Spacer(minLength: 12)
                    flowSide(.spending, money: flow.spending, estimated: flow.spendingEstimated)
                }
                VStack(alignment: .leading, spacing: 6) {
                    flowSide(.income, money: flow.income, estimated: flow.incomeEstimated)
                    flowSide(.spending, money: flow.spending, estimated: flow.spendingEstimated)
                }
            }
        }

        /// The name and the amount of one side. At an accessibility text size the amount goes under the name, so
        /// the figure keeps its full width.
        private func flowSide(_ side: LumenHeroSide, money: Money, estimated: Bool) -> some View {
            let amount = LumenMoneyText(money: money, size: .row, estimated: estimated)
            return Group {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        name(side)
                        amount
                    }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        name(side)
                        amount
                    }
                }
            }
            .accessibilityElement(children: .combine)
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
