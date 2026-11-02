#if os(iOS)
    import Accessibility
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The charge stream (DESIGN.md section 5, owner decisions of 2026-10-11 and 2026-10-14): one row for each
    /// subscription, largest first, with a striped span from its first to its last planned charge, a dot for each
    /// charge, and a price change drawn in the chart ink as an arrow symbol with the new price. The rows share one
    /// month axis with a label every third month.
    struct NativeChargeStream: View {
        let stream: NativeSubscriptionStream
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.displayScale) private var displayScale
        @Environment(\.dynamicTypeSize) private var textSize

        private var colors: OverviewColors { .init(palette: palette) }

        var body: some View {
            let shape = NativeChargeStreamShape(stream: stream)
            // One tile for every row: the render is not repeated for each chart.
            let stripes = NativePlannedStripes.paint(
                color: colors.ink.opacity(NativeChartStyle.plannedStripeOpacity), colorScheme: scheme,
                displayScale: displayScale)
            VStack(alignment: .leading, spacing: 12) {
                ForEach(stream.rows) { row in
                    NativeChargeStreamRow(row: row, shape: shape, stripes: stripes)
                }
                if !textSize.isAccessibilitySize { NativeChargeStreamAxis(stream: stream, shape: shape) }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text.shell("Charges of each subscription over the next 12 months"))
            .accessibilityIdentifier("native.chart.chargeStream")
        }
    }

    /// The geometry that every row of the stream shares: the dates of the months, the x domain, and the padding of
    /// the plot, so the rows and the axis line up. `Date` values are plot geometry only.
    struct NativeChargeStreamShape {
        /// The horizontal room that keeps a dot at the end of the domain inside the plot.
        static let plotPadding: CGFloat = 6
        /// A price change sits above the span; the spans and dots sit on the lower level.
        static let spanLevel = 0.28
        static let changeLevel = 0.78
        /// The thickness of the span in points.
        static let spanHeight: CGFloat = 6

        let domain: ClosedRange<Date>
        let monthStarts: [Date]
        let axisLabels: [Date: FinancialDate]

        init(stream: NativeSubscriptionStream) {
            let first = NativeFinancialDay.display(stream.window.start) ?? Date.distantPast
            let after = (try? stream.window.end.adding(days: 1)).flatMap(NativeFinancialDay.display) ?? first
            domain = first...max(after, first.addingTimeInterval(86400))
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            monthStarts = (0..<12).compactMap { calendar.date(byAdding: .month, value: $0, to: first) }
            axisLabels = Dictionary(
                uniqueKeysWithValues: stream.axisMonths.compactMap { month in
                    NativeFinancialDay.display(month).map { ($0, month) }
                })
        }

        /// The share of the domain at which a date sits: a price change near the end puts its label before the arrow.
        func position(of date: Date) -> Double {
            let span = domain.upperBound.timeIntervalSince(domain.lowerBound)
            return span > 0 ? date.timeIntervalSince(domain.lowerBound) / span : 0
        }
    }

    /// One subscription of the stream: its name and a short chart. The row is one accessibility element with the
    /// sentence of the stream label and an audio graph of its charges.
    private struct NativeChargeStreamRow: View {
        let row: NativeSubscriptionStreamRow
        let shape: NativeChargeStreamShape
        let stripes: ImagePaint?
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        /// About 40 pt at the default text size; it grows with the text so a price label fits above the span.
        @ScaledMetric(relativeTo: .caption2) private var height: CGFloat = 40

        private var colors: OverviewColors { .init(palette: palette) }
        private var text: NativeSubscriptionCostText { .init(locale: locale) }

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: row.name).font(.subheadline)
                chart.frame(height: height)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: text.streamLabel(row)))
            .accessibilityChartDescriptor(NativeChargeStreamDescriptor(row: row, locale: locale))
            .accessibilityIdentifier("native.chart.chargeStream.row.\(row.subscriptionID.rawValue.uuidString)")
        }

        private var chart: some View {
            Chart {
                span
                ForEach(row.charges) { charge in
                    if let day = NativeFinancialDay.display(charge.date) {
                        PointMark(x: .value("Charge", day), y: .value("Level", NativeChargeStreamShape.spanLevel))
                            .symbol { Circle().fill(colors.ink).frame(width: NativeChartStyle.markDiameter) }
                    }
                }
                ForEach(row.priceChanges) { mark in
                    if let day = NativeFinancialDay.display(mark.day) {
                        priceMark(mark, day)
                    }
                }
            }
            .chartXScale(domain: shape.domain, range: .plotDimension(padding: NativeChargeStreamShape.plotPadding))
            .chartYScale(domain: 0.0...1.0)
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: shape.monthStarts) { _ in
                    AxisGridLine(stroke: .init(lineWidth: NativeChartStyle.ruleWidth)).foregroundStyle(colors.neutral)
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: row)
        }

        /// The striped span from the first to the last planned charge, over a faint ink base. The stripes are the
        /// planned pattern of the kit.
        @ChartContentBuilder private var span: some ChartContent {
            if let (first, last) = spanDates {
                BarMark(
                    xStart: .value("First charge", first), xEnd: .value("Last charge", last),
                    y: .value("Level", NativeChargeStreamShape.spanLevel),
                    height: .fixed(NativeChargeStreamShape.spanHeight)
                )
                .foregroundStyle(colors.ink.opacity(NativeChartStyle.plannedBaseOpacity))
                BarMark(
                    xStart: .value("First charge", first), xEnd: .value("Last charge", last),
                    y: .value("Level", NativeChargeStreamShape.spanLevel),
                    height: .fixed(NativeChargeStreamShape.spanHeight)
                )
                .foregroundStyle(
                    stripes.map { AnyShapeStyle($0) }
                        ?? AnyShapeStyle(colors.ink.opacity(NativeChartStyle.plannedStripeOpacity)))
            }
        }

        /// The first day of the first charge and the day after the last charge: the extent of the span.
        private var spanDates: (Date, Date)? {
            guard let first = NativeFinancialDay.display(row.first),
                let last = (try? row.last.adding(days: 1)).flatMap(NativeFinancialDay.display)
            else { return nil }
            return (first, last)
        }

        /// The arrow and the new price in the chart ink. The price sits after the arrow, or before it when the arrow
        /// is in the second half of the year, so the label stays inside the plot.
        @ChartContentBuilder
        private func priceMark(_ mark: NativeSubscriptionStreamMark, _ day: Date) -> some ChartContent {
            let late = shape.position(of: day) > 0.6
            PointMark(x: .value("Price change", day), y: .value("Level", NativeChargeStreamShape.changeLevel))
                .symbol {
                    Image(systemName: mark.direction == .increase ? "arrow.up" : "arrow.down")
                        .font(.caption2.weight(.bold)).foregroundStyle(colors.ink)
                }
                .annotation(
                    position: late ? .leading : .trailing, alignment: .center, spacing: 2,
                    overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                ) {
                    Text(verbatim: text.amount(mark.price)).font(.caption2).monospacedDigit().foregroundStyle(
                        colors.ink)
                }
        }
    }

    /// The shared month axis under the rows: a label every third month, aligned with the plots of the rows.
    private struct NativeChargeStreamAxis: View {
        let stream: NativeSubscriptionStream
        let shape: NativeChargeStreamShape
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .caption2) private var height: CGFloat = 18

        private var text: NativeSubscriptionCostText { .init(locale: locale) }

        var body: some View {
            Chart {
                RuleMark(x: .value("Start", shape.domain.lowerBound)).foregroundStyle(.clear)
            }
            .chartXScale(domain: shape.domain, range: .plotDimension(padding: NativeChargeStreamShape.plotPadding))
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: stream.axisMonths.compactMap(NativeFinancialDay.display)) { value in
                    AxisValueLabel(anchor: .topLeading) {
                        if let date = value.as(Date.self), let month = shape.axisLabels[date] {
                            Text(verbatim: text.monthAxisLabel(month))
                        }
                    }
                    .foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .frame(height: height)
            .accessibilityHidden(true)
        }
    }

    /// The audio graph of a row: the days of the window on the x axis and the charge amounts on the y axis. Every
    /// spoken value is the formatter text of the exact amount, never the `Double` that places the point.
    private struct NativeChargeStreamDescriptor: AXChartDescriptorRepresentable {
        let row: NativeSubscriptionStreamRow
        let locale: Locale

        func makeChartDescriptor() -> AXChartDescriptor {
            let text = NativeSubscriptionCostText(locale: locale)
            let charges = row.charges
            let offsets = charges.map { Double(row.first.days(to: $0.date)) }
            let values = charges.map { OverviewPresentation.geometry($0.amount) }
            let xAxis = AXNumericDataAxisDescriptor(
                title: text.localized("Date"), range: 0...(offsets.max() ?? 0), gridlinePositions: []
            ) { offset in
                let day = try? row.first.adding(days: Int(offset.rounded(.down)))
                return day.flatMap { NativeFinancialDay.display($0) }?
                    .formatted(.dateTime.day().month().year().locale(locale)) ?? ""
            }
            let yAxis = AXNumericDataAxisDescriptor(
                title: text.localized("Value"), range: (values.min() ?? 0)...(values.max() ?? 0), gridlinePositions: []
            ) { number in
                charges.min {
                    abs(OverviewPresentation.geometry($0.amount) - number)
                        < abs(OverviewPresentation.geometry($1.amount) - number)
                }.map { text.amount($0.amount) } ?? ""
            }
            let series = AXDataSeriesDescriptor(
                name: row.name, isContinuous: false,
                dataPoints: zip(charges, offsets).map { charge, offset in
                    AXDataPoint(
                        x: offset, y: OverviewPresentation.geometry(charge.amount), additionalValues: [],
                        label: text.amount(charge.amount))
                })
            return AXChartDescriptor(
                title: row.name, summary: text.streamLabel(row), xAxis: xAxis, yAxis: yAxis, additionalAxes: [],
                series: [series])
        }
    }
#endif
