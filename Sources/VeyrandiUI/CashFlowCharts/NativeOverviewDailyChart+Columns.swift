#if os(iOS)
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeOverviewDailyChart {
        var scale: Double {
            if hidden {
                return 1
            }
            let positive = values.filter { $0 > 0 }.sorted(by: >)
            guard let first = positive.first else { return 1 }
            if positive.count > 1, first > positive[1] * 2 {
                let mean = averagePlotted ?? 0
                return max(max(positive[1], mean), 1)
            }
            return max(first, 1)
        }

        var step: Double {
            let rough = (scale - lower) / (textSize.isAccessibilitySize ? 1 : 3)
            guard rough > 1, rough.isFinite else { return 1 }
            let magnitude = pow(10, (log10(rough)).rounded(.down))
            return [1, 2, 2.5, 5, 10].map { $0 * magnitude }.first { $0 >= rough } ?? rough
        }

        var upper: Double {
            hidden ? 1 : (scale / step).rounded(.up) * step
        }

        var columnWidth: MarkDimension {
            .ratio(0.62)
        }

        @ChartContentBuilder func column(_ day: NativeOverviewDay, date: Date, marked: Bool) -> some ChartContent {
            let factor = revealed == nil || revealed?.contains(day.date) == true ? 1.0 : 0.0
            let value = plotted(day)
            let selected = displayedDay == day.date
            if !hidden, day.canSelect, showAnnotations, selected || day.date == snapshot.query.today {
                RectangleMark(
                    x: .value("Day", date, unit: .day), yStart: .value("Expense", lower),
                    yEnd: .value("Expense", upper), width: .ratio(0.92)
                )
                .cornerRadius(6).foregroundStyle(Lumen.daySlot(tint, lit: selected, flat: flatLight))
                .accessibilityHidden(true)
            }
            if hidden || !day.canSelect || !day.complete {
                BarMark(x: .value("Day", date, unit: .day), y: .value("Expense", upper * 0.03), width: columnWidth)
                    .cornerRadius(100).foregroundStyle(colors.ink.opacity(0.10)).accessibilityHidden(true)
            } else {
                if shouldSplit(day) {
                    let money = OverviewPresentation.geometry(day.netSpending)
                    splitColumn(day, date: date, fit: min(1, upper / value) * factor * value / money)
                } else {
                    BarMark(
                        x: .value("Day", date, unit: .day), y: .value("Expense", min(value, upper) * factor),
                        width: columnWidth
                    )
                    .cornerRadius(100)
                    .foregroundStyle(
                        marked
                            ? AnyShapeStyle((selected ? tint : colors.ink).opacity(0.16))
                            : AnyShapeStyle(Lumen.columnFill(selected ? tint : colors.ink))
                    )
                    .opacity(displayedDay == nil || displayedDay == day.date ? 1 : 0.28)
                    .accessibilityLabel(Text(date, format: .dateTime.day().month()))
                    .accessibilityValue(Text(verbatim: spokenDay(day)))
                }
                if value > upper, showAnnotations { outlierMarks(day, date: date, selected: selected) }
                if day.income.value.isPositive, showAnnotations {
                    PointMark(x: .value("Day", date, unit: .day), y: .value("Expense", 0))
                        .offset(y: 7).foregroundStyle(colors.positive)
                        .symbol { incomeDot(day) }
                        .accessibilityLabel(Text.shell("Income"))
                }
                if selected { leader(day, date: date, value: value) }
            }
        }

        func outlierBreaks(_ proxy: ChartProxy) -> some View {
            let limit = upper
            let outliers = snapshot.days.filter {
                $0.canSelect && $0.complete && plotted($0) > limit
            }
            return GeometryReader { geometry in
                if let anchor = proxy.plotFrame, showAnnotations, !hidden {
                    let plot = geometry[anchor]
                    ForEach(outliers, id: \.date) { day in
                        if let date = NativeFinancialDay.display(day.date),
                            let start = proxy.position(forX: date),
                            let end = proxy.position(
                                forX: Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date)
                        {
                            Rectangle().frame(width: end - start, height: 2.5)
                                .position(x: plot.minX + (start + end) / 2, y: plot.minY + 8)
                                .blendMode(.destinationOut)
                        }
                    }
                }
            }
            .allowsHitTesting(false).accessibilityHidden(true)
        }

        @ChartContentBuilder func outlierMarks(
            _ day: NativeOverviewDay, date: Date, selected: Bool
        ) -> some ChartContent {
            if !selected || textSize.isAccessibilitySize {
                PointMark(x: .value("Day", date, unit: .day), y: .value("Expense", upper))
                    .symbolSize(0).accessibilityHidden(true).annotation(
                        position: .top, spacing: 4,
                        overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                    ) {
                        outlierLabel(day)
                    }
            }
        }

        @ChartContentBuilder func leader(_ day: NativeOverviewDay, date: Date, value: Double) -> some ChartContent {
            RuleMark(
                x: .value("Day", date, unit: .day),
                yStart: .value("Expense", min(max(value, 0), upper)), yEnd: .value("Expense", upper)
            )
            .lineStyle(.init(lineWidth: 1, lineCap: .round))
            .foregroundStyle(tint.opacity(0.55)).accessibilityHidden(true)
            .annotation(
                position: .top, spacing: 2, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
            ) {
                if !textSize.isAccessibilitySize {
                    LumenChartCallout(color: tint) {
                        Text(verbatim: day.peakText(locale: locale, figures: chartFigures, parts: parts(of: day)))
                    }
                    .accessibilityHidden(true)
                }
            }
        }

        @ChartContentBuilder func splitColumn(_ day: NativeOverviewDay, date: Date, fit: Double) -> some ChartContent {
            let gap = upper * 0.012
            let heights = parts.map { OverviewPresentation.geometry($0.amount) * fit }
            ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                let start = heights.prefix(index).reduce(0, +)
                let height = heights[index]
                BarMark(
                    x: .value("Day", date, unit: .day),
                    yStart: .value("Expense", start + (index == 0 ? 0 : min(gap, height / 2))),
                    yEnd: .value("Expense", start + height), width: columnWidth
                )
                .cornerRadius(100)
                .foregroundStyle(OverviewColors.category(part))
                .accessibilityLabel(Text(date, format: .dateTime.day().month()))
                .accessibilityValue(Text(verbatim: spokenDay(day)))
                .accessibilityHidden(index > 0)
            }
        }

        func outlierLabel(_ day: NativeOverviewDay) -> some View {
            Text(verbatim: day.peakText(locale: locale, figures: chartFigures, parts: parts(of: day)))
                .font(
                    textSize.isAccessibilitySize
                        ? .system(size: accessibleCalloutSize, weight: .semibold) : .caption.weight(.semibold)
                )
                .monospacedDigit()
                .accessibilityLabel(Text(verbatim: spokenDay(day)))
        }

        func spokenDay(_ day: NativeOverviewDay) -> String {
            day.spokenAmount(locale: locale, figures: chartFigures, parts: parts(of: day))
        }

        func parts(of day: NativeOverviewDay) -> [NativeOverviewCategory] {
            displayedDay == day.date ? parts : []
        }

        func incomeDot(_ day: NativeOverviewDay) -> some View {
            Circle().fill(colors.positive).frame(width: 5, height: 5).frame(width: 11, height: 11)
                .overlay {
                    if displayedDay == day.date {
                        Circle().stroke(colors.positive, lineWidth: 1)
                    }
                }
        }
    }
#endif
