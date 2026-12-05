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
        @Figures private var figures
        @ScaledMetric(relativeTo: .caption2) private var height: CGFloat = 100
        @ScaledMetric(relativeTo: .caption2) private var labelRoom: CGFloat = 32

        private var colors: OverviewColors { .init(palette: palette) }
        private var localizer: Localizer { Localizer(locale: locale) }

        private var time: NativeSubscriptionPriceTime? {
            NativeSubscriptionPriceTime(steps: steps, figures: figures)
        }

        var body: some View {
            if let shape = NativeSubscriptionPriceShape(steps: steps, time: time) {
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
            .accessibilityChartDescriptor(NativeSubscriptionPriceDescriptor(steps: steps, time: time, locale: locale))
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
            let amount = time?.label(mark.step, locale: locale) ?? localizer.money(mark.step.amount)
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
            let amount =
                time?.spoken(step) ?? OverviewPresentation.spoken(step.amount, estimated: false, locale: locale)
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

        init?(steps: NativeSubscriptionPriceSteps, time: NativeSubscriptionPriceTime?) {
            let dates = steps.steps.compactMap { NativeFinancialDay.display($0.start) }
            let value: (NativeSubscriptionPriceStep) -> Double = {
                time?.plotted($0) ?? OverviewPresentation.geometry($0.amount)
            }
            let recorded = steps.recorded.map { $0.compactMap { Self.point($0, steps: steps, value: value) } }
            let planned = steps.planned.map { $0.compactMap { Self.point($0, steps: steps, value: value) } }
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
                    step: step, date: dates[index], value: value(step),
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

        private static func point(
            _ point: NativeSubscriptionPricePoint, steps: NativeSubscriptionPriceSteps,
            value: (NativeSubscriptionPriceStep) -> Double
        ) -> Point? {
            guard let date = NativeFinancialDay.display(point.day), let step = steps.step(onOrBefore: point.day)
            else { return nil }
            return Point(date: date, value: value(step))
        }
    }

    struct NativeSubscriptionPriceTime {
        private struct Entry {
            let hours: Double
            let spoken: String
        }

        private let axis: NativeChartTimeAxis
        private let entries: [FinancialDate: Entry]

        init?(steps: NativeSubscriptionPriceSteps, figures: FigureRenderer) {
            guard figures.basis != nil else { return nil }
            var entries: [FinancialDate: Entry] = [:]
            for step in steps.steps {
                let day = min(step.start, steps.today)
                guard let hours = figures.hours(step.amount, on: day),
                    let text = figures.text(step.amount, on: day, as: .cost)
                else { return nil }
                entries[step.start] = Entry(hours: hours, spoken: text.spoken)
            }
            self.entries = entries
            axis = NativeChartTimeAxis(largest: entries.values.map(\.hours))
        }

        func plotted(_ step: NativeSubscriptionPriceStep) -> Double? {
            entries[step.start].map { axis.plotted($0.hours) }
        }

        func label(_ step: NativeSubscriptionPriceStep, locale: Locale) -> String? {
            plotted(step).map { axis.label($0, locale: locale) }
        }

        func spoken(_ step: NativeSubscriptionPriceStep) -> String? { entries[step.start]?.spoken }
    }

    private struct NativeSubscriptionPriceDescriptor: AXChartDescriptorRepresentable {
        let steps: NativeSubscriptionPriceSteps
        let time: NativeSubscriptionPriceTime?
        let locale: Locale

        private func plotted(_ step: NativeSubscriptionPriceStep) -> Double {
            time?.plotted(step) ?? OverviewPresentation.geometry(step.amount)
        }

        private func shown(_ step: NativeSubscriptionPriceStep, _ localizer: Localizer) -> String {
            time?.label(step, locale: locale) ?? localizer.money(step.amount)
        }

        private func spoken(_ step: NativeSubscriptionPriceStep) -> String {
            time?.spoken(step) ?? OverviewPresentation.spoken(step.amount, estimated: false, locale: locale)
        }

        func makeChartDescriptor() -> AXChartDescriptor {
            let localizer = Localizer(locale: locale)
            let first = steps.steps.first?.start
            let offsets = steps.steps.map { Double(first?.days(to: $0.start) ?? 0) }
            let values = steps.steps.map(plotted)
            let xAxis = AXNumericDataAxisDescriptor(
                title: localizer("Date"), range: 0...(offsets.max() ?? 0), gridlinePositions: []
            ) { offset in
                let day = first?.addingDaysIfInRange(Int(offset.rounded(.down)))
                return day.flatMap { steps.step(onOrBefore: $0) }.flatMap { NativeFinancialDay.display($0.start) }?
                    .formatted(.dateTime.day().month().year().locale(locale)) ?? ""
            }
            let yAxis = AXNumericDataAxisDescriptor(
                title: localizer("Value"), range: (values.min() ?? 0)...(values.max() ?? 0), gridlinePositions: []
            ) { number in
                steps.steps.min { abs(plotted($0) - number) < abs(plotted($1) - number) }
                    .map { shown($0, localizer) } ?? ""
            }
            let series = AXDataSeriesDescriptor(
                name: localizer("Price history"), isContinuous: false,
                dataPoints: zip(steps.steps, offsets).map { step, offset in
                    AXDataPoint(
                        x: offset, y: plotted(step), additionalValues: [],
                        label: step.isPlanned
                            ? localizer("Planned \(shown(step, localizer))") : shown(step, localizer))
                })
            return AXChartDescriptor(
                title: localizer("Price history"), summary: summary(localizer), xAxis: xAxis, yAxis: yAxis,
                additionalAxes: [], series: [series])
        }

        private func summary(_ localizer: Localizer) -> String {
            steps.steps.map { step in
                let amount = spoken(step)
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
