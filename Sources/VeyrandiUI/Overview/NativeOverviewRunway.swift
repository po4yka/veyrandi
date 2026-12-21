#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewRunway: View {
        @Binding var selection: FinancialDate?
        let selectable: Set<FinancialDate>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.layoutDirection) private var layoutDirection
        @State private var filled = false
        @State private var width: CGFloat = 0

        private var days: [NativePlannedDay] {
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate) else { return [] }
            return NativePlannedCalendar.runwayIfAvailable(in: book, today: today) ?? []
        }

        var body: some View {
            let days = self.days
            if let first = days.first, let last = days.last {
                let current = active(days)
                let text = NativePlannedText(locale: locale, hidden: hidden)
                let weights = NativeRunwayWeights(days: days, hidden: hidden)
                let names = LumenWeekday.names(firstWeekday: 1, locale: locale, abbreviated: width >= 14 * 32)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 2) {
                        ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                            NativeRunwayColumn(
                                day: day, initial: names[NativeStoryMonth.weekday(of: day.date) - 1],
                                isToday: index == 0,
                                isSelected: day.date == current, isDimmed: current != nil && day.date != current,
                                weight: weights.day[index], parts: weights.parts[index], filled: filled, order: index
                            )
                        }
                    }
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.width
                    } action: {
                        width = $0
                    }
                    .contentShape(.rect)
                    .gesture(touch(days))
                    .nativeScrubHaptic(current)
                    .onAppear { filled = true }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: label(days, first: first, last: last, text: text)))
                    .accessibilityValue(Text(verbatim: value(days, today: first.date, text: text)))
                    .accessibilityAdjustableAction { direction in adjust(direction, days: days) }
                    .accessibilityIdentifier("native.overview.upcoming.runway")
                    if let day = days.first(where: { $0.date == current }) {
                        readout(day, text: text).transition(.opacity)
                    }
                }
            }
        }

        private func readout(_ day: NativePlannedDay, text: NativePlannedText) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    readoutDate(day, text: text)
                    Spacer(minLength: 8)
                    readoutTotal(day, text: text)
                }
                VStack(alignment: .leading, spacing: 2) {
                    readoutDate(day, text: text)
                    readoutTotal(day, text: text)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.fill.quaternary, in: .rect(cornerRadius: Lumen.innerRadius, style: .continuous))
            .accessibilityHidden(true)
        }

        private func readoutDate(_ day: NativePlannedDay, text: NativePlannedText) -> some View {
            Text(verbatim: text.date(day.date)).font(Font.allo(.subheadline, weight: .medium)).foregroundStyle(.primary)
        }

        @ViewBuilder private func readoutTotal(_ day: NativePlannedDay, text: NativePlannedText) -> some View {
            if let total = text.total(day) {
                Text(verbatim: total)
                    .font(Font.allo(.subheadline, weight: .medium).monospacedDigit())
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func touch(_ days: [NativePlannedDay]) -> some Gesture {
            SpatialTapGesture().onEnded { tap in
                if let touched = day(at: tap.location.x, in: days) { toggle(touched) }
            }
            .exclusively(
                before: LongPressGesture(minimumDuration: 0.25)
                    .sequenced(before: DragGesture(minimumDistance: 0))
                    .onChanged { value in
                        if case .second(true, let drag?) = value { scrub(to: drag.location.x, in: days) }
                    }
            )
        }

        private func index(at position: CGFloat, count: Int) -> Int? {
            guard width > 0, count > 0 else { return nil }
            let index = min(max(Int(position / (width / CGFloat(count))), 0), count - 1)
            return layoutDirection == .rightToLeft ? count - 1 - index : index
        }

        private func day(at position: CGFloat, in days: [NativePlannedDay]) -> NativePlannedDay? {
            index(at: position, count: days.count).map { days[$0] }
        }

        private func scrub(to position: CGFloat, in days: [NativePlannedDay]) {
            guard let touched = index(at: position, count: days.count) else { return }
            let due = days.indices.filter { canSelect(days[$0]) }
            guard let nearest = due.min(by: { abs($0 - touched) < abs($1 - touched) }) else { return }
            let next = days[nearest].date
            guard next != selection else { return }
            withAnimation(reduceMotion ? Motion.fade : Motion.select) { selection = next }
        }

        private func value(_ days: [NativePlannedDay], today: FinancialDate, text: NativePlannedText) -> String {
            days.first { $0.date == active(days) }.map { text.tileLabel($0, today: today) } ?? ""
        }

        private func canSelect(_ day: NativePlannedDay) -> Bool {
            !day.items.isEmpty && selectable.contains(day.date)
        }

        private func active(_ days: [NativePlannedDay]) -> FinancialDate? {
            days.first { $0.date == selection && canSelect($0) }?.date
        }

        private func toggle(_ day: NativePlannedDay) {
            let next = !canSelect(day) || selection == day.date ? nil : day.date
            withAnimation(reduceMotion ? Motion.fade : Motion.select) { selection = next }
        }

        private func adjust(_ direction: AccessibilityAdjustmentDirection, days: [NativePlannedDay]) {
            let due = days.filter(canSelect).map(\.date)
            guard !due.isEmpty else { return }
            let index = active(days).flatMap { due.firstIndex(of: $0) }
            switch direction {
            case .increment: selection = index.map { due[min($0 + 1, due.count - 1)] } ?? due.first
            case .decrement: selection = index.flatMap { $0 > 0 ? due[$0 - 1] : nil }
            @unknown default: break
            }
        }

        private func label(
            _ days: [NativePlannedDay], first: NativePlannedDay, last: NativePlannedDay, text: NativePlannedText
        ) -> String {
            let localizer = Localizer(locale: locale)
            let range = localizer("\(text.shortDate(first.date)) to \(text.shortDate(last.date))")
            let busy = days.filter { !$0.items.isEmpty }.map { text.tileLabel($0, today: first.date) }
            return ([localizer("Next 14 days") + ", " + range] + busy).joined(separator: "; ")
        }
    }

    private struct NativeRunwayWeights {
        let day: [Double]
        let parts: [[Double]]

        private static let floor = 0.3

        init(days: [NativePlannedDay], hidden: Bool) {
            let amounts = days.flatMap(\.items).filter { !$0.isIncome }.compactMap(\.amount)
            let counts = Dictionary(amounts.map { ($0.currency, 1) }, uniquingKeysWith: +)
            let currency = counts.max { ($0.value, $1.key.code) < ($1.value, $0.key.code) }?.key
            func magnitude(_ item: NativePlannedItem) -> Double {
                guard !hidden, !item.isIncome, let money = item.amount, money.currency == currency else { return 0 }
                return abs(NativeChartValue.plotted(money))
            }
            let item = days.map { $0.items.map(magnitude) }
            let sums = item.map { $0.reduce(0, +) }
            let heaviest = sums.max() ?? 0
            day = zip(days, sums).map { day, sum in
                guard !day.items.isEmpty else { return 0 }
                guard heaviest > 0, sum > 0 else { return hidden ? 0.6 : Self.floor }
                return Self.floor + (1 - Self.floor) * sum / heaviest
            }
            parts = zip(days, item).map { day, values in
                let sum = values.reduce(0, +)
                guard sum > 0 else { return day.items.map { _ in 1 / Double(day.items.count) } }
                let shares = values.map { max($0 / sum, 0.12) }
                let total = shares.reduce(0, +)
                return shares.map { $0 / total }
            }
        }
    }

    private struct NativeRunwayColumn: View {
        let day: NativePlannedDay
        let initial: String
        let isToday: Bool
        let isSelected: Bool
        let isDimmed: Bool
        let weight: Double
        let parts: [Double]
        let filled: Bool
        let order: Int
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .caption2) private var barHeight: CGFloat = 64
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .caption2) private var numberSide: CGFloat = 22

        var body: some View {
            VStack(spacing: 6) {
                Text(verbatim: initial)
                    .font(Font.allo(.footnote, weight: isToday ? .medium : .regular)).lineLimit(1).minimumScaleFactor(
                        0.8
                    )
                    .foregroundStyle(isToday ? AnyShapeStyle(.primary) : AnyShapeStyle(Lumen.secondaryInk))
                bar
                number
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: Lumen.innerRadius * 0.7, style: .continuous)
                        .fill(.tint.opacity(contrast == .increased ? 0.22 : 0.12))
                        .transition(.opacity)
                }
            }
            .contentShape(.rect)
        }

        private var bar: some View {
            let width: CGFloat = 12
            let height = max(barHeight * weight, day.items.isEmpty ? 0 : width)
            let gap: CGFloat = 1.5
            let segments = max(height - gap * CGFloat(day.items.count - 1), 0)
            return ZStack(alignment: .bottom) {
                if day.items.isEmpty {
                    Circle().fill(.fill.secondary).frame(width: 4, height: 4)
                } else {
                    VStack(spacing: gap) {
                        ForEach(Array(zip(day.items, parts).enumerated()).reversed(), id: \.offset) { _, pair in
                            Rectangle().fill(color(pair.0)).frame(height: max(segments * pair.1, 1))
                        }
                    }
                    .frame(width: width, height: height)
                    .overlay { LumenColumnLight() }
                    .clipShape(.rect(cornerRadius: Lumen.barRadius, style: .continuous))
                    .scaleEffect(x: 1, y: grown ? (isSelected && !reduceMotion ? 1.06 : 1) : 0.02, anchor: .bottom)
                    .opacity(filled ? (isDimmed ? (contrast == .increased ? 0.7 : 0.4) : 1) : 0)
                    .animation(entrance, value: filled)
                }
            }
            .frame(height: barHeight * 1.06, alignment: .bottom)
        }

        private var grown: Bool { filled || reduceMotion }

        private var entrance: Animation {
            if reduceMotion { return Motion.fade }
            return Motion.settle(Motion.long).delay(Motion.seconds(Motion.stagger) * 2 * Double(order))
        }

        private func color(_ item: NativePlannedItem) -> Color {
            NativeEntityStyle(hidden ? .uncategorized : item.identity, hideCategory: hidden).disc
        }

        private var number: some View {
            Text(verbatim: String(day.date.day))
                .font(Font.allo(.footnote, weight: isToday || isSelected ? .medium : .regular).monospacedDigit())
                .foregroundStyle(
                    isToday
                        ? AnyShapeStyle(ShellTint.ink(for: palette))
                        : AnyShapeStyle(isSelected ? Color.primary : Lumen.secondaryInk)
                )
                .lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: numberSide).frame(height: numberSide)
                .background { if isToday { Capsule().fill(.tint) } }
        }
    }

    enum NativeUpcomingDay {
        static func relative(_ date: FinancialDate, today: FinancialDate?, locale: Locale) -> String? {
            guard let today else { return nil }
            let offset = today.days(to: date)
            guard (-1...6).contains(offset) else { return nil }
            let formatter = RelativeDateTimeFormatter()
            formatter.locale = locale
            formatter.dateTimeStyle = .named
            formatter.unitsStyle = .full
            formatter.formattingContext = .beginningOfSentence
            return formatter.localizedString(from: DateComponents(day: offset))
        }
    }
#endif
