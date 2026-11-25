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
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.colorSchemeContrast) private var contrast
        @State private var revealed: Set<FinancialDate>?
        @State private var showAnnotations = true
        @State private var reveal = NativeOverviewChartReveal()
        @GestureState private var lensCenter: CGPoint?
        @ScaledMetric(relativeTo: .caption) private var outlierLabelHeight: CGFloat = 20
        @ScaledMetric(relativeTo: .caption2) private var calloutHeight: CGFloat = 28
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
            guard !hidden else { return 0 }
            if textSize.isAccessibilitySize { return values.contains(where: { $0 > upper }) ? outlierLabelHeight : 0 }
            return calloutHeight
        }

        private var flatLight: Bool {
            reduceTransparency || contrast == .increased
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
                    NativeOverviewDayScrubber(
                        days: snapshot.days.filter(\.canSelect), selection: $selection, parts: parts, tint: tint)
                }
            }
            .task(id: displayedDay) { await loadParts() }
            .task(
                id: RevealInput(
                    generation: motion.generation(of: .overTime), period: snapshot.query.period, hidden: hidden,
                    reduceMotion: reduceMotion)
            ) {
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
                    RuleMark(y: .value("Average", OverviewPresentation.geometry(average)))
                        .lineStyle(.init(lineWidth: 1, lineCap: .round, dash: [2, 4]))
                        .foregroundStyle(colors.neutral.opacity(displayedDay == nil ? 1 : 0.5))
                        .annotation(position: .overlay, alignment: .trailing) {
                            if !textSize.isAccessibilitySize {
                                LumenChartCallout(color: colors.neutral.opacity(0.6)) {
                                    Text.shell("avg").foregroundStyle(OverviewColors.secondaryLabel)
                                }
                                .padding(.trailing, 4)
                            }
                        }
                }
            }
            .chartYScale(domain: lower...upper)
            .chartOverlay { proxy in outlierBreaks(proxy) }
            .compositingGroup()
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
                AxisMarks(values: weekStarts) { _ in
                    AxisGridLine(stroke: .init(lineWidth: 0.5, lineCap: .round, dash: [1, 3]))
                        .foregroundStyle(colors.ink.opacity(contrast == .increased ? 0.4 : 0.2))
                }
                AxisMarks(values: axisDates) { value in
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
        private struct RevealInput: Hashable {
            let generation: Int
            let period: FinancialDateRange
            let hidden: Bool
            let reduceMotion: Bool
        }

        private func revealColumns() async {
            let plays = reveal.plays(
                .overTime, motion: motion, period: snapshot.query.period, allowed: !reduceMotion && !hidden)
            guard plays else {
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
            } catch {}
        }

        private var yAxisValues: [Double] {
            guard !hidden else { return [0, 1] }
            let below = Int((lower / step).rounded(.up))
            return (below...Int((upper / step).rounded())).map { Double($0) * step }
        }

        private func startsWeek(_ day: NativeOverviewDay) -> Bool {
            let monday = try? FinancialDate(year: 1970, month: 1, day: 5)
            let weekday = monday.map { (($0.days(to: day.date) % 7 + 7) % 7) + 1 }
            return weekday == snapshot.query.firstWeekday
        }

        private var axisDates: [Date] {
            snapshot.days.filter { day in
                if textSize.isAccessibilitySize {
                    return day.date == snapshot.query.period.start || day.date == snapshot.query.today
                }
                return day.date == snapshot.query.period.start || day.date == snapshot.query.today
                    || startsWeek(day)
            }.compactMap { NativeFinancialDay.display($0.date) }
        }

        private var weekStarts: [Date] {
            snapshot.days.filter { $0.date != snapshot.query.period.start && startsWeek($0) }
                .compactMap { NativeFinancialDay.display($0.date) }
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

        var step: Double {
            let rough = (scale - lower) / (textSize.isAccessibilitySize ? 1 : 3)
            guard rough > 1, rough.isFinite else { return 1 }
            let magnitude = pow(10, (log10(rough)).rounded(.down))
            return [1, 2, 2.5, 5, 10].map { $0 * magnitude }.first { $0 >= rough } ?? rough
        }

        var upper: Double {
            hidden ? 1 : (scale / step).rounded(.up) * step
        }

        var columnWidth: MarkDimension {
            .ratio(0.62)
        }

        @ChartContentBuilder func column(_ day: NativeOverviewDay, date: Date) -> some ChartContent {
            let factor = revealed == nil || revealed?.contains(day.date) == true ? 1.0 : 0.0
            let value = OverviewPresentation.geometry(day.netSpending)
            let selected = displayedDay == day.date
            if !hidden, day.canSelect, showAnnotations, selected || day.date == snapshot.query.today {
                RectangleMark(
                    x: .value("Day", date, unit: .day), yStart: .value("Expense", lower),
                    yEnd: .value("Expense", upper), width: .ratio(0.92)
                )
                .cornerRadius(6).foregroundStyle(Lumen.daySlot(tint, lit: selected, flat: flatLight))
                .accessibilityHidden(true)
            }
            if hidden || !day.canSelect || !day.complete {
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
                    .cornerRadius(100).foregroundStyle(Lumen.columnFill(displayedDay == day.date ? tint : colors.ink))
                    .opacity(displayedDay == nil || displayedDay == day.date ? 1 : 0.28)
                    .accessibilityLabel(Text(date, format: .dateTime.day().month()))
                    .accessibilityValue(Text(verbatim: day.spokenAmount(locale: locale)))
                }
                if value > upper, showAnnotations { outlierMarks(day, date: date, selected: selected) }
                if day.income.value.isPositive, showAnnotations {
                    PointMark(x: .value("Day", date, unit: .day), y: .value("Expense", 0))
                        .offset(y: 7).foregroundStyle(colors.positive)
                        .symbol { incomeDot(day) }
                        .accessibilityLabel(Text.shell("Income"))
                }
                if selected { leader(day, date: date, value: value) }
            }
        }

        func outlierBreaks(_ proxy: ChartProxy) -> some View {
            GeometryReader { geometry in
                if let anchor = proxy.plotFrame, showAnnotations, !hidden {
                    let plot = geometry[anchor]
                    ForEach(snapshot.days.filter { $0.canSelect && $0.complete }, id: \.date) { day in
                        if OverviewPresentation.geometry(day.netSpending) > upper,
                            let date = NativeFinancialDay.display(day.date),
                            let start = proxy.position(forX: date),
                            let end = proxy.position(
                                forX: Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date)
                        {
                            Rectangle().frame(width: end - start, height: 2.5)
                                .position(x: plot.minX + (start + end) / 2, y: plot.minY + 8)
                                .blendMode(.destinationOut)
                        }
                    }
                }
            }
            .allowsHitTesting(false).accessibilityHidden(true)
        }

        @ChartContentBuilder func outlierMarks(
            _ day: NativeOverviewDay, date: Date, selected: Bool
        ) -> some ChartContent {
            if !selected || textSize.isAccessibilitySize {
                PointMark(x: .value("Day", date, unit: .day), y: .value("Expense", upper))
                    .symbolSize(0).annotation(
                        position: .top, spacing: 4,
                        overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                    ) {
                        outlierLabel(day)
                    }
            }
        }

        @ChartContentBuilder func leader(_ day: NativeOverviewDay, date: Date, value: Double) -> some ChartContent {
            RuleMark(
                x: .value("Day", date, unit: .day),
                yStart: .value("Expense", min(max(value, 0), upper)), yEnd: .value("Expense", upper)
            )
            .lineStyle(.init(lineWidth: 1, lineCap: .round))
            .foregroundStyle(tint.opacity(0.55)).accessibilityHidden(true)
            .annotation(
                position: .top, spacing: 2, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
            ) {
                if !textSize.isAccessibilitySize {
                    LumenChartCallout(color: tint) { Text(verbatim: day.peakText(locale: locale)) }.accessibilityHidden(
                        true)
                }
            }
        }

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
            Text(verbatim: day.peakText(locale: locale))
                .font(
                    textSize.isAccessibilitySize
                        ? .system(size: accessibleCalloutSize, weight: .semibold) : .caption.weight(.semibold)
                )
                .monospacedDigit()
                .accessibilityLabel(Text(verbatim: day.spokenAmount(locale: locale)))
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
    }
#endif
