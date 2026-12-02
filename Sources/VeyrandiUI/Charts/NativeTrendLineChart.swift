#if os(iOS)
    import Accessibility
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiCore

    struct NativeTrendPoint: Identifiable, Hashable, Sendable {
        let day: FinancialDate
        let value: Double?
        let isCurrent: Bool
        let spoken: String
        var id: FinancialDate { day }
    }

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
        @GestureState private var isScrubbing = false

        private var colors: OverviewColors { .init(palette: palette) }

        private var runs: [[NativeTrendPoint]] {
            hidden ? [] : NativeChartGeometry.runs(points) { $0.value != nil }
        }

        private var axis: (domain: ClosedRange<Double>, ticks: [Double]) {
            hidden
                ? (0...1, [0, 0.5, 1])
                : NativeChartGeometry.axis(values: points.compactMap(\.value), includeZero: includeZero)
        }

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

        private var markerInset: CGFloat {
            selection == nil || compact ? 0 : NativeChartValueMarker.diameter / 2
        }

        var body: some View {
            selectable(plot)
                .chartXAxis { xAxis }
                .chartYAxis { yAxis }
                .chartXAxis(hidesAxes ? .hidden : .automatic)
                .chartYAxis(hidesAxes ? .hidden : .automatic)
                .animation(reduceMotion ? nil : Motion.settle(), value: points)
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
                if let selectedPoint, let value = selectedPoint.value,
                    let date = NativeFinancialDay.display(selectedPoint.day)
                {
                    RuleMark(
                        x: .value("Date", date), yStart: .value("Value", value),
                        yEnd: .value("Value", axis.domain.lowerBound)
                    )
                    .foregroundStyle(colors.neutral)
                    .lineStyle(
                        .init(
                            lineWidth: NativeChartStyle.ruleWidth, lineCap: .round,
                            dash: NativeChartValueMarker.guideDash)
                    )
                    .accessibilityHidden(true)
                }
            }
            .chartYScale(domain: axis.domain, range: .plotDimension(padding: markerInset))
            .chartXScale(domain: dateDomain, range: .plotDimension(padding: markerInset))
            .chartOverlay { proxy in markerLayer(proxy) }
        }

        @ViewBuilder private func selectable<Content: View>(_ content: Content) -> some View {
            if let selection {
                content
                    .chartXSelection(value: selectedDate(selection))
                    .nativeScrubHaptic(isScrubbing ? selection.wrappedValue : nil)
                    .chartGesture { proxy in
                        SpatialTapGesture().onEnded { tapped(atX: $0.location.x, proxy: proxy, selection: selection) }
                            .exclusively(
                                before: LongPressGesture(minimumDuration: 0.25)
                                    .sequenced(before: DragGesture(minimumDistance: 0))
                                    .updating($isScrubbing) { value, state, _ in
                                        if case .second(true, _?) = value { state = true }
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

        private func currentSegment(_ run: [NativeTrendPoint]) -> [NativeTrendPoint] {
            guard let first = run.firstIndex(where: \.isCurrent) else { return [] }
            return Array(run[max(0, first - 1)...])
        }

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

        private func selectedDate(_ selection: Binding<FinancialDate?>) -> Binding<Date?> {
            .init(
                get: { selectedPoint.flatMap { NativeFinancialDay.display($0.day) } },
                set: { raw in
                    guard !hidden, let raw, let nearest = nearestPoint(to: raw) else { return }
                    selection.wrappedValue = nearest.day
                }
            )
        }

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

    extension NativeTrendLineChart {
        fileprivate func markerLayer(_ proxy: ChartProxy) -> some View {
            GeometryReader { geometry in
                if let center = markerCenter(proxy: proxy, geometry: geometry) {
                    NativeChartValueMarker()
                        .position(center)
                        .transition(
                            reduceMotion
                                ? .opacity
                                : .scale(scale: Motion.menuFrom, anchor: anchor(center, in: geometry.size))
                                    .combined(with: .opacity))
                }
            }
            .animation(
                hidden ? nil : Motion.settle(reduceMotion ? Motion.reduced : Motion.fast),
                value: selectedPoint == nil
            )
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }

        private func anchor(_ point: CGPoint, in size: CGSize) -> UnitPoint {
            UnitPoint(x: size.width > 0 ? point.x / size.width : 0.5, y: size.height > 0 ? point.y / size.height : 0.5)
        }

        private func markerCenter(proxy: ChartProxy, geometry: GeometryProxy) -> CGPoint? {
            guard let selectedPoint, let value = selectedPoint.value,
                let date = NativeFinancialDay.display(selectedPoint.day), let plotFrame = proxy.plotFrame,
                let across = proxy.position(forX: date), let down = proxy.position(forY: value)
            else { return nil }
            let origin = geometry[plotFrame].origin
            return CGPoint(x: origin.x + across, y: origin.y + down)
        }
    }

    struct NativeChartValueMarker: View {
        static let diameter: CGFloat = 24
        static let dotDiameter: CGFloat = 7
        nonisolated static let guideDash: [CGFloat] = [1, 3]

        var body: some View {
            Circle().fill(.tint)
                .frame(width: Self.dotDiameter, height: Self.dotDiameter)
                .frame(width: Self.diameter, height: Self.diameter)
                .lumenFloating(in: .circle)
                .accessibilityHidden(true)
        }
    }

    private extension FinancialDate {
        var accessibleDate: Date { NativeFinancialDay.display(self) ?? Date.distantPast }
    }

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
