#if os(iOS)
    import Accessibility
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetPacePlot: View {
        let pace: NativeBudgetPace
        var compact = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 150

        private var colors: OverviewColors { .init(palette: palette) }
        private var domain: ClosedRange<Double> { hidden ? 0...1 : pace.yDomain }
        private var limitValue: Double { pace.limit?.plotted ?? 0 }
        private static let hiddenGridlines: [Double] = [0.5, 1.0]
        private var todayDate: Date? { pace.today.flatMap(NativeFinancialDay.display) }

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
                do {
                    return NativeFinancialDay.display(try start.adding(days: Int(offset)))?
                        .formatted(.dateTime.day().month().year().locale(locale)) ?? ""
                } catch {
                    NativeFailureLog.record("budget pace chart axis date", error)
                    return ""
                }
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
