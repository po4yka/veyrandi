#if os(iOS)
    import Accessibility
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The plot of the budget pace chart (DESIGN.md section 5, Planning): the cumulative
    /// recorded spending as a daily step line in the chart ink, the part above the limit in the negative color, the
    /// limit as a dashed rule, a thin rule at today, a baseline, and the planned-aware even-pace line as a thin
    /// neutral line (owner decision 2026-11-09). There is no area fill. Hidden amounts keep the baseline and two
    /// fixed gridlines on a fixed scale and remove the series, the limit, today, the even pace, the end dot, and
    /// the amount label.
    struct NativeBudgetPacePlot: View {
        let pace: NativeBudgetPace
        /// The compact plot of the main budget card is three quarters of the height of the detail plot.
        var compact = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 150

        private var colors: OverviewColors { .init(palette: palette) }
        /// Hidden amounts use a fixed scale, so the gridlines say nothing about the amounts.
        private var domain: ClosedRange<Double> { hidden ? 0...1 : pace.yDomain }
        private var limitValue: Double { pace.limit?.plotted ?? 0 }
        /// The gridlines of hidden mode, spaced on the fixed scale.
        private static let hiddenGridlines: [Double] = [0.5, 1.0]
        private var todayDate: Date? { pace.today.flatMap(NativeFinancialDay.display) }

        /// The period from its first to its last day; a one-day period keeps a one-day domain.
        private var xDomain: ClosedRange<Date>? {
            guard let first = NativeFinancialDay.display(pace.period.start),
                let last = NativeFinancialDay.display(pace.period.end)
            else { return nil }
            return first...max(last, first.addingTimeInterval(86400))
        }

        var body: some View {
            if let xDomain {
                chart(xDomain)
                    .frame(height: compact ? max(88, plotHeight * 0.75) : max(100, plotHeight))
                    .accessibilityIdentifier("native.chart.budgetPace.plot")
            }
        }

        private func chart(_ xDomain: ClosedRange<Date>) -> some View {
            Chart {
                rules
                if !hidden {
                    evenLine
                    series
                    overParts
                    endDot
                }
            }
            .chartXScale(domain: xDomain)
            .chartYScale(domain: domain)
            .chartXAxis { xAxis }
            .chartXAxis(textSize.isAccessibilitySize ? .hidden : .automatic)
            .chartYAxis { yAxis }
            .chartYAxis(textSize.isAccessibilitySize ? .hidden : .automatic)
            .animation(reduceMotion ? nil : Motion.settle(), value: pace)
            .animation(reduceMotion || hidden ? nil : Motion.fade, value: hidden)
            .accessibilityChartDescriptor(NativeBudgetPaceDescriptor(pace: pace, locale: locale, hidden: hidden))
        }

        /// The baseline, then the dashed limit rule and the thin today rule. Hidden amounts keep the baseline only;
        /// the limit and today rules are guides of the amounts, so they hide with them.
        @ChartContentBuilder private var rules: some ChartContent {
            RuleMark(y: .value("Baseline", 0.0))
                .foregroundStyle(colors.neutral).lineStyle(.init(lineWidth: NativeChartStyle.ruleWidth))
                .accessibilityHidden(true)
            if !hidden {
                RuleMark(y: .value("Limit", limitValue))
                    .foregroundStyle(colors.neutral)
                    .lineStyle(
                        .init(lineWidth: NativeChartStyle.ruleWidth, lineCap: .round, dash: NativeChartStyle.dash)
                    )
                    .accessibilityHidden(true)
                if let todayDate {
                    RuleMark(x: .value("Today", todayDate))
                        .foregroundStyle(colors.neutral).lineStyle(.init(lineWidth: NativeChartStyle.ruleWidth))
                        .accessibilityHidden(true)
                }
            }
        }

        /// The even-pace amount of each day: a planned payment counts in full on its due day and the rest of the
        /// limit spreads by day. The readout carries its value, so the line itself is not spoken.
        @ChartContentBuilder private var evenLine: some ChartContent {
            ForEach(Array((pace.even?.line ?? []).enumerated()), id: \.offset) { _, vertex in
                if let date = NativeFinancialDay.display(vertex.day) {
                    LineMark(
                        x: .value("Date", date), y: .value("Even pace", vertex.value),
                        series: .value("Series", "Even pace")
                    )
                    .interpolationMethod(.linear).foregroundStyle(colors.neutral)
                    .lineStyle(.init(lineWidth: NativeChartStyle.ruleWidth, lineCap: .round))
                    .accessibilityHidden(true)
                }
            }
        }

        /// One point for each day. A day posts at the start of that day, so the step rises on the day of the spend
        /// and the line holds its value through today.
        @ChartContentBuilder private var series: some ChartContent {
            let marked = Set(NativeBudgetPaceText.marked(pace).map(\.day))
            ForEach(pace.days) { day in
                if let date = NativeFinancialDay.display(day.day) {
                    LineMark(
                        x: .value("Date", date), y: .value("Spent", day.plotted), series: .value("Series", "Spent")
                    )
                    .interpolationMethod(.stepEnd).foregroundStyle(colors.ink)
                    .lineStyle(.init(lineWidth: NativeChartStyle.earlierLineWidth, lineCap: .round, lineJoin: .round))
                    .accessibilityHidden(!marked.contains(day.day))
                    .accessibilityLabel(Text(date, format: .dateTime.day().month().year().locale(locale)))
                    .accessibilityValue(
                        Text(verbatim: NativeBudgetPaceText.spoken(day.cumulativeFigure, locale: locale)))
                }
            }
        }

        /// The staircase above the limit, redrawn in the negative color over the ink line. Each part starts at the
        /// limit on the day the line crosses it.
        @ChartContentBuilder private var overParts: some ChartContent {
            ForEach(Array(pace.overRuns.enumerated()), id: \.offset) { index, run in
                ForEach(Array(run.enumerated()), id: \.offset) { _, vertex in
                    if let date = NativeFinancialDay.display(vertex.day) {
                        LineMark(
                            x: .value("Date", date), y: .value("Over", vertex.value),
                            series: .value("Series", "Over \(index)")
                        )
                        .interpolationMethod(.linear).foregroundStyle(colors.negative)
                        .lineStyle(
                            .init(lineWidth: NativeChartStyle.earlierLineWidth, lineCap: .round, lineJoin: .round)
                        )
                        .accessibilityHidden(true)
                    }
                }
            }
        }

        /// The end of the line at today, in the negative color when the budget is over.
        @ChartContentBuilder private var endDot: some ChartContent {
            if let todayDate, let last = pace.days.last, last.day == pace.today {
                PointMark(x: .value("Date", todayDate), y: .value("Spent", last.plotted))
                    .symbol {
                        Circle().fill(pace.isOver ? colors.negative : colors.ink)
                            .frame(width: NativeChartStyle.endDotDiameter, height: NativeChartStyle.endDotDiameter)
                            .overlay { Circle().stroke(.background, lineWidth: 1.5) }
                    }
                    .accessibilityHidden(true)
            }
        }

        /// The first day, today, and the last day of the period, as the axis rule of DESIGN.md names them.
        private var xAxis: some AxisContent {
            AxisMarks(values: axisDates) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        if date == todayDate {
                            Text.shell("Today")
                        } else {
                            Text(date, format: .dateTime.day().month().locale(locale))
                        }
                    }
                }
                .foregroundStyle(OverviewColors.secondaryLabel)
            }
        }

        private var axisDates: [Date] {
            var days = [pace.period.start, pace.period.end]
            if let today = pace.today { days.append(today) }
            return Set(days).sorted().compactMap(NativeFinancialDay.display)
        }

        /// One label at the limit rule, so the rule has its amount; the series has no labels of its own. Hidden
        /// amounts draw two fixed gridlines and no label.
        @AxisContentBuilder private var yAxis: some AxisContent {
            if hidden {
                AxisMarks(position: .trailing, values: Self.hiddenGridlines) { _ in
                    AxisGridLine().foregroundStyle(colors.neutral.opacity(NativeChartStyle.guideOpacity))
                }
            } else {
                AxisMarks(position: .trailing, values: [limitValue]) { _ in
                    AxisValueLabel {
                        if let limit = pace.limit {
                            Text(verbatim: NativeBudgetPaceText.shown(limit, locale: locale)).monospacedDigit()
                        }
                    }
                    .foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }
    }

    /// The audio graph of the pace chart: the x axis counts days from the start of the period, and every spoken
    /// value is the formatter text of the exact amount. Hidden amounts give an empty graph that says so.
    private struct NativeBudgetPaceDescriptor: AXChartDescriptorRepresentable {
        let pace: NativeBudgetPace
        let locale: Locale
        let hidden: Bool

        func makeChartDescriptor() -> AXChartDescriptor {
            let localizer = Localizer(locale: locale)
            let points = hidden ? [] : NativeBudgetPaceText.marked(pace)
            let start = pace.period.start
            let offsets = points.map { Double(start.days(to: $0.day)) }
            let values = points.map(\.plotted)
            let xAxis = AXNumericDataAxisDescriptor(
                title: localizer("Date"), range: 0...Double(max(1, start.days(to: pace.period.end))),
                gridlinePositions: []
            ) { offset in
                (try? start.adding(days: Int(offset))).flatMap(NativeFinancialDay.display)?
                    .formatted(.dateTime.day().month().year().locale(locale)) ?? ""
            }
            let yAxis = AXNumericDataAxisDescriptor(
                title: localizer("Value"), range: (values.min() ?? 0)...(values.max() ?? 0), gridlinePositions: []
            ) { number in
                points.min { abs($0.plotted - number) < abs($1.plotted - number) }
                    .map { NativeBudgetPaceText.spoken($0.cumulativeFigure, locale: locale) } ?? ""
            }
            let series = AXDataSeriesDescriptor(
                name: localizer("Cumulative spending"), isContinuous: false,
                dataPoints: zip(points, offsets).map { day, offset in
                    AXDataPoint(
                        x: offset, y: day.plotted, additionalValues: [],
                        label: NativeBudgetPaceText.spoken(day.cumulativeFigure, locale: locale))
                })
            return AXChartDescriptor(
                title: localizer("Cumulative spending"),
                summary: hidden ? localizer("Amounts are hidden") : NativeBudgetPaceText.summary(pace, locale: locale),
                xAxis: xAxis, yAxis: yAxis, additionalAxes: [], series: [series])
        }
    }
#endif
