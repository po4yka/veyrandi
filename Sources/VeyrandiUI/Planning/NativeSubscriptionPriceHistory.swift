#if os(iOS)
    import Accessibility
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The section of the subscription detail with the price history. It is absent with one priced term, with
    /// terms in different currencies, with an unknown price, and with amounts hidden (DESIGN.md section 5). The
    /// terms of the detail are the list equivalent of the chart.
    struct NativeSubscriptionPriceHistorySection: View {
        let plan: SubscriptionPlan
        let today: FinancialDate
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !hidden, let steps = NativeSubscriptionPriceSteps.make(plan: plan, today: today) {
                Section {
                    NativeSubscriptionPriceHistory(steps: steps)
                } header: {
                    Text.shell("Price history")
                }
            }
        }
    }

    /// The price of one subscription over time as a step line in the chart ink (DESIGN.md section 5, owner
    /// decision of 2026-10-11, price history; root mockup `swPriceChart`). Each step is labeled with its amount and
    /// its start day: on one line when the next step is far away, and with the day under the amount when it is
    /// close. A Today rule separates recorded prices from planned prices, the line after today is dashed, and a
    /// legend under the chart says which is which.
    struct NativeSubscriptionPriceHistory: View {
        let steps: NativeSubscriptionPriceSteps
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        /// About 100 pt at the default text size; it grows with the text so the Today label and the step labels fit.
        @ScaledMetric(relativeTo: .caption2) private var height: CGFloat = 100
        /// The room above the highest step for a label of two lines.
        @ScaledMetric(relativeTo: .caption2) private var labelRoom: CGFloat = 32

        private var colors: OverviewColors { .init(palette: palette) }
        private var localizer: Localizer { Localizer(locale: locale) }

        var body: some View {
            if let shape = NativeSubscriptionPriceShape(steps: steps) {
                VStack(alignment: .leading, spacing: 8) {
                    chart(shape)
                        .frame(height: height)
                        .accessibilityIdentifier("native.chart.priceHistory.plot")
                    if !shape.planned.isEmpty {
                        // DESIGN.md section 5: a chart with a planned part says which line is planned.
                        Text.shell("Solid: recorded. Dashed: planned.")
                            .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                            .accessibilityIdentifier("native.chart.priceHistory.legend")
                    }
                }
            }
        }

        private func chart(_ shape: NativeSubscriptionPriceShape) -> some View {
            Chart {
                ForEach(Array(shape.recorded.enumerated()), id: \.offset) { index, run in
                    line(run, series: "Recorded \(index)", planned: false)
                }
                ForEach(Array(shape.planned.enumerated()), id: \.offset) { index, run in
                    line(run, series: "Planned \(index)", planned: true)
                }
                RuleMark(x: .value("Today", shape.today))
                    .foregroundStyle(colors.neutral).lineStyle(.init(lineWidth: NativeChartStyle.ruleWidth))
                    .accessibilityHidden(true)
                ForEach(shape.marks) { mark in
                    PointMark(x: .value("Start", mark.date), y: .value("Price", mark.value))
                        .symbol { Circle().fill(colors.ink).frame(width: NativeChartStyle.markDiameter) }
                        .annotation(
                            position: .top, alignment: .leading, spacing: 2,
                            overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                        ) {
                            annotation(mark).font(.caption2)
                                .foregroundStyle(OverviewColors.secondaryLabel).monospacedDigit()
                        }
                        .accessibilityLabel(Text(verbatim: fullDay(mark.step.start)))
                        .accessibilityValue(Text(verbatim: spoken(mark.step)))
                }
            }
            .chartXScale(domain: shape.domain)
            .chartYScale(domain: shape.low...shape.high, range: .plotDimension(startPadding: 10, endPadding: labelRoom))
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: [shape.today]) { _ in
                    AxisValueLabel { Text.shell("Today") }.foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: steps)
            .accessibilityChartDescriptor(NativeSubscriptionPriceDescriptor(steps: steps, locale: locale))
        }

        /// A recorded run is solid and a planned run is dashed; a run that spans today shares its point at today.
        @ChartContentBuilder private func line(
            _ points: [NativeSubscriptionPriceShape.Point], series: String, planned: Bool
        ) -> some ChartContent {
            ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                LineMark(
                    x: .value("Start", point.date), y: .value("Price", point.value), series: .value("Series", series)
                )
                .interpolationMethod(.stepEnd).foregroundStyle(colors.ink)
                .lineStyle(
                    planned
                        ? .init(lineWidth: NativeChartStyle.earlierLineWidth, dash: NativeChartStyle.dash)
                        : .init(lineWidth: NativeChartStyle.earlierLineWidth)
                )
                .accessibilityHidden(true)
            }
        }

        /// The amount and the start day of every step; a planned step keeps the word Planned. The day follows the
        /// amount on one line when the next step is far away, and sits under the amount when it is close, so no day
        /// is dropped.
        @ViewBuilder private func annotation(_ mark: NativeSubscriptionPriceShape.Mark) -> some View {
            let amount = localizer.money(mark.step.amount)
            let shown = mark.step.isPlanned ? localizer("Planned \(amount)") : amount
            let day =
                NativeFinancialDay.display(mark.step.start)?.formatted(.dateTime.day().month().locale(locale)) ?? ""
            if mark.fitsOneLine {
                Text(verbatim: shown + " · " + day)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: shown)
                    Text(verbatim: day)
                }
            }
        }

        private func spoken(_ step: NativeSubscriptionPriceStep) -> String {
            let amount = OverviewPresentation.spoken(step.amount, estimated: false, locale: locale)
            return step.isPlanned ? localizer("Planned \(amount)") : amount
        }

        private func fullDay(_ day: FinancialDate) -> String {
            NativeFinancialDay.display(day)?.formatted(.dateTime.day().month(.wide).year().locale(locale)) ?? ""
        }
    }

    /// The geometry of the step line: the recorded and the planned runs, the marks, and the domains. `Double`
    /// values are plot geometry only; the texts come from the exact amounts. The runs come from the projection:
    /// each ends with its last price term and an uncovered day breaks them, so a price that does not apply is not
    /// drawn.
    struct NativeSubscriptionPriceShape {
        struct Point {
            let date: Date
            let value: Double
        }

        struct Mark: Identifiable {
            let step: NativeSubscriptionPriceStep
            let date: Date
            let value: Double
            /// The amount and the start day fit on one line: the next step is far enough away. Otherwise the day
            /// goes on a second line under the amount.
            let fitsOneLine: Bool
            var id: FinancialDate { step.start }
        }

        /// A one-line label with an amount and a day needs about this share of the plot width. The share is a
        /// heuristic of the layout, not a measurement.
        static let dayLabelShare = 0.35

        let recorded: [[Point]]
        let planned: [[Point]]
        let marks: [Mark]
        let today: Date
        let domain: ClosedRange<Date>
        let low: Double
        let high: Double

        init?(steps: NativeSubscriptionPriceSteps) {
            let dates = steps.steps.compactMap { NativeFinancialDay.display($0.start) }
            let recorded = steps.recorded.map { $0.compactMap(Self.point) }
            let planned = steps.planned.map { $0.compactMap(Self.point) }
            guard dates.count == steps.steps.count,
                zip(recorded, steps.recorded).allSatisfy({ $0.count == $1.count }),
                zip(planned, steps.planned).allSatisfy({ $0.count == $1.count }), let first = dates.first,
                let today = NativeFinancialDay.display(steps.today), let end = NativeFinancialDay.display(steps.end)
            else { return nil }
            let domain = min(first, today)...max(end, today)
            let span = domain.upperBound.timeIntervalSince(domain.lowerBound)
            let marks = steps.steps.indices.map { index in
                let step = steps.steps[index]
                let room = dates.indices.contains(index + 1) ? dates[index + 1].timeIntervalSince(dates[index]) : span
                return Mark(
                    step: step, date: dates[index], value: OverviewPresentation.geometry(step.amount),
                    fitsOneLine: room >= span * Self.dayLabelShare)
            }
            self.marks = marks
            self.recorded = recorded
            self.planned = planned
            self.today = today
            self.domain = domain
            let values = marks.map(\.value)
            let top = values.max() ?? 1
            let bottom = min(values.min() ?? 0, top) * 0.8
            self.low = bottom
            self.high = max(top, bottom + 1)
        }

        private static func point(_ point: NativeSubscriptionPricePoint) -> Point? {
            NativeFinancialDay.display(point.day).map {
                Point(date: $0, value: OverviewPresentation.geometry(point.amount))
            }
        }
    }

    /// The audio graph of the step line: the x axis counts days from the first step.
    private struct NativeSubscriptionPriceDescriptor: AXChartDescriptorRepresentable {
        let steps: NativeSubscriptionPriceSteps
        let locale: Locale

        func makeChartDescriptor() -> AXChartDescriptor {
            let localizer = Localizer(locale: locale)
            let first = steps.steps.first?.start
            let offsets = steps.steps.map { Double(first?.days(to: $0.start) ?? 0) }
            let values = steps.steps.map { OverviewPresentation.geometry($0.amount) }
            let xAxis = AXNumericDataAxisDescriptor(
                title: localizer("Date"), range: 0...(offsets.max() ?? 0), gridlinePositions: []
            ) { offset in
                // A position between two steps reads the step that applies there.
                let day = try? first?.adding(days: Int(offset.rounded(.down)))
                return day.flatMap { steps.step(onOrBefore: $0) }.flatMap { NativeFinancialDay.display($0.start) }?
                    .formatted(.dateTime.day().month().year().locale(locale)) ?? ""
            }
            let yAxis = AXNumericDataAxisDescriptor(
                title: localizer("Value"), range: (values.min() ?? 0)...(values.max() ?? 0), gridlinePositions: []
            ) { number in
                steps.steps.min {
                    abs(OverviewPresentation.geometry($0.amount) - number)
                        < abs(OverviewPresentation.geometry($1.amount) - number)
                }.map { localizer.money($0.amount) } ?? ""
            }
            let series = AXDataSeriesDescriptor(
                name: localizer("Price history"), isContinuous: false,
                dataPoints: zip(steps.steps, offsets).map { step, offset in
                    AXDataPoint(
                        x: offset, y: OverviewPresentation.geometry(step.amount), additionalValues: [],
                        label: step.isPlanned
                            ? localizer("Planned \(localizer.money(step.amount))") : localizer.money(step.amount))
                })
            return AXChartDescriptor(
                title: localizer("Price history"), summary: summary(localizer), xAxis: xAxis, yAxis: yAxis,
                additionalAxes: [], series: [series])
        }

        /// One sentence for each step: its amount and its first day; a planned step keeps the word Planned.
        private func summary(_ localizer: Localizer) -> String {
            steps.steps.map { step in
                let amount = OverviewPresentation.spoken(step.amount, estimated: false, locale: locale)
                let day =
                    NativeFinancialDay.display(step.start)?
                    .formatted(.dateTime.day().month(.wide).year().locale(locale)) ?? ""
                let shown = step.isPlanned ? localizer("Planned \(amount)") : amount
                return localizer("\(shown) from \(day)")
            }
            .joined(separator: ". ")
        }
    }
#endif
