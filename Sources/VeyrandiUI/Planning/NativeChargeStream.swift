#if os(iOS)
    import Accessibility
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeChargeStream: View {
        let stream: NativeSubscriptionStream
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.displayScale) private var displayScale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures

        private var colors: OverviewColors { .init(palette: palette) }

        var body: some View {
            let time = NativeFinancialDay.current(referenceDate).flatMap {
                NativeChargeStreamTime(stream: stream, today: $0, figures: figures)
            }
            let shape = NativeChargeStreamShape(stream: stream)
            let stripes = NativePlannedStripes.paint(
                color: colors.ink.opacity(NativeChartStyle.plannedStripeOpacity), colorScheme: scheme,
                displayScale: displayScale)
            VStack(alignment: .leading, spacing: 12) {
                ForEach(stream.rows) { row in
                    NativeChargeStreamRow(row: row, shape: shape, stripes: stripes, time: time)
                }
                if !textSize.isAccessibilitySize { NativeChargeStreamAxis(stream: stream, shape: shape) }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text.shell("Charges of each subscription over the next 12 months"))
            .accessibilityIdentifier("native.chart.chargeStream")
        }
    }

    struct NativeChargeStreamShape {
        static let plotPadding: CGFloat = 6
        static let spanLevel = 0.28
        static let changeLevel = 0.78
        static let spanHeight: CGFloat = 6

        let domain: ClosedRange<Date>
        let monthStarts: [Date]
        let axisLabels: [Date: FinancialDate]

        init(stream: NativeSubscriptionStream) {
            let first = NativeFinancialDay.display(stream.window.start) ?? Date.distantPast
            let after = stream.window.end.addingDaysIfInRange(1).flatMap(NativeFinancialDay.display) ?? first
            domain = first...max(after, first.addingTimeInterval(86400))
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            monthStarts = (0..<12).compactMap { calendar.date(byAdding: .month, value: $0, to: first) }
            axisLabels = Dictionary(
                uniqueKeysWithValues: stream.axisMonths.compactMap { month in
                    NativeFinancialDay.display(month).map { ($0, month) }
                })
        }

        func position(of date: Date) -> Double {
            let span = domain.upperBound.timeIntervalSince(domain.lowerBound)
            return span > 0 ? date.timeIntervalSince(domain.lowerBound) / span : 0
        }
    }

    struct NativeChargeStreamTime {
        struct Entry {
            let hours: Double
            let spoken: String
        }

        private let axis: NativeChartTimeAxis
        private let charges: [String: Entry]
        private let changes: [EntityID<Subscription>: [FinancialDate: Entry]]

        init?(stream: NativeSubscriptionStream, today: FinancialDate, figures: FigureRenderer) {
            guard figures.basis != nil else { return nil }
            func entry(_ money: Money, _ date: FinancialDate) -> Entry? {
                let day = min(date, today)
                guard let hours = figures.hours(money, on: day),
                    let text = figures.text(money, on: day, as: .cost)
                else { return nil }
                return Entry(hours: hours, spoken: text.spoken)
            }
            var charges: [String: Entry] = [:]
            var changes: [EntityID<Subscription>: [FinancialDate: Entry]] = [:]
            for row in stream.rows {
                for charge in row.charges {
                    guard let value = entry(charge.amount, charge.date) else { return nil }
                    charges[charge.id] = value
                }
                for mark in row.priceChanges {
                    guard let value = entry(mark.price, mark.day) else { return nil }
                    changes[row.subscriptionID, default: [:]][mark.day] = value
                }
            }
            self.charges = charges
            self.changes = changes
            axis = NativeChartTimeAxis(largest: (charges.values + changes.values.flatMap(\.values)).map(\.hours))
        }

        func charge(_ charge: NativeSubscriptionCharge) -> Entry? { charges[charge.id] }

        func change(_ mark: NativeSubscriptionStreamMark, in row: NativeSubscriptionStreamRow) -> Entry? {
            changes[row.subscriptionID]?[mark.day]
        }

        func plotted(_ entry: Entry) -> Double { axis.plotted(entry.hours) }

        func label(_ entry: Entry, locale: Locale) -> String { axis.label(plotted(entry), locale: locale) }
    }

    private struct NativeChargeStreamRow: View {
        let row: NativeSubscriptionStreamRow
        let shape: NativeChargeStreamShape
        let stripes: ImagePaint?
        let time: NativeChargeStreamTime?
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .caption2) private var height: CGFloat = 40

        private var colors: OverviewColors { .init(palette: palette) }
        private var text: NativeSubscriptionCostText { .init(locale: locale) }

        private var label: String {
            guard let time else { return text.streamLabel(row) }
            let plan = NativeSubscriptionPlanText(locale: locale)
            return NativeSubscriptionCostPhrases(locale: locale).streamLabel(
                name: row.name, charges: plan.charges(row.charges.count), first: plan.day(row.first),
                last: plan.day(row.last),
                changes: row.priceChanges.map {
                    .init(price: time.change($0, in: row)?.spoken ?? "", day: plan.day($0.day))
                })
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: row.name).font(.subheadline)
                chart.frame(height: height)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: label))
            .accessibilityChartDescriptor(
                NativeChargeStreamDescriptor(row: row, time: time, summary: label, locale: locale)
            )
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

        private func priceText(_ mark: NativeSubscriptionStreamMark) -> String {
            guard let time, let entry = time.change(mark, in: row) else { return text.amount(mark.price) }
            return time.label(entry, locale: locale)
        }

        private var spanDates: (Date, Date)? {
            guard let first = NativeFinancialDay.display(row.first),
                let last = row.last.addingDaysIfInRange(1).flatMap(NativeFinancialDay.display)
            else { return nil }
            return (first, last)
        }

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
                    Text(verbatim: priceText(mark)).font(.caption2).monospacedDigit().foregroundStyle(colors.ink)
                }
        }
    }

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

    private struct NativeChargeStreamDescriptor: AXChartDescriptorRepresentable {
        let row: NativeSubscriptionStreamRow
        let time: NativeChargeStreamTime?
        let summary: String
        let locale: Locale

        private func plotted(_ charge: NativeSubscriptionCharge) -> Double {
            guard let time, let entry = time.charge(charge) else {
                return OverviewPresentation.geometry(charge.amount)
            }
            return time.plotted(entry)
        }

        private func shown(_ charge: NativeSubscriptionCharge, _ text: NativeSubscriptionCostText) -> String {
            guard let time, let entry = time.charge(charge) else { return text.amount(charge.amount) }
            return time.label(entry, locale: locale)
        }

        func makeChartDescriptor() -> AXChartDescriptor {
            let text = NativeSubscriptionCostText(locale: locale)
            let charges = row.charges
            let offsets = charges.map { Double(row.first.days(to: $0.date)) }
            let values = charges.map(plotted)
            let xAxis = AXNumericDataAxisDescriptor(
                title: text.localized("Date"), range: 0...(offsets.max() ?? 0), gridlinePositions: []
            ) { offset in
                let day = row.first.addingDaysIfInRange(Int(offset.rounded(.down)))
                return day.flatMap { NativeFinancialDay.display($0) }?
                    .formatted(.dateTime.day().month().year().locale(locale)) ?? ""
            }
            let yAxis = AXNumericDataAxisDescriptor(
                title: text.localized("Value"), range: (values.min() ?? 0)...(values.max() ?? 0), gridlinePositions: []
            ) { number in
                charges.min { abs(plotted($0) - number) < abs(plotted($1) - number) }
                    .map { shown($0, text) } ?? ""
            }
            let series = AXDataSeriesDescriptor(
                name: row.name, isContinuous: false,
                dataPoints: zip(charges, offsets).map { charge, offset in
                    AXDataPoint(
                        x: offset, y: plotted(charge), additionalValues: [], label: shown(charge, text))
                })
            return AXChartDescriptor(
                title: row.name, summary: summary, xAxis: xAxis, yAxis: yAxis, additionalAxes: [],
                series: [series])
        }
    }
#endif
