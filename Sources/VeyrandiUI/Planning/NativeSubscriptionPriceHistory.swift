#if os(iOS)
    import Accessibility
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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

    struct NativeSubscriptionPriceHistory: View {
        let steps: NativeSubscriptionPriceSteps
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .caption2) private var height: CGFloat = 100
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

    struct NativeSubscriptionPriceShape {
        struct Point {
            let date: Date
            let value: Double
        }

        struct Mark: Identifiable {
            let step: NativeSubscriptionPriceStep
            let date: Date
            let value: Double
            let fitsOneLine: Bool
            var id: FinancialDate { step.start }
        }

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
                let day = first.flatMap { NativeFinancialDay.shifted($0, by: Int(offset.rounded(.down))) }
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
