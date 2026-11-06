#if os(iOS)
    import Accessibility
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiCore

    /// One point of a trend line. `value` is geometry only; `spoken` is the formatter text of the exact amount.
    /// A `nil` value is a missing snapshot: it breaks the line, and no change is inferred across it.
    struct NativeTrendPoint: Identifiable, Hashable, Sendable {
        let day: FinancialDate
        let value: Double?
        /// In the period that contains today (DESIGN.md section 5). The line from the preceding point is tinted.
        let isCurrent: Bool
        let spoken: String
        var id: FinancialDate { day }
    }

    /// The trend line of one measure, such as net worth or a balance (DESIGN.md section 5 and section 9, D9):
    /// the earlier periods in the neutral color, the current period in the palette tint with a heavier stroke
    /// and an end dot, two solid lines that meet at the start of the current period. Hidden amounts keep three
    /// gridlines and the dates and remove the marks and the selection. `compact` draws the tile form without
    /// axes; `showsMarks` draws a small neutral mark on every earlier point, for a chart whose marks are the
    /// selection targets. A chart with a `selection` binding takes a tap on the nearest point, a second tap on the
    /// selected point clears it, and a touch and hold then a drag scrubs; a chart without a binding (a tile) takes
    /// no gesture. `title` names the chart for the audio graph, such as Balance history.
    struct NativeTrendLineChart: View {
        let points: [NativeTrendPoint]
        var selection: Binding<FinancialDate?>?
        var title: String?
        var compact = false
        var showsMarks = false
        var axisDays: [FinancialDate] = []
        var axisText: ((Double) -> String)?
        var includeZero = false
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @GestureState private var lensCenter: CGPoint?

        private var colors: OverviewColors { .init(palette: palette) }

        private var runs: [[NativeTrendPoint]] {
            hidden ? [] : NativeChartGeometry.runs(points) { $0.value != nil }
        }

        /// Hidden amounts keep three fixed gridlines, so the spacing does not describe the data.
        private var axis: (domain: ClosedRange<Double>, ticks: [Double]) {
            hidden
                ? (0...1, [0, 0.5, 1])
                : NativeChartGeometry.axis(values: points.compactMap(\.value), includeZero: includeZero)
        }

        /// An empty chart keeps a one-day domain, so the gridlines of hidden mode still draw.
        private var dateDomain: ClosedRange<Date> {
            let dates = points.compactMap { NativeFinancialDay.display($0.day) }
            let first = dates.min() ?? Date.distantPast
            let last = dates.max() ?? first
            return first...max(last, first.addingTimeInterval(86400))
        }

        private var endPoint: NativeTrendPoint? {
            runs.last?.last.flatMap { $0.isCurrent ? $0 : nil }
        }

        private var selectedPoint: NativeTrendPoint? {
            guard !hidden, let day = selection?.wrappedValue else { return nil }
            return points.first { $0.day == day && $0.value != nil }
        }

        private var hidesAxes: Bool { compact || textSize.isAccessibilitySize }

        var body: some View {
            selectable(plot)
                .chartXAxis { xAxis }
                .chartYAxis { yAxis }
                .chartXAxis(hidesAxes ? .hidden : .automatic)
                .chartYAxis(hidesAxes ? .hidden : .automatic)
                .animation(reduceMotion ? nil : Motion.settle(), value: points)
                // DESIGN.md section 10: hide replaces the marks at once; only the show fades them in.
                .animation(reduceMotion || hidden ? nil : Motion.fade, value: hidden)
                .accessibilityChartDescriptor(
                    NativeTrendDescriptor(
                        points: hidden ? [] : points, title: title ?? Localizer(locale: locale)("Trend"),
                        locale: locale))
        }

        private var plot: some View {
            Chart {
                ForEach(Array(runs.enumerated()), id: \.offset) { index, run in
                    let earlier = run.filter { !$0.isCurrent }
                    segment(earlier, series: "earlier \(index)", current: false, spoken: true)
                    // The boundary point is in both series; the earlier series already speaks it.
                    segment(currentSegment(run), series: "current \(index)", current: true, spoken: earlier.isEmpty)
                    if showsMarks {
                        ForEach(run.filter { !$0.isCurrent }) { point in
                            mark(point, diameter: NativeChartStyle.markDiameter, style: AnyShapeStyle(colors.neutral))
                        }
                    }
                }
                if let endPoint {
                    mark(endPoint, diameter: NativeChartStyle.endDotDiameter, style: AnyShapeStyle(.tint))
                }
                if let selectedPoint, let date = NativeFinancialDay.display(selectedPoint.day) {
                    RuleMark(x: .value("Date", date)).foregroundStyle(colors.neutral)
                        .lineStyle(.init(lineWidth: NativeChartStyle.ruleWidth))
                    mark(selectedPoint, diameter: NativeChartStyle.endDotDiameter + 4, style: AnyShapeStyle(.tint))
                }
            }
            .chartYScale(domain: axis.domain)
            .chartXScale(domain: dateDomain)
        }

        /// A chart with a selection binding takes the selection and the gestures; a tile without one takes none.
        @ViewBuilder private func selectable<Content: View>(_ content: Content) -> some View {
            if let selection {
                content
                    .scrubLens(at: hidden ? nil : lensCenter)
                    .chartXSelection(value: selectedDate(selection))
                    .nativeScrubHaptic(lensCenter == nil ? nil : selection.wrappedValue)
                    .chartGesture { proxy in
                        SpatialTapGesture().onEnded { tapped(atX: $0.location.x, proxy: proxy, selection: selection) }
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
            } else {
                content
            }
        }

        /// The current period starts at the last earlier point, so the two lines meet there.
        private func currentSegment(_ run: [NativeTrendPoint]) -> [NativeTrendPoint] {
            guard let first = run.firstIndex(where: \.isCurrent) else { return [] }
            return Array(run[max(0, first - 1)...])
        }

        /// `spoken` is false when the first point of the segment is the boundary that the earlier series speaks.
        @ChartContentBuilder private func segment(
            _ points: [NativeTrendPoint], series: String, current: Bool, spoken: Bool
        ) -> some ChartContent {
            ForEach(Array(points.enumerated()), id: \.element.id) { index, point in
                if let value = point.value, let date = NativeFinancialDay.display(point.day) {
                    LineMark(x: .value("Date", date), y: .value("Value", value), series: .value("Series", series))
                        .foregroundStyle(current ? AnyShapeStyle(.tint) : AnyShapeStyle(colors.neutral))
                        .lineStyle(
                            .init(
                                lineWidth: current
                                    ? NativeChartStyle.currentLineWidth : NativeChartStyle.earlierLineWidth,
                                lineCap: .round, lineJoin: .round)
                        )
                        .interpolationMethod(.linear)
                        .accessibilityHidden(!spoken && index == 0)
                        .accessibilityLabel(
                            Text(point.day.accessibleDate, format: .dateTime.day().month().year())
                        )
                        .accessibilityValue(Text(verbatim: point.spoken))
                }
            }
        }

        @ChartContentBuilder private func mark(
            _ point: NativeTrendPoint, diameter: CGFloat, style: AnyShapeStyle
        ) -> some ChartContent {
            if let value = point.value, let date = NativeFinancialDay.display(point.day) {
                PointMark(x: .value("Date", date), y: .value("Value", value))
                    .symbol {
                        Circle().fill(style).frame(width: diameter, height: diameter)
                            .overlay { Circle().stroke(.background, lineWidth: 1.5) }
                    }
                    .accessibilityHidden(true)
            }
        }

        /// The raw date under the finger becomes the nearest point with a value. The setter only assigns: a scrub
        /// writes many values, and several writes that map to one point must not flip the selection. Hidden amounts
        /// ignore the selection. The caller keeps a visible Clear action.
        private func selectedDate(_ selection: Binding<FinancialDate?>) -> Binding<Date?> {
            .init(
                get: { selectedPoint.flatMap { NativeFinancialDay.display($0.day) } },
                set: { raw in
                    guard !hidden, let raw, let nearest = nearestPoint(to: raw) else { return }
                    selection.wrappedValue = nearest.day
                }
            )
        }

        /// A tap selects the nearest point with a value; a second tap on the selected point clears the selection.
        private func tapped(atX position: CGFloat, proxy: ChartProxy, selection: Binding<FinancialDate?>) {
            guard !hidden else { return }
            let tappedDate = proxy.value(atX: position, as: Date.self)
            if let tappedDate, nearestPoint(to: tappedDate)?.day == selection.wrappedValue {
                selection.wrappedValue = nil
            } else {
                proxy.selectXValue(at: position)
            }
        }

        private func nearestPoint(to date: Date) -> NativeTrendPoint? {
            NativeChartGeometry.nearest(to: date.timeIntervalSinceReferenceDate, in: points) { point in
                point.value == nil
                    ? nil : NativeFinancialDay.display(point.day).map(\.timeIntervalSinceReferenceDate)
            }
        }

        private var xAxis: some AxisContent {
            AxisMarks(values: axisDays.compactMap(NativeFinancialDay.display)) { _ in
                AxisValueLabel(format: .dateTime.day().month()).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }

        private var yAxis: some AxisContent {
            AxisMarks(position: .trailing, values: axis.ticks) { value in
                AxisGridLine()
                if !hidden, let axisText, let number = value.as(Double.self) {
                    AxisValueLabel { Text(verbatim: axisText(number)) }.foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }
    }

    private extension FinancialDate {
        /// A date for the accessible label of a mark; the view formats the visible axis itself.
        var accessibleDate: Date { NativeFinancialDay.display(self) ?? Date.distantPast }
    }

    /// The audio graph of a trend line: the x axis counts days from the first point; every spoken value is the
    /// formatter text of the exact amount, never the `Double`. A missing value breaks the audio series as it
    /// breaks the line, so one series is published per run. Hidden amounts give an empty graph that says so.
    private struct NativeTrendDescriptor: AXChartDescriptorRepresentable {
        let points: [NativeTrendPoint]
        let title: String
        let locale: Locale

        func makeChartDescriptor() -> AXChartDescriptor {
            let valued = points.filter { $0.value != nil }
            let first = valued.first?.day
            let offsets = valued.map { Double(first?.days(to: $0.day) ?? 0) }
            let values = valued.compactMap(\.value)
            let xAxis = AXNumericDataAxisDescriptor(
                title: Localizer(locale: locale)("Date"), range: 0...(offsets.max() ?? 0),
                gridlinePositions: []
            ) { offset in
                valued.first { Double(first?.days(to: $0.day) ?? 0) == offset }?.day.accessibleDate
                    .formatted(.dateTime.locale(locale).day().month().year()) ?? ""
            }
            let yAxis = AXNumericDataAxisDescriptor(
                title: Localizer(locale: locale)("Value"), range: (values.min() ?? 0)...(values.max() ?? 0),
                gridlinePositions: []
            ) { number in
                valued.min { abs(($0.value ?? 0) - number) < abs(($1.value ?? 0) - number) }?.spoken ?? ""
            }
            let runs = NativeChartGeometry.runs(points) { $0.value != nil }
            let series = runs.enumerated().map { index, run in
                AXDataSeriesDescriptor(
                    name: runs.count > 1 ? "\(title) \(index + 1)" : title, isContinuous: true,
                    dataPoints: run.map { point in
                        AXDataPoint(
                            x: Double(first?.days(to: point.day) ?? 0), y: point.value ?? 0, additionalValues: [],
                            label: point.spoken)
                    })
            }
            return AXChartDescriptor(
                title: title,
                summary: valued.isEmpty ? Localizer(locale: locale)("Amounts are hidden") : nil,
                xAxis: xAxis, yAxis: yAxis, additionalAxes: [], series: series)
        }
    }
#endif
