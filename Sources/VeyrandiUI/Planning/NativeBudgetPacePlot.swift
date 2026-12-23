#if os(iOS)
    import Accessibility
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBudgetPacePlot: View {
        let pace: NativeBudgetPace
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Figures private var figures
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 150

        private var colors: OverviewColors { .init(palette: palette) }
        private var hours: NativeBudgetPaceHours? {
            NativeBudgetPaceHours(pace: pace, figures: figures, today: today)
        }
        private var domain: ClosedRange<Double> { hidden ? 0...1 : hours?.domain ?? pace.yDomain }
        private var limitValue: Double { hours?.limit ?? pace.limit?.plotted ?? 0 }
        private func plotted(_ index: Int, _ day: NativeBudgetPace.Day) -> Double {
            hours?.cumulative[index] ?? day.plotted
        }
        private var points: [NativeBudgetPacePoint] {
            guard !hidden else { return [] }
            let marked = NativeBudgetPaceText.marked(pace)
            return pace.days.enumerated().filter { _, day in marked.contains(day) }.map { index, day in
                NativeBudgetPacePoint(
                    day: day.day, plotted: plotted(index, day),
                    spoken: hours?.spoken(index)
                        ?? NativeBudgetPaceText.spoken(day.cumulativeFigure, locale: locale))
            }
        }
        private static let hiddenGridlines: [Double] = [0.5, 1.0]
        private var todayDate: Date? { pace.today.flatMap(NativeFinancialDay.display) }

        private struct PlotScale: Hashable {
            let dates: ClosedRange<Date>
            let values: ClosedRange<Double>
        }

        private var xDomain: ClosedRange<Date>? {
            guard let first = NativeFinancialDay.display(pace.period.start),
                let last = NativeFinancialDay.display(pace.period.end)
            else { return nil }
            return first...max(last, first.addingTimeInterval(86400))
        }

        var body: some View {
            if let xDomain {
                chart(xDomain)
                    .id(PlotScale(dates: xDomain, values: domain))
                    .transition(.identity)
                    .frame(height: max(100, plotHeight))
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
            .accessibilityChartDescriptor(
                NativeBudgetPaceDescriptor(
                    pace: pace, locale: locale, hidden: hidden, points: points, axis: hours?.axis)
            )
            .accessibilityChildren {
                ForEach(points, id: \.day) { point in
                    Color.clear
                        .accessibilityLabel(
                            Text(
                                NativeFinancialDay.display(point.day) ?? .distantPast,
                                format: .dateTime.day().month().year().shown(in: locale))
                        )
                        .accessibilityValue(Text(verbatim: point.spoken))
                }
            }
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
                        x: .value("Date", date), y: .value("Even pace", hours?.even(vertex.value) ?? vertex.value),
                        series: .value("Series", "Even pace")
                    )
                    .interpolationMethod(.linear).foregroundStyle(colors.neutral)
                    .lineStyle(.init(lineWidth: NativeChartStyle.ruleWidth, lineCap: .round))
                    .accessibilityHidden(true)
                }
            }
        }

        private var spentTitle: String {
            Localizer(locale: locale)("Spent") + " · " + (hours?.axis.unitName(locale: locale) ?? pace.currency.code)
        }

        @ChartContentBuilder private var series: some ChartContent {
            ForEach(Array(pace.days.enumerated()), id: \.element.id) { index, day in
                if let date = NativeFinancialDay.display(day.day) {
                    LineMark(
                        x: .value("Date", date), y: .value(spentTitle, plotted(index, day)),
                        series: .value("Series", "Spent")
                    )
                    .interpolationMethod(.stepEnd).foregroundStyle(colors.ink)
                    .lineStyle(.init(lineWidth: NativeChartStyle.earlierLineWidth, lineCap: .round, lineJoin: .round))
                    .accessibilityHidden(true)
                }
            }
        }

        @ChartContentBuilder private var overParts: some ChartContent {
            ForEach(Array(pace.overRuns.enumerated()), id: \.offset) { index, run in
                ForEach(Array(run.enumerated()), id: \.offset) { _, vertex in
                    if let date = NativeFinancialDay.display(vertex.day) {
                        LineMark(
                            x: .value("Date", date), y: .value("Over", hours?.over(vertex, pace) ?? vertex.value),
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
                PointMark(
                    x: .value("Date", todayDate), y: .value("Spent", plotted(pace.days.count - 1, last))
                )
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
                            Text(date, format: .dateTime.day().month().shown(in: locale))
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
                        if let hours {
                            Text(verbatim: hours.limitText).monospacedDigit()
                        } else if let limit = pace.limit {
                            Text(verbatim: NativeBudgetPaceText.shown(limit, locale: locale)).monospacedDigit()
                        }
                    }
                    .foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }
    }

    private struct NativeBudgetPacePoint {
        let day: FinancialDate
        let plotted: Double
        let spoken: String
    }

    private struct NativeBudgetPaceDescriptor: AXChartDescriptorRepresentable {
        let pace: NativeBudgetPace
        let locale: Locale
        let hidden: Bool
        let points: [NativeBudgetPacePoint]
        let axis: NativeChartTimeAxis?

        func makeChartDescriptor() -> AXChartDescriptor {
            let localizer = Localizer(locale: locale)
            let start = pace.period.start
            let offsets = points.map { Double(start.days(to: $0.day)) }
            let values = points.map(\.plotted)
            let xAxis = AXNumericDataAxisDescriptor(
                title: localizer("Date"), range: 0...Double(max(1, start.days(to: pace.period.end))),
                gridlinePositions: []
            ) { offset in
                start.addingDaysIfInRange(Int(offset)).flatMap(NativeFinancialDay.display)?
                    .formatted(.dateTime.day().month().year().shown(in: locale)) ?? ""
            }
            let unit = axis?.unitName(locale: locale) ?? pace.currency.code
            let yAxis = AXNumericDataAxisDescriptor(
                title: localizer("Value") + " · " + unit, range: (values.min() ?? 0)...(values.max() ?? 0),
                gridlinePositions: []
            ) { number in
                if let axis { return axis.label(number, locale: locale) }
                return points.min { abs($0.plotted - number) < abs($1.plotted - number) }?.spoken ?? ""
            }
            let series = AXDataSeriesDescriptor(
                name: localizer("Cumulative spending"), isContinuous: false,
                dataPoints: zip(points, offsets).map { day, offset in
                    AXDataPoint(
                        x: offset, y: day.plotted, additionalValues: [], label: day.spoken)
                })
            return AXChartDescriptor(
                title: localizer("Cumulative spending"),
                summary: hidden ? localizer("Amounts are hidden") : NativeBudgetPaceText.summary(pace, locale: locale),
                xAxis: xAxis, yAxis: yAxis, additionalAxes: [], series: [series])
        }
    }
    struct NativeBudgetPaceHours {
        let time: NativeBudgetTime
        let axis: NativeChartTimeAxis
        let cumulative: [Double]
        private let spokenDays: [String]
        let limit: Double
        let limitText: String
        let domain: ClosedRange<Double>
        private let scale: Double
        private let money: (limit: Double, days: [Double])

        init?(pace: NativeBudgetPace, figures: FigureRenderer, today: FinancialDate?) {
            guard let today, let moneyLimit = pace.limit?.plotted, let exactLimit = pace.limit?.exact.value
            else { return nil }
            guard let time = figures.measure({ $0.budget(pace, today: today) }),
                time.cumulative.count == pace.days.count
            else { return nil }
            let block = Self.block(pace, time: time, limit: exactLimit)
            guard let times = figures.times(block.entries, states: block.states), let last = times.last,
                let limitHours = OverviewChartGeometry.number(last.hours)
            else { return nil }
            let hours = times.dropLast().compactMap { OverviewChartGeometry.number($0.hours) }
            guard hours.count == pace.days.count else { return nil }
            let scale = moneyLimit > 0 ? limitHours / moneyLimit : 0
            let evenHours = (pace.even?.line ?? []).map { $0.value * scale }
            let axis = NativeChartTimeAxis(largest: hours + evenHours + [limitHours])
            let plotted = hours.map(axis.plotted)
            let low = min(0, axis.plotted(limitHours), plotted.min() ?? 0)
            let high = max(
                axis.plotted(limitHours), plotted.max() ?? 0, evenHours.map(axis.plotted).max() ?? 0, low + 1)
            self.time = time
            self.axis = axis
            self.cumulative = plotted
            self.spokenDays = times.dropLast().map(\.spoken)
            self.limit = axis.plotted(limitHours)
            self.limitText = last.shown
            self.scale = scale
            self.money = (moneyLimit, pace.days.map(\.plotted))
            self.domain = low...(high + (high - low) / 10)
        }

        func spoken(_ index: Int) -> String { spokenDays[index] }

        private static func block(
            _ pace: NativeBudgetPace, time: NativeBudgetTime, limit: ExactRational
        ) -> FigureBlock {
            let points = pace.days.indices.map { index in
                FigureEntry(
                    hours: time.cumulative[index], money: pace.days[index].cumulative.value, as: .level,
                    estimated: pace.days[index].cumulativeFigure.isEstimated)
            }
            let crossings = pace.days.indices.map { index in
                FigureState(
                    time: NativeLifeTime.difference(time.cumulative[index], time.limit),
                    money: NativeLifeTime.difference(pace.days[index].cumulative.value, limit))
            }
            let total = FigureEntry(hours: time.limit, money: limit, as: .level, estimated: false)
            return FigureBlock(entries: points + [total], states: crossings)
        }

        func even(_ value: Double) -> Double { axis.plotted(value * scale) }

        func over(_ vertex: NativeBudgetPace.Vertex, _ pace: NativeBudgetPace) -> Double {
            guard let index = pace.days.firstIndex(where: { $0.day == vertex.day }) else { return limit }
            let candidates =
                [(money.limit, limit), (money.days[index], cumulative[index])]
                + (index > 0 ? [(money.days[index - 1], cumulative[index - 1])] : [])
            return candidates.min { abs($0.0 - vertex.value) < abs($1.0 - vertex.value) }?.1 ?? limit
        }
    }
#endif
