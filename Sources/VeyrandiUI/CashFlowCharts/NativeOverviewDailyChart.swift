#if os(iOS)
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewShadowColumn: Identifiable {
        let date: Date
        let value: Double
        var id: Date { date }
    }

    struct NativeOverviewDailyChart: View {
        let snapshot: NativeOverviewSnapshot
        @Binding var selection: FinancialDate?
        @Binding var preview: FinancialDate?
        @Environment(NativeLedgerSession.self) private var ledger
        @Binding var parts: [NativeOverviewCategory]
        var motion: NativeOverviewChartMotion
        var shadow = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.colorSchemeContrast) private var contrast
        @State var revealed: Set<FinancialDate>?
        @State var dailyTime: NativeOverviewDailyTime?
        @Figures var figures
        @State var showAnnotations = true
        @State private var reveal = NativeOverviewChartReveal()
        @State private var lensCenter: CGPoint?
        @ScaledMetric(relativeTo: .caption) private var outlierLabelHeight: CGFloat = 20
        @ScaledMetric(relativeTo: .caption2) private var calloutHeight: CGFloat = 28
        @ScaledMetric(relativeTo: .body) var accessibleCalloutSize: CGFloat = 8.5
        @ScaledMetric(relativeTo: .footnote) var bracketHeight: CGFloat = 30
        @Environment(\.marksImportedHistory) private var marksImportedHistory
        @State var bracketLabelWidth: CGFloat = 0
        @Environment(\.amountsHidden) var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) var locale
        @Environment(\.dynamicTypeSize) var textSize
        @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 190
        var displayedDay: FinancialDate? {
            preview ?? selection
        }

        var colors: OverviewColors {
            .init(palette: palette)
        }

        var tint: Color {
            Lumen.tint(palette)
        }

        var values: [Double] {
            snapshot.days.filter { $0.canSelect && $0.complete }.map(plotted)
        }

        var lower: Double {
            hidden ? 0 : min(0, values.min() ?? 0)
        }

        var annotationInset: CGFloat {
            guard !hidden else { return 0 }
            if textSize.isAccessibilitySize { return values.contains(where: { $0 > upper }) ? outlierLabelHeight : 0 }
            return calloutHeight
        }

        var flatLight: Bool {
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
                    .animation(
                        ledger.justSaved && !reduceMotion && !hidden ? Motion.settle() : nil, value: snapshot.days)
                if !hidden {
                    NativeOverviewDayScrubber(
                        days: snapshot.days.filter(\.canSelect), selection: $selection, parts: parts,
                        tint: ShellTint.solid(for: palette),
                        figures: chartFigures)
                }
            }
            .task(id: displayedDay) { await loadParts() }
            .task(id: timeInput) {
                dailyTime = NativeOverviewDailyTime(days: snapshot.days, figures: figures)
            }
            .task(
                id: RevealInput(
                    generation: motion.generation(of: .overTime), period: snapshot.query.period, hidden: hidden,
                    reduceMotion: reduceMotion)
            ) {
                await revealColumns()
            }
            .modifier(NativeOverviewShadowScroll(shown: shadow))
        }

        var plot: some View {
            let marks = NativeImportedHistoryMarks(days: snapshot.days, marks: marksImportedHistory, hidden: hidden)
            let accessibility = NativeOverviewChartAccessibility(
                days: snapshot.days, currency: snapshot.query.reportingCurrency, locale: locale, hidden: hidden,
                imported: marks.days, time: currentTime, figures: chartFigures)
            return Chart {
                ForEach(shadowColumns) { column in
                    RectangleMark(
                        x: .value("Day", column.date, unit: .day), yStart: .value("Expense", 0),
                        yEnd: .value("Expense", min(max(column.value, 0), upper)), width: .ratio(0.86)
                    )
                    .cornerRadius(4)
                    .foregroundStyle(colors.ink.opacity(contrast == .increased ? 0.26 : 0.13))
                    .accessibilityHidden(true)
                }
                ForEach(snapshot.days, id: \.date) { day in
                    if let date = NativeFinancialDay.display(day.date) {
                        column(day, date: date, marked: marks.days.contains(day.date))
                    }
                }
                if let average = averagePlotted, showAnnotations {
                    RuleMark(y: .value("Average", average))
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
            .chartOverlay { proxy in importedMarks(proxy, marks: marks) }
            .chartOverlay { proxy in outlierBreaks(proxy) }
            .compositingGroup()
            .scrubLens(at: hidden ? nil : lensCenter)
            .nativeScrubHaptic(lensCenter == nil ? nil : selectedDate.wrappedValue)
            .chartOverlay { proxy in touch(proxy) }
            .chartOverlay { proxy in NativeOverviewChartHover(proxy: proxy, snapshot: snapshot, preview: $preview) }
            .chartXAxis {
                AxisMarks(values: weekStarts) { _ in
                    AxisGridLine(stroke: .init(lineWidth: 0.5, lineCap: .round, dash: [1, 3]))
                        .foregroundStyle(colors.ink.opacity(contrast == .increased ? 0.4 : 0.2))
                }
                AxisMarks(values: axisDates) { value in
                    let isToday = value.as(Date.self).flatMap(NativeFinancialDay.from) == snapshot.query.today
                    AxisValueLabel(verticalSpacing: 12) {
                        if let date = value.as(Date.self) {
                            Text(date, format: .dateTime.day())
                                .fontWeight(isToday ? .medium : .regular)
                                .foregroundStyle(isToday ? tint : OverviewColors.secondaryLabel)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: yAxisValues) { value in
                    AxisGridLine(stroke: .init(lineWidth: 0.5)).foregroundStyle(colors.ink.opacity(0.12))
                    AxisValueLabel {
                        if let currentTime, let plotted = value.as(Double.self) {
                            Text(verbatim: currentTime.axis.label(plotted, locale: locale))
                        } else if let amount = value.as(Decimal.self) {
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
            .padding(.top, annotationInset + (marks.runs.isEmpty ? 0 : bracketHeight))
            .accessibilityRepresentation {
                VStack {
                    ForEach(accessibility.days, id: \.id) { day in
                        Text(verbatim: day.label).accessibilityValue(Text(verbatim: day.value))
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(verbatim: accessibility.title))
            .accessibilityValue(Text(verbatim: accessibility.summary))
            .accessibilityAddTraits(.isImage)
            .accessibilityChartDescriptor(accessibility)
            .accessibilityIdentifier("native.overview.dailyChart")
            .accessibilityHidden(hidden)
        }

        private func touch(_ proxy: ChartProxy) -> some View {
            GeometryReader { geometry in
                let select: (CGPoint) -> Void = { point in
                    guard let plot = proxy.plotFrame else { return }
                    selectedDate.wrappedValue = proxy.value(atX: point.x - geometry[plot].minX, as: Date.self)
                }
                Color.clear.contentShape(.rect)
                    .gesture(SpatialTapGesture().onEnded { select($0.location) })
                    .gesture(
                        LumenHold { point in
                            lensCenter = point
                            select(point)
                        } ended: {
                            lensCenter = nil
                        })
            }
            .environment(\.layoutDirection, .leftToRight)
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
            let weekday = FinancialDate.ifValid(year: 1970, month: 1, day: 5)
                .map { (($0.days(to: day.date) % 7 + 7) % 7) + 1 }
            return weekday == snapshot.query.firstWeekday
        }

        private var axisDates: [Date] {
            snapshot.days.filter { day in
                day.date == snapshot.query.period.start || day.date == snapshot.query.today
                    || (!textSize.isAccessibilitySize && startsWeek(day))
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
            let result: [NativeOverviewCategory]
            do {
                result = try await offMainActor {
                    try NativeOverviewProjection.categories(on: selection, read: read, query: query)
                }
            } catch { return }
            if !Task.isCancelled, displayedDay == selection, ledger.financialRead?.basis == read.basis {
                parts = result
            }
        }

        var timeInput: NativeOverviewDailyTime.Input {
            .init(days: snapshot.days, figures: figures)
        }

        var currentTime: NativeOverviewDailyTime? {
            dailyTime.flatMap { $0.input == timeInput ? $0 : nil }
        }

        var chartFigures: FigureRenderer {
            currentTime == nil ? figures.inMoney : figures
        }

        func plotted(_ day: NativeOverviewDay) -> Double {
            currentTime?.plotted[day.date] ?? OverviewPresentation.geometry(day.netSpending)
        }

        var averagePlotted: Double? {
            guard let average else { return nil }
            let money = OverviewPresentation.geometry(average)
            guard let currentTime else { return money }
            return currentTime.axis.plotted(money * currentTime.hoursPerMoney)
        }

        var average: ExactQuantity? {
            guard !hidden, snapshot.report.value?.flowTotalsComplete == true else { return nil }
            return snapshot.report.value?.totals.averageDailySpending
        }

        var shadowColumns: [NativeOverviewShadowColumn] {
            guard shadow, !hidden, let days = snapshot.month?.shadowDays, currentTime?.hoursPerMoney ?? 1 > 0
            else { return [] }
            let start = snapshot.query.period.start
            return days.compactMap { day in
                guard
                    let date = FinancialDate.ifValid(year: start.year, month: start.month, day: day.date.day),
                    snapshot.query.period.contains(date), let shown = NativeFinancialDay.display(date)
                else { return nil }
                let money = OverviewPresentation.geometry(day.netSpending)
                let value = currentTime.map { $0.axis.plotted(money * $0.hoursPerMoney) } ?? money
                return NativeOverviewShadowColumn(date: shown, value: value)
            }
        }

        func shouldSplit(_ day: NativeOverviewDay) -> Bool {
            displayedDay == day.date && !parts.isEmpty && day.netSpending.value.isPositive
                && parts.allSatisfy { $0.complete && !$0.amount.value.isNegative }
        }
    }
#endif
