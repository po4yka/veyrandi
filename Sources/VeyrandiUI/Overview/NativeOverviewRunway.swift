#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Overview Upcoming runway (DESIGN.md section 5): fourteen day columns from today under the weekday initials.
    /// A due day carries a lit bar in the colors of its items; the bar height shows the weight of the day, and a day
    /// with no item shows a dot. Today has a filled day number. A tap selects a due day; a press and hold, then a
    /// drag, moves the selection to the nearest due day. The selected day shows its date and its total under the
    /// columns, and the card then shows the rows of that day. The columns are one accessibility element with an
    /// adjustable action; the rows under it stay the exact equivalent. Hidden mode keeps the schedule and gives each
    /// due day the same height and no color.
    struct NativeOverviewRunway: View {
        @Binding var selection: FinancialDate?
        /// The days that have rows in the card. A due day outside this set shows its bar but takes no selection,
        /// so that a selected day never shows the rows of other days.
        let selectable: Set<FinancialDate>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.layoutDirection) private var layoutDirection
        /// False until the first appearance, so that the bars rise once.
        @State private var filled = false
        /// The width of the columns, for the day under a touch.
        @State private var width: CGFloat = 0

        private var days: [NativePlannedDay] {
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return [] }
            return (try? NativePlannedCalendar.runway(in: book, today: today)) ?? []
        }

        var body: some View {
            let days = self.days
            if let first = days.first, let last = days.last {
                let current = active(days)
                let text = NativePlannedText(locale: locale, hidden: hidden)
                let weights = NativeRunwayWeights(days: days, hidden: hidden)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 2) {
                        ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                            NativeRunwayColumn(
                                day: day, initial: initial(day.date), isToday: index == 0,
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

        /// The date of the selected day and the exact total of its planned items. VoiceOver reads the same facts in
        /// the value of the columns.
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
            Text(verbatim: text.date(day.date)).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
        }

        @ViewBuilder private func readoutTotal(_ day: NativePlannedDay, text: NativePlannedText) -> some View {
            if let total = text.total(day) {
                Text(verbatim: total)
                    .font(.subheadline.weight(.medium).monospacedDigit())
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }

        /// A tap selects the day under it. A press and hold, then a drag, scrubs from one due day to the next; the
        /// vertical scroll of the page keeps a plain drag.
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

        /// The selection follows the finger to the nearest day that has rows, so a scrub never shows an empty day.
        private func scrub(to position: CGFloat, in days: [NativePlannedDay]) {
            guard let touched = index(at: position, count: days.count) else { return }
            let due = days.indices.filter { canSelect(days[$0]) }
            guard let nearest = due.min(by: { abs($0 - touched) < abs($1 - touched) }) else { return }
            let next = days[nearest].date
            guard next != selection else { return }
            withAnimation(reduceMotion ? Motion.fade : Motion.select) { selection = next }
        }

        /// The selected due day for VoiceOver, or nothing.
        private func value(_ days: [NativePlannedDay], today: FinancialDate, text: NativePlannedText) -> String {
            days.first { $0.date == active(days) }.map { text.tileLabel($0, today: today) } ?? ""
        }

        private func canSelect(_ day: NativePlannedDay) -> Bool {
            !day.items.isEmpty && selectable.contains(day.date)
        }

        /// The stored selection while it is still a selectable day of the runway; a recorded payment or a new day
        /// ends it.
        private func active(_ days: [NativePlannedDay]) -> FinancialDate? {
            days.first { $0.date == selection && canSelect($0) }?.date
        }

        private func toggle(_ day: NativePlannedDay) {
            let next = !canSelect(day) || selection == day.date ? nil : day.date
            withAnimation(reduceMotion ? Motion.fade : Motion.select) { selection = next }
        }

        /// VoiceOver moves the selection from one due day to the next.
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

        private func initial(_ date: FinancialDate) -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            return calendar.veryShortStandaloneWeekdaySymbols[NativeStoryMonth.weekday(of: date) - 1]
        }

        /// "Next 14 days, 24 Sep to 7 Oct" and then each day with an item, its count, and its total.
        private func label(
            _ days: [NativePlannedDay], first: NativePlannedDay, last: NativePlannedDay, text: NativePlannedText
        ) -> String {
            let localizer = Localizer(locale: locale)
            let range = localizer("\(text.shortDate(first.date)) to \(text.shortDate(last.date))")
            let busy = days.filter { !$0.items.isEmpty }.map { text.tileLabel($0, today: first.date) }
            return ([localizer("Next 14 days") + ", " + range] + busy).joined(separator: "; ")
        }
    }

    /// The bar geometry of the runway. A `Double` here is a layout hint only; no figure comes from it.
    /// Only items in the most frequent currency have a weight, because amounts in two currencies do not compare.
    private struct NativeRunwayWeights {
        /// The bar height of each day, from 0 (no item) to 1 (the heaviest day).
        let day: [Double]
        /// The share of each item in the bar of its day; the shares of a day add up to 1.
        let parts: [[Double]]

        /// The smallest bar of a due day, so that a small payment stays visible.
        private static let floor = 0.3

        init(days: [NativePlannedDay], hidden: Bool) {
            let amounts = days.flatMap(\.items).compactMap(\.amount)
            let counts = Dictionary(amounts.map { ($0.currency, 1) }, uniquingKeysWith: +)
            // The currency code breaks a tie, so that the heights do not change from launch to launch.
            let currency = counts.max { ($0.value, $1.key.code) < ($1.value, $0.key.code) }?.key
            func magnitude(_ item: NativePlannedItem) -> Double {
                guard !hidden, let money = item.amount, money.currency == currency else { return 0 }
                return abs((money.amount.decimalValue as NSDecimalNumber).doubleValue)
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
                // An item without a weight keeps a thin part, so that its color still shows.
                let shares = values.map { max($0 / sum, 0.12) }
                let total = shares.reduce(0, +)
                return shares.map { $0 / total }
            }
        }
    }

    /// One runway day: the weekday initial, the bar, and the day number. Today has a filled day number; the
    /// selection has a tint cell, and the other days step back while a day is selected.
    private struct NativeRunwayColumn: View {
        let day: NativePlannedDay
        let initial: String
        let isToday: Bool
        let isSelected: Bool
        /// Another day is selected.
        let isDimmed: Bool
        let weight: Double
        let parts: [Double]
        let filled: Bool
        let order: Int
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .caption2) private var barHeight: CGFloat = 64
        @ScaledMetric(relativeTo: .caption2) private var numberSide: CGFloat = 22

        var body: some View {
            VStack(spacing: 6) {
                Text(verbatim: initial)
                    .font(.caption2.weight(isToday ? .bold : .medium))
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
            // The parts share the height that the gaps between them leave.
            let gap: CGFloat = 1.5
            let segments = max(height - gap * CGFloat(day.items.count - 1), 0)
            return ZStack(alignment: .bottom) {
                if day.items.isEmpty {
                    // A day with no item keeps its place on the line of days.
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

        /// Reduce Motion shows the bars at their height at once and fades them in.
        private var grown: Bool { filled || reduceMotion }

        private var entrance: Animation {
            if reduceMotion { return Motion.fade }
            return Motion.settle(Motion.long).delay(Motion.seconds(Motion.stagger) * 2 * Double(order))
        }

        private func color(_ item: NativePlannedItem) -> Color {
            NativeEntityStyle(hidden ? .uncategorized : item.identity, hideCategory: hidden).disc
        }

        /// Today is the one filled day number, as a calendar marks the current day.
        private var number: some View {
            Text(verbatim: String(day.date.day))
                .font(.caption2.weight(isToday || isSelected ? .bold : .medium).monospacedDigit())
                .foregroundStyle(
                    isToday
                        ? AnyShapeStyle(Lumen.card)
                        : AnyShapeStyle(isSelected ? Color.primary : Lumen.secondaryInk)
                )
                .lineLimit(1).minimumScaleFactor(0.8)
                // The column can be narrower than the number frame; the disc then fits the column.
                .frame(maxWidth: numberSide).frame(height: numberSide)
                .background { if isToday { Circle().fill(.primary) } }
        }
    }

    /// The relative name of a near day: "Today", "Tomorrow", "In 3 days". A day a week or more away has none.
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
