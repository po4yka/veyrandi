#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?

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
                .gesture(touch(reserve))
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
            .onChange(of: pace.days.count) { selection = nil }
            .onChange(of: hidden) { selection = nil }
        }

        private var spoken: String {
            let localizer = Localizer(locale: locale)
            guard !hidden else { return localizer("Amounts are hidden") }
            guard let day else { return NativeBudgetPaceText.summary(pace, locale: locale) }
            let date =
                NativeFinancialDay.display(day.day)?.formatted(.dateTime.day().month(.wide).year().locale(locale)) ?? ""
            var parts = [date, NativeBudgetPaceText.spoken(day.cumulativeFigure, locale: locale)]
            if let margin = pace.margin(after: day) {
                parts.append(
                    day.isOver
                        ? NativeBudgetPaceText.over(margin, locale: locale, spoken: true)
                        : NativeBudgetPaceText.left(margin, locale: locale, spoken: true))
            }
            return parts.joined(separator: ", ")
        }

        private func touch(_ reserve: LumenReserve) -> some Gesture {
            SpatialTapGesture().onEnded { tap in
                let touched = index(at: tap.location.x, in: reserve)
                select(touched == selection ? nil : touched)
            }
            .exclusively(
                before: LongPressGesture(minimumDuration: 0.25)
                    .sequenced(before: DragGesture(minimumDistance: 0))
                    .onChanged { value in
                        if case .second(true, let drag?) = value {
                            select(index(at: drag.location.x, in: reserve, held: true))
                        }
                    }
                    .onEnded { _ in select(nil) }
            )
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
            withAnimation(reduceMotion ? Motion.fade : Motion.select) { selection = next }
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
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if fraction >= 0.25 { date(pace.period.start) }
                if fraction < 0.25 { today }
                Spacer(minLength: 8)
                if fraction >= 0.25, fraction <= 0.75 {
                    today
                    Spacer(minLength: 8)
                }
                if fraction > 0.75 { today } else { date(pace.period.end) }
            }
            .font(.footnote).foregroundStyle(OverviewColors.secondaryLabel)
            .accessibilityHidden(true)
        }

        private var today: some View {
            Text.shell("Today").foregroundStyle(Color.primary)
        }

        @ViewBuilder private func date(_ day: FinancialDate) -> some View {
            if let date = NativeFinancialDay.display(day) {
                Text(date, format: .dateTime.day().month().locale(locale))
            }
        }
    }

    struct NativeBudgetReserveReadout: View {
        let day: NativeBudgetPace.Day
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !hidden, let spending = NativeBudgetFigure(day.spending) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if let date = NativeFinancialDay.display(day.day) {
                        Text(date, format: .dateTime.day().month(.wide).locale(locale)).foregroundStyle(Color.primary)
                    }
                    Spacer(minLength: 8)
                    Text.shell("Spent").foregroundStyle(Lumen.secondaryInk)
                    LumenMoneyText(money: spending.money, size: .row, estimated: spending.isEstimated)
                }
                .font(.subheadline)
                .accessibilityHidden(true)
            }
        }
    }
#endif
