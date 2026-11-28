#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewHeroTotals {
        let income: Money
        let spending: Money
        let incomeEstimated: Bool
        let spendingEstimated: Bool
        var spent: [LumenHeroPart] = []
        var life: DifferenceTotals.Life?
        var pace: Double {
            let income = OverviewPresentation.geometry(income)
            let spending = OverviewPresentation.geometry(spending)
            return income > 0 ? spending / income : (spending > 0 ? 1.5 : 0)
        }
        var litThreads: Int {
            LumenHeroThreads.lit(
                income: OverviewPresentation.geometry(income), spending: OverviewPresentation.geometry(spending))
        }
    }

    struct NativeOverviewHeroFlow: View {
        let flow: NativeOverviewHeroTotals?
        let query: NativeOverviewQuery
        let mood: LumenMood
        let amounts: Bool
        let onOpen: () -> Void
        @State private var held = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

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
                .accessibilityHidden(true)
                if let flow {
                    VStack(alignment: .leading, spacing: 8) { labels(flow, day: periodDay) }
                } else {
                    name(.income).hidden()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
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
                if amounts { flowAmounts(flow) } else { flowNames(day: nil) }
                if let day { dayText(day) }
            } else {
                ZStack(alignment: .topLeading) {
                    flowAmounts(flow).opacity(reveals ? 1 : 0).accessibilityHidden(!reveals)
                    flowNames(day: day).opacity(reveals ? 0 : 1).accessibilityHidden(reveals)
                }
                .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: reveals)
                if amounts, let day { dayText(day) }
            }
        }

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
            .accessibilityElement(children: .combine)
        }

        private func name(_ side: LumenHeroSide) -> some View {
            Text(side == .income ? "Income" : "Spent", bundle: .module)
                .font(.subheadline.weight(.medium)).foregroundStyle(Lumen.secondaryInk)
        }

        private func flowAmounts(_ flow: NativeOverviewHeroTotals) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    flowSide(.income, flow)
                    Spacer(minLength: 12)
                    flowSide(.spending, flow)
                }
                VStack(alignment: .leading, spacing: 6) {
                    flowSide(.income, flow)
                    flowSide(.spending, flow)
                }
            }
        }

        @ViewBuilder
        private func flowValue(_ side: LumenHeroSide, _ flow: NativeOverviewHeroTotals) -> some View {
            let estimated = side == .income ? flow.incomeEstimated : flow.spendingEstimated
            if let time = side == .income ? flow.life?.income : flow.life?.expense, flow.life?.difference != nil {
                LumenTimeText(value: time, size: .row, estimated: estimated, signed: false)
            } else {
                LumenMoneyText(
                    money: side == .income ? flow.income : flow.spending, size: .row, estimated: estimated)
            }
        }

        private func flowSide(_ side: LumenHeroSide, _ flow: NativeOverviewHeroTotals) -> some View {
            let amount = flowValue(side, flow)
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
