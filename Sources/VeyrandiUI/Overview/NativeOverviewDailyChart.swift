#if os(iOS)
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewDailyChart: View {
        let snapshot: NativeOverviewSnapshot
        @Binding var selection: FinancialDate?
        @Binding var preview: FinancialDate?
        @Environment(NativeLedgerSession.self) private var ledger
        @Binding var parts: [NativeOverviewCategory]
        var motion: NativeOverviewChartMotion
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var revealed: Set<FinancialDate>?
        @State private var showAnnotations = true
        @GestureState private var lensCenter: CGPoint?
        @ScaledMetric(relativeTo: .caption) private var outlierLabelHeight: CGFloat = 20
        @ScaledMetric(relativeTo: .body) private var accessibleCalloutSize: CGFloat = 8.5
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 190
        private var displayedDay: FinancialDate? {
            preview ?? selection
        }

        private var colors: OverviewColors {
            .init(palette: palette)
        }

        /// The palette tint marks the selected day and today (docs/design/overview-visual-foundation.md).
        private var tint: Color {
            Color(ShellTint.assetName(for: palette), bundle: .module)
        }

        private var values: [Double] {
            snapshot.days.filter { $0.canSelect && $0.complete }.map { OverviewPresentation.geometry($0.netSpending) }
        }

        private var lower: Double {
            hidden ? 0 : min(0, values.min() ?? 0)
        }

        private var annotationInset: CGFloat {
            !hidden && values.contains(where: { $0 > upper }) ? outlierLabelHeight : 0
        }

        private var selectedDate: Binding<Date?> {
            .init(
                get: { selection.flatMap(NativeFinancialDay.display) },
                set: { value in
                    guard let value, let day = NativeFinancialDay.from(value),
                        snapshot.days.contains(where: { $0.date == day && $0.canSelect })
                    else { return }
                    selection = day
                }
            )
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                plot
                if !hidden {
                    accessibleSelection
                }
            }
            .task(id: displayedDay) { await loadParts() }
            .task(id: [motion.generation(of: .overTime), hidden ? 1 : 0, reduceMotion ? 1 : 0]) {
                await revealColumns()
            }
        }

        private var plot: some View {
            let accessibility = NativeOverviewChartAccessibility(
                days: snapshot.days, currency: snapshot.query.reportingCurrency, locale: locale, hidden: hidden)
            return Chart {
                ForEach(snapshot.days, id: \.date) { day in
                    if let date = NativeFinancialDay.display(day.date) {
                        column(day, date: date)
                    }
                }
                if let average, showAnnotations {
                    // A calm rule: short dashes in the neutral ink, under the columns of a selection.
                    RuleMark(y: .value("Average", OverviewPresentation.geometry(average)))
                        .lineStyle(.init(lineWidth: 1, lineCap: .round, dash: [2, 4]))
                        .foregroundStyle(colors.neutral.opacity(displayedDay == nil ? 1 : 0.5))
                        .annotation(position: .overlay, alignment: .trailing) {
                            if !textSize.isAccessibilitySize {
                                Text.shell("avg").font(.caption2.weight(.semibold))
                                    .foregroundStyle(OverviewColors.secondaryLabel)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(Lumen.card, in: Capsule())
                                    .overlay { Capsule().strokeBorder(colors.neutral.opacity(0.6), lineWidth: 1) }
                                    .padding(.trailing, 4)
                            }
                        }
                }
            }
            .chartYScale(domain: lower...upper)
            .scrubLens(at: hidden ? nil : lensCenter)
            .chartXSelection(value: selectedDate)
            .nativeScrubHaptic(lensCenter == nil ? nil : selectedDate.wrappedValue)
            .chartGesture { proxy in
                SpatialTapGesture().onEnded { proxy.selectXValue(at: $0.location.x) }
                    .exclusively(
                        before: LongPressGesture(minimumDuration: 0.25)
                            .sequenced(before: DragGesture(minimumDistance: 0))
                            .updating($lensCenter) { value, state, _ in
                                if case .second(true, let drag?) = value { state = drag.location }
                            }
                            .onChanged { value in
                                if case .second(true, let drag?) = value {
                                    proxy.selectXValue(at: drag.location.x)
                                }
                            }
                    )
            }
            .chartOverlay { proxy in NativeOverviewChartHover(proxy: proxy, snapshot: snapshot, preview: $preview) }
            .chartXAxis {
                AxisMarks(values: axisDates) { value in
                    // Today is the one axis label in the tint, so the person finds the current day at a glance.
                    let isToday = value.as(Date.self).flatMap(NativeFinancialDay.from) == snapshot.query.today
                    AxisValueLabel {
                        if let date = value.as(Date.self) {
                            Text(date, format: .dateTime.day())
                                .fontWeight(isToday ? .semibold : .regular)
                                .foregroundStyle(isToday ? tint : OverviewColors.secondaryLabel)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: yAxisValues) { value in
                    AxisGridLine(stroke: .init(lineWidth: 0.5)).foregroundStyle(colors.ink.opacity(0.12))
                    AxisValueLabel {
                        if let amount = value.as(Decimal.self) {
                            // A negative amount uses the minus sign, as every other amount (Localizer.money).
                            Text(
                                verbatim: amount.formatted(
                                    .currency(code: snapshot.query.reportingCurrency.code)
                                        .locale(locale).precision(.fractionLength(0))
                                ).replacingOccurrences(of: "-", with: "\u{2212}"))
                        }
                    }.foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .chartXAxis(textSize.isAccessibilitySize ? .hidden : .automatic)
            .chartYAxis(hidden || textSize.isAccessibilitySize ? .hidden : .automatic)
            .frame(height: hidden && textSize.isAccessibilitySize ? 112 : min(plotHeight, 320))
            .padding(.top, annotationInset)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: accessibility.title))
            .accessibilityValue(Text(verbatim: accessibility.summary))
            .accessibilityAddTraits(.isImage)
            .accessibilityChartDescriptor(accessibility)
            .accessibilityIdentifier("native.overview.dailyChart")
            .accessibilityHidden(hidden)
        }

    }

    extension NativeOverviewDailyChart {
        private func revealColumns() async {
            let requested = motion.take(.overTime)
            guard requested, !reduceMotion, !hidden else {
                revealed = nil; showAnnotations = true
                return
            }
            revealed = []; showAnnotations = false
            defer { revealed = nil; showAnnotations = true }
            do {
                for day in snapshot.days where day.canSelect {
                    try Task.checkCancellation()
                    withAnimation(Motion.settle()) { _ = revealed?.insert(day.date) }
                    try await Task.sleep(for: Motion.stagger)
                }
                try await Task.sleep(for: Motion.medium)
                withAnimation(Motion.fade) { showAnnotations = true }
            } catch { /* A new input or hidden mode shows the final chart immediately. */  }
        }

        private var yAxisValues: [Double] {
            guard !hidden else { return [0, 1] }
            let below = Int((lower / step).rounded(.up))
            return (below...Int((upper / step).rounded())).map { Double($0) * step }
        }

        private var axisDates: [Date] {
            snapshot.days.filter { day in
                if textSize.isAccessibilitySize {
                    return day.date == snapshot.query.period.start || day.date == snapshot.query.today
                }
                let monday = try? FinancialDate(year: 1970, month: 1, day: 5)
                let weekday = monday.map { (($0.days(to: day.date) % 7 + 7) % 7) + 1 }
                return day.date == snapshot.query.period.start || day.date == snapshot.query.today
                    || weekday == snapshot.query.firstWeekday
            }.compactMap { NativeFinancialDay.display($0.date) }
        }

        private func loadParts() async {
            parts = []
            guard let selection = displayedDay, let read = ledger.financialRead, read.basis == snapshot.basis else {
                return
            }
            let query = snapshot.query
            let task = Task.detached(priority: .userInitiated) {
                try NativeOverviewProjection.categories(on: selection, read: read, query: query)
            }
            let result = try? await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }
            if !Task.isCancelled, displayedDay == selection, ledger.financialRead?.basis == read.basis {
                parts = result ?? []
            }
        }

        private var average: ExactQuantity? {
            guard !hidden, snapshot.report.value?.flowTotalsComplete == true else { return nil }
            return snapshot.report.value?.totals.averageDailySpending
        }

        private func shouldSplit(_ day: NativeOverviewDay) -> Bool {
            displayedDay == day.date && !parts.isEmpty && day.netSpending.value.isPositive
                && parts.allSatisfy { $0.complete && !$0.amount.value.isNegative }
        }
    }

    private extension NativeOverviewDailyChart {
        /// The value the scale fits: the largest day, or the next largest day when the largest is more than twice it.
        var scale: Double {
            if hidden {
                return 1
            }
            let positive = values.filter { $0 > 0 }.sorted(by: >)
            guard let first = positive.first else { return 1 }
            if positive.count > 1, first > positive[1] * 2 {
                let mean = average.map(OverviewPresentation.geometry) ?? 0
                return max(max(positive[1], mean), 1)
            }
            return max(first, 1)
        }

        /// The axis step: 1, 2, 2.5, or 5 times a power of ten, near a third of the plotted range (all of it at
        /// larger text), and at least one whole unit, because the labels show whole units.
        var step: Double {
            let rough = (scale - lower) / (textSize.isAccessibilitySize ? 1 : 3)
            guard rough > 1, rough.isFinite else { return 1 }
            let magnitude = pow(10, (log10(rough)).rounded(.down))
            return [1, 2, 2.5, 5, 10].map { $0 * magnitude }.first { $0 >= rough } ?? rough
        }

        /// The top of the plot: the scale rounded up to a whole step, so the top gridline has a label. Without a loss
        /// day the step is less than two thirds of the scale, so a day above twice
        /// the scale reaches the top with a break.
        var upper: Double {
            hidden ? 1 : (scale / step).rounded(.up) * step
        }

        /// A capsule column is 62% of its day slot wide.
        var columnWidth: MarkDimension {
            .ratio(0.62)
        }

        @ChartContentBuilder func column(_ day: NativeOverviewDay, date: Date) -> some ChartContent {
            let factor = revealed == nil || revealed?.contains(day.date) == true ? 1.0 : 0.0
            let value = OverviewPresentation.geometry(day.netSpending)
            if hidden || !day.canSelect || !day.complete {
                // A ghost stub: the day has no value to show yet (after today), or amounts are hidden.
                BarMark(x: .value("Day", date, unit: .day), y: .value("Expense", upper * 0.03), width: columnWidth)
                    .cornerRadius(100).foregroundStyle(colors.ink.opacity(0.10)).accessibilityHidden(true)
            } else {
                if shouldSplit(day) {
                    splitColumn(day, date: date, fit: min(1, upper / value) * factor)
                } else {
                    BarMark(
                        x: .value("Day", date, unit: .day), y: .value("Expense", min(value, upper) * factor),
                        width: columnWidth
                    )
                    // A radius larger than half the width gives a capsule.
                    .cornerRadius(100).foregroundStyle(Lumen.columnFill(displayedDay == day.date ? tint : colors.ink))
                    .opacity(displayedDay == nil || displayedDay == day.date ? 1 : 0.28)
                    .accessibilityLabel(Text(date, format: .dateTime.day().month()))
                    .accessibilityValue(Text(verbatim: amount(day)))
                }
                if value > upper, showAnnotations {
                    // The break: a cut in the surface color near the top of the clipped column.
                    RectangleMark(
                        xStart: .value("Day", date),
                        xEnd: .value("Day", Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date),
                        y: .value("Expense", upper), height: .fixed(2.5)
                    )
                    .offset(y: 8).foregroundStyle(Lumen.card).accessibilityHidden(true)
                    PointMark(x: .value("Day", date, unit: .day), y: .value("Expense", upper))
                        .symbolSize(0).annotation(
                            position: .top, spacing: 4,
                            overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                        ) {
                            outlierLabel(day)
                        }
                }
                if day.income.value.isPositive, showAnnotations {
                    PointMark(x: .value("Day", date, unit: .day), y: .value("Expense", 0))
                        .offset(y: 7).foregroundStyle(colors.positive)
                        .symbol { incomeDot(day) }
                        .accessibilityLabel(Text.shell("Income"))
                }
                if displayedDay == day.date {
                    // The guide drops from the top of the plot to the top of the selected column.
                    RuleMark(
                        x: .value("Day", date, unit: .day),
                        yStart: .value("Expense", min(max(value, 0), upper)), yEnd: .value("Expense", upper)
                    )
                    .lineStyle(.init(lineWidth: 1, lineCap: .round))
                    .foregroundStyle(tint.opacity(0.55)).accessibilityHidden(true)
                }
            }
        }

        /// The selected day split into its categories, largest at the bottom. Each part is its own capsule with a
        /// small gap of the card surface, so the parts read as separate beads of one column.
        @ChartContentBuilder func splitColumn(_ day: NativeOverviewDay, date: Date, fit: Double) -> some ChartContent {
            let gap = upper * 0.012
            let heights = parts.map { OverviewPresentation.geometry($0.amount) * fit }
            ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                let start = heights.prefix(index).reduce(0, +)
                let height = heights[index]
                BarMark(
                    x: .value("Day", date, unit: .day),
                    yStart: .value("Expense", start + (index == 0 ? 0 : min(gap, height / 2))),
                    yEnd: .value("Expense", start + height), width: columnWidth
                )
                .cornerRadius(100)
                .foregroundStyle(OverviewColors.category(part))
            }
        }

        func outlierLabel(_ day: NativeOverviewDay) -> some View {
            Text(verbatim: peak(day))
                .font(
                    textSize.isAccessibilitySize
                        ? .system(size: accessibleCalloutSize, weight: .semibold) : .caption.weight(.semibold)
                )
                .monospacedDigit()
                .accessibilityLabel(Text(verbatim: amount(day)))
        }

        /// The visible callout of a clipped column, in whole units as the axis. The readout keeps the exact value.
        func peak(_ day: NativeOverviewDay) -> String {
            guard day.complete, let amount = OverviewPresentation.money(day.netSpending) else {
                return Localizer(locale: locale)("Unavailable")
            }
            let text = amount.amount.decimalValue.formatted(
                .currency(code: amount.currency.code).locale(locale).precision(.fractionLength(0)))
            return (day.isEstimated ? "≈\u{00A0}" : "") + text
        }

        func incomeDot(_ day: NativeOverviewDay) -> some View {
            // swiftlint:disable:next native_spacing_scale - a dot inset, not spacing.
            Circle().fill(colors.positive).frame(width: 5, height: 5).padding(3)
                .overlay {
                    if displayedDay == day.date {
                        Circle().stroke(colors.positive, lineWidth: 1)
                    }
                }
        }

        var accessibleSelection: some View {
            let days = snapshot.days.filter(\.canSelect)
            return Group {
                if !days.isEmpty {
                    // The slider sits under the plot as its day scrubber; its label stays for VoiceOver.
                    Slider(
                        value: Binding(
                            get: { Double(days.firstIndex { $0.date == selection } ?? 0) },
                            set: { selection = days[min(days.count - 1, max(0, Int($0)))].date }
                        ), in: 0...Double(max(1, days.count - 1)), step: 1
                    ) {
                        Text.shell("Select a day")
                    }
                    .labelsHidden().tint(tint)
                    .accessibilityValue(Text(verbatim: selectedLabel(days)))
                    .accessibilityIdentifier("native.overview.daySelection")
                }
            }
        }

        func selectedLabel(_ days: [NativeOverviewDay]) -> String {
            guard let day = days.first(where: { $0.date == selection }) ?? days.first,
                let date = NativeFinancialDay.display(day.date)
            else { return "" }
            let categoryParts = parts.compactMap { part -> String? in
                guard part.complete, let money = OverviewPresentation.money(part.amount) else { return nil }
                return (part.name ?? Localizer(locale: locale)("Uncategorized")) + ", "
                    + OverviewPresentation.spoken(money, estimated: part.isEstimated, locale: locale)
            }
            return ([date.formatted(.dateTime.locale(locale).day().month()), amount(day)] + categoryParts)
                .joined(separator: ", ")
        }

        func amount(_ day: NativeOverviewDay) -> String {
            guard day.complete, let amount = OverviewPresentation.money(day.netSpending) else {
                return Localizer(locale: locale)("Unavailable")
            }
            return OverviewPresentation.spoken(amount, estimated: day.isEstimated, locale: locale)
        }
    }
#endif
