#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension LumenReserve {
        init(pace: NativeBudgetPace) {
            let days = pace.period.start.days(to: pace.period.end) + 1
            let even = pace.even?.line.map(\.value) ?? []
            self.init(
                limit: pace.limit?.plotted ?? 0, days: days, spent: pace.days.map(\.plotted),
                even: even.count == days ? even : [])
        }
    }

    extension LumenHeroMood {
        init(pace: NativeBudgetPace) {
            if pace.isOver {
                self = .deficit
            } else if case .ahead = pace.even?.status {
                self = .neutral
            } else {
                self = .surplus
            }
        }
    }

    struct NativeBudgetReserve: View {
        let pace: NativeBudgetPace
        @Binding var selection: Int?
        @State private var width: CGFloat = 0
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.layoutDirection) private var direction
        @GestureState private var dragging = false
        #if DEBUG && targetEnvironment(simulator)
            @State private var scrubValues: [String] = []
        #endif
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Figures private var figures

        private var reserve: LumenReserve { LumenReserve(pace: pace) }
        private var day: NativeBudgetPace.Day? {
            selection.flatMap { pace.days.indices.contains($0) ? pace.days[$0] : nil }
        }

        var body: some View {
            let reserve = reserve
            VStack(alignment: .leading, spacing: 8) {
                LumenReserveMark(
                    reserve: reserve, mood: LumenHeroMood(pace: pace), cut: day == nil ? nil : selection,
                    afterSave: ledger?.justSaved == true
                )
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    width = $0
                }
                .contentShape(.rect)
                .gesture(
                    SpatialTapGesture().onEnded { tap in
                        let touched = index(at: tap.location.x, in: reserve)
                        select(touched == selection ? nil : touched)
                    }
                    .exclusively(before: scrub(reserve))
                )
                .nativeScrubHaptic(selection)
                if !textSize.isAccessibilitySize, pace.today != nil {
                    NativeBudgetReserveAxis(pace: pace, fraction: reserve.fraction)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Cumulative spending"))
            .accessibilityValue(Text(verbatim: spoken))
            .accessibilityAdjustableAction { adjust($0) }
            .accessibilityIdentifier("native.planning.lead.reserve")
            #if DEBUG && targetEnvironment(simulator)
                .onChange(of: selection) {
                    if LumenLaunchArgument.traceMotion, dragging, day != nil, !hidden {
                        scrubValues.append(spoken)
                    }
                }
                .background {
                    if LumenLaunchArgument.traceMotion, !hidden, !dragging, !scrubValues.isEmpty {
                        Color.clear.accessibilityElement()
                        .accessibilityIdentifier("native.test.scrub")
                        .accessibilityValue(Text(verbatim: scrubValues.joined(separator: "|")))
                    }
                }
            #endif
            .onChange(of: dragging) { if !dragging { selection = nil } }
            .onChange(of: pace.period) { selection = nil }
            .onChange(of: pace.days.count) { selection = nil }
            .onChange(of: hidden) { selection = nil }
        }

        private var spoken: String {
            let localizer = Localizer(locale: locale)
            guard !hidden else { return localizer("Amounts are hidden") }
            guard let day else { return NativeBudgetPaceText.summary(pace, locale: locale) }
            let date =
                NativeFinancialDay.display(day.day)?.formatted(.dateTime.day().month(.wide).year().locale(locale)) ?? ""
            if let today = ledger?.financialDay(referenceDate),
                let times = figures.block({ basis in
                    guard let time = basis.budget(pace, today: today, after: day) else { return nil }
                    let left = time.left
                    let margin = pace.margin(after: day)
                    return FigureBlock(entries: [
                        FigureEntry(
                            hours: time.spent, money: day.cumulative.value, as: .level,
                            estimated: day.cumulativeFigure.isEstimated, phrase: true),
                        NativeBudgetPaceText.margin(
                            left, money: NativeBudgetPaceText.signed(margin, over: day.isOver),
                            estimated: margin?.isEstimated == true),
                    ])
                })
            {
                let margin = NativeBudgetPaceText.status(times[1], over: times[1].hours.isNegative, locale: locale)
                return [date, times[0].spoken, margin.spoken].joined(separator: ", ")
            }
            var parts = [date, NativeBudgetPaceText.spoken(day.cumulativeFigure, locale: locale)]
            if let margin = pace.margin(after: day) {
                parts.append(
                    day.isOver
                        ? NativeBudgetPaceText.over(margin, locale: locale, spoken: true)
                        : NativeBudgetPaceText.left(margin, locale: locale, spoken: true))
            }
            return parts.joined(separator: ", ")
        }

        private func scrub(_ reserve: LumenReserve) -> some Gesture {
            LongPressGesture(minimumDuration: 0.25)
                .sequenced(before: DragGesture(minimumDistance: 0))
                .updating($dragging) { value, active, _ in
                    if case .second(true, _) = value { active = true }
                }
                .onChanged { value in
                    if case .second(true, let drag?) = value {
                        select(index(at: drag.location.x, in: reserve, held: true))
                    }
                }
        }

        private func index(at position: CGFloat, in reserve: LumenReserve, held: Bool = false) -> Int? {
            guard !hidden, width > 0, reserve.days > 0, reserve.elapsed > 0 else { return nil }
            let part = min(max(position / width, 0), 1)
            let place = direction == .rightToLeft ? 1 - part : part
            let index = min(Int(place * CGFloat(reserve.days)), reserve.days - 1)
            if held { return min(index, reserve.elapsed - 1) }
            return index < reserve.elapsed ? index : nil
        }

        private func select(_ next: Int?) {
            guard next != selection else { return }
            selection = next
        }

        private func adjust(_ direction: AccessibilityAdjustmentDirection) {
            guard !hidden, let last = pace.days.indices.last else { return }
            let now = min(selection ?? last, last)
            switch direction {
            case .increment: selection = now >= last ? nil : now + 1
            case .decrement: selection = max(now - 1, 0)
            @unknown default: break
            }
        }
    }

    private struct NativeBudgetReserveAxis: View {
        let pace: NativeBudgetPace
        let fraction: Double
        @Environment(\.locale) private var locale

        var body: some View {
            NativeBudgetReserveAxisLayout(fraction: fraction) {
                date(pace.period.start).opacity(fraction >= 0.3 ? 1 : 0)
                Text.shell("Today").foregroundStyle(Color.primary)
                date(pace.period.end).opacity(fraction <= 0.7 ? 1 : 0)
            }
            .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
            .accessibilityHidden(true)
        }

        private func date(_ day: FinancialDate) -> Text {
            guard let date = NativeFinancialDay.display(day) else { return Text(verbatim: "") }
            return Text(date, format: .dateTime.day().month().locale(locale))
        }
    }

    private struct NativeBudgetReserveAxisLayout: Layout {
        let fraction: Double

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let height = subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            return CGSize(width: proposal.width ?? 0, height: height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            guard subviews.count == 3 else { return }
            let today = subviews[1].sizeThatFits(.unspecified).width
            let place = bounds.minX + bounds.width * fraction - today / 2
            let free = max(bounds.maxX - today, bounds.minX)
            subviews[0].place(at: bounds.origin, anchor: .topLeading, proposal: .unspecified)
            subviews[1].place(
                at: CGPoint(x: min(max(place, bounds.minX), free), y: bounds.minY), anchor: .topLeading,
                proposal: .unspecified)
            subviews[2].place(
                at: CGPoint(x: bounds.maxX, y: bounds.minY), anchor: .topTrailing, proposal: .unspecified)
        }
    }

    struct NativeBudgetReserveReadout: View {
        let pace: NativeBudgetPace
        let day: NativeBudgetPace.Day
        let today: FinancialDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            if !hidden, let spending = day.spendingFigure {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if let date = NativeFinancialDay.display(day.day) {
                        Text(date, format: .dateTime.day().month(.wide).locale(locale)).foregroundStyle(Color.primary)
                    }
                    Spacer(minLength: 8)
                    Text.shell("Spent").foregroundStyle(Lumen.secondaryInk)
                    LumenMoneyText(
                        money: spending.money, size: .row, estimated: spending.isEstimated,
                        time: figures.block({ basis in
                            basis.budget(pace, today: today, after: day).map {
                                FigureBlock(entries: [
                                    FigureEntry(
                                        hours: $0.spending, money: day.spending.value, as: .level,
                                        estimated: spending.isEstimated)
                                ])
                            }
                        })?.first?.text)
                }
                .font(Font.allo(.subheadline))
                .accessibilityHidden(true)
            }
        }
    }
#endif
