import Charts
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacDailyColumns: View {
    let series: MacCashSeries
    @Binding var selected: FinancialDate?
    @Binding var hover: FinancialDate?
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale
    @Environment(\.colorScheme) private var scheme
    @Environment(\.macPalette) private var palette
    private var ink: Color { Color("ShellChartInk", bundle: .presentation) }
    private var mark: Color { Color(ShellTint.markAssetName(for: palette), bundle: .presentation) }
    private var track: Color { ink.opacity(scheme == .dark ? 0.14 : 0.08) }
    private var focus: FinancialDate? { hover ?? selected }

    private struct Point: Identifiable {
        let id: Int
        let day: NativeOverviewDay
        let value: Double?
        var center: Double { Double(id) + 0.5 }
    }

    var body: some View {
        let days = series.days
        if hidden {
            HStack(spacing: 4) {
                ForEach(0..<min(days.count, 31), id: \.self) { _ in Capsule().fill(track) }
            }.frame(height: 108)
                .accessibilityElement(children: .ignore).accessibilityLabel("Amounts hidden")
        } else if !days.isEmpty {
            let points = days.indices.map { index in
                let day = days[index]
                return Point(
                    id: index, day: day,
                    value: day.complete && day.canSelect ? OverviewChartGeometry.value(day.netSpending) : nil)
            }
            let average = OverviewChartGeometry.value(series.average)
            let values = points.compactMap(\.value)
            let upper = OverviewChartGeometry.spendingScale(values, average: average)
            let lower = min(values.min() ?? 0, 0)
            ViewThatFits(in: .horizontal) {
                plot(points, lower: lower, upper: upper, average: average).frame(minWidth: CGFloat(days.count) * 9)
                ScrollView(.horizontal) {
                    plot(points, lower: lower, upper: upper, average: average).frame(width: CGFloat(days.count) * 18)
                }
            }
        }
    }

    private func plot(_ points: [Point], lower: Double, upper: Double, average: Double?) -> some View {
        VStack(spacing: 8) {
            Chart {
                ForEach(points) { point in mark(point, upper: upper) }
                if let average {
                    RuleMark(y: .value("Average", average))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4])).foregroundStyle(Lumen.secondaryInk)
                }
            }
            .chartXScale(domain: 0...Double(points.count))
            .chartYScale(domain: lower...upper)
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 120)
            .padding(.top, points.contains { ($0.value ?? 0) > upper } ? 28 : 12)
            .padding(.bottom, 12)
            .accessibilityHidden(true)
            .overlay { controls(points) }
            HStack(spacing: 0) {
                ForEach(points) { point in
                    let day = point.day.date
                    Text(verbatim: day.day.formatted(.number.locale(locale))).font(Font.allo(.footnote))
                        .fixedSize().opacity(visible(day, count: points.count) ? 1 : 0)
                        .frame(width: 1).frame(maxWidth: .infinity)
                }
            }.accessibilityHidden(true)
        }
    }

    private func visible(_ day: FinancialDate, count: Int) -> Bool {
        if count <= 7 { return true }
        return day.day == 1 || day.day.isMultiple(of: 5)
    }

    @ChartContentBuilder private func mark(_ point: Point, upper: Double) -> some ChartContent {
        let active = point.day.date == focus
        let position = PlottableValue.value("Day", point.center)
        if let value = point.value {
            if active {
                RuleMark(x: position).lineStyle(.init(lineWidth: 1)).foregroundStyle(Lumen.secondaryInk)
            }
            column(at: point.center, value: min(value, upper))
                .cornerRadius(Lumen.barRadius)
                .foregroundStyle(active ? mark : ink.opacity(focus == nil ? 1 : 0.4))
            if value > upper {
                PointMark(x: position, y: .value("Spending", upper)).symbol {
                    Rectangle().fill(Lumen.page).frame(width: 40, height: 4)
                        .rotationEffect(.degrees(-18)).offset(y: 14)
                }
                .annotation(position: .top, spacing: 4, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                    LumenMoneyText(
                        money: point.day.netSpending.quantizedMoney?.money, size: .row,
                        estimated: point.day.expenseEstimated
                    ).fixedSize()
                }
            }
            if point.day.income.value.isPositive {
                PointMark(x: position, y: .value("Income", 0.0)).symbolSize(active ? 36 : 18).foregroundStyle(
                    Lumen.income
                )
                .offset(y: 9)
            }
        } else if point.day.canSelect {
            RuleMark(x: position, yStart: .value("Start", 0.0), yEnd: .value("End", upper))
                .lineStyle(.init(lineWidth: 1, dash: [4, 4])).foregroundStyle(Lumen.secondaryInk)
        } else {
            column(at: point.center, value: upper * 0.06)
                .cornerRadius(Lumen.barRadius).foregroundStyle(track)
        }
    }

    private func column(at center: Double, value: Double) -> RectangleMark {
        let halfWidth = 0.31
        return RectangleMark(
            xStart: .value("Day", center - halfWidth), xEnd: .value("Day", center + halfWidth),
            yStart: .value("Spending", min(value, 0)), yEnd: .value("Spending", max(value, 0)))
    }

    private func controls(_ points: [Point]) -> some View {
        HStack(spacing: 0) {
            ForEach(points) { point in
                let day = point.day
                Button {
                    selected = selected == day.date ? nil : day.date
                } label: {
                    Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(!day.canSelect)
                .accessibilityHidden(!day.canSelect)
                .accessibilityLabel(
                    MacFinancialDateText.label(day.date, locale: locale, calendar: locale.calendar) ?? ""
                )
                .accessibilityValue(spoken(day))
                .accessibilityAddTraits(selected == day.date ? .isSelected : [])
                .onHover { inside in
                    if inside && day.canSelect { hover = day.date } else if hover == day.date { hover = nil }
                }
            }
        }
    }

    private func spoken(_ day: NativeOverviewDay) -> String {
        guard day.complete, let income = day.income.quantizedMoney?.money,
            let spending = day.netSpending.quantizedMoney?.money
        else { return String(localized: LocalizedStringResource("Unavailable", locale: locale)) }
        return [
            String(localized: LocalizedStringResource("Income", locale: locale)),
            LumenFigureParts.spoken(income, locale: locale),
            String(localized: LocalizedStringResource("Spending", locale: locale)),
            LumenFigureParts.spoken(spending, locale: locale),
        ].joined(separator: " ")
    }
}
