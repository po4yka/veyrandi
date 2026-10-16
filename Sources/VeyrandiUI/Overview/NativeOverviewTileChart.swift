#if os(iOS)
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewTileChart: View {
        let kind: DashboardBlockKind
        let snapshot: NativeOverviewSnapshot
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        private var colors: OverviewColors {
            .init(palette: palette)
        }

        var body: some View {
            Group {
                switch kind {
                case .week: week
                case .topSpending: ring
                case .netWorth: worth
                case .liabilities: liabilities
                case .assets: assets
                case .goals: goal
                default: EmptyView()
                }
            }
            .frame(height: chartHeight)
            .accessibilityHidden(true)
        }

        private var chartHeight: CGFloat {
            if kind == .assets { return 16 }
            if kind == .liabilities {
                let points = snapshot.capital.monthly
                let values = points.compactMap(\.liabilities)
                if hidden || points.isEmpty || (values.count == points.count && Set(values).count == 1) { return 32 }
            }
            return 100
        }

        private var week: some View {
            Chart {
                ForEach(snapshot.week.days, id: \.date) { day in
                    if let date = NativeFinancialDay.display(day.date) {
                        BarMark(x: .value("Day", date, unit: .day), y: .value("Track", weekTop), stacking: .unstacked)
                            .foregroundStyle(colors.ink.opacity(0.10)).cornerRadius(5)
                        if !hidden, day.canSelect, day.complete {
                            BarMark(
                                x: .value("Day", date, unit: .day),
                                y: .value("Expense", OverviewPresentation.geometry(day.netSpending)),
                                stacking: .unstacked
                            )
                            .foregroundStyle(colors.ink).cornerRadius(5)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow)).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .chartXAxis(dynamicTypeSize.isAccessibilitySize ? .hidden : .automatic)
            .chartYAxis(.hidden)
        }

        private var weekTop: Double {
            max(1, snapshot.week.days.map { OverviewPresentation.geometry($0.netSpending) }.max() ?? 0)
        }

        private var chartCategories: [NativeOverviewCategory] {
            (try? NativeOverviewProjection.chartCategories(snapshot.week.categories)) ?? []
        }

        private var ring: some View {
            ZStack {
                Circle().stroke(colors.ink.opacity(0.10), lineWidth: 13).padding(9)
                if !hidden, snapshot.week.categories.allSatisfy({ $0.complete && !$0.amount.value.isNegative }) {
                    Chart {
                        ForEach(Array(chartCategories.enumerated()), id: \.offset) { _, category in
                            if category.amount.value.isPositive {
                                SectorMark(
                                    angle: .value("Expense", OverviewPresentation.geometry(category.amount)),
                                    innerRadius: .ratio(0.70), angularInset: 3
                                )
                                .cornerRadius(5).foregroundStyle(OverviewColors.category(category))
                            }
                        }
                    }
                    Image("tag", bundle: .module).resizable().scaledToFit().frame(width: 24, height: 24)
                        .foregroundStyle(snapshot.week.categories.first.map(OverviewColors.category) ?? colors.ink)
                }
            }
        }

        private var worth: some View {
            Chart {
                ForEach(snapshot.capital.monthly, id: \.date) { point in
                    if let date = NativeFinancialDay.display(point.date) {
                        BarMark(
                            x: .value("Month", date, unit: .month), y: .value("Track", worthTop), stacking: .unstacked
                        )
                        .foregroundStyle(colors.ink.opacity(0.10)).cornerRadius(4)
                        if !hidden, let change = point.change {
                            BarMark(
                                x: .value("Month", date, unit: .month),
                                y: .value("Change", OverviewPresentation.geometry(change)), stacking: .unstacked
                            )
                            .foregroundStyle(colors.ink).cornerRadius(4)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { _ in
                    AxisValueLabel(format: .dateTime.month(.narrow)).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .chartXAxis(dynamicTypeSize.isAccessibilitySize ? .hidden : .automatic)
            .chartYAxis(.hidden)
        }

        private var worthTop: Double {
            max(
                1,
                snapshot.capital.monthly.compactMap(\.change).map { abs(OverviewPresentation.geometry($0)) }.max() ?? 0
            )
        }

        private var liabilities: some View {
            Chart {
                if !hidden {
                    ForEach(Array(snapshot.capital.monthly.enumerated()), id: \.element.date) { index, point in
                        if let date = NativeFinancialDay.display(point.date), let money = point.liabilities {
                            LineMark(
                                x: .value("Month", date),
                                y: .value("Liabilities", OverviewPresentation.geometry(money)),
                                series: .value(
                                    "Coverage",
                                    snapshot.capital.monthly.prefix(index).filter { $0.liabilities == nil }.count
                                )
                            )
                            .foregroundStyle(colors.neutral).lineStyle(.init(lineWidth: 2))
                            PointMark(
                                x: .value("Month", date), y: .value("Liabilities", OverviewPresentation.geometry(money))
                            )
                            .foregroundStyle(colors.ink).symbolSize(20)
                        }
                    }
                }
            }
            .chartXAxis(.hidden).chartYAxis(.hidden)
            .background(alignment: .center) { Capsule().fill(colors.ink.opacity(0.10)).frame(height: hidden ? 3 : 0) }
        }

        private var assets: some View {
            GeometryReader { geometry in
                HStack(spacing: 2) {
                    if hidden {
                        Capsule().fill(colors.ink.opacity(0.10))
                    } else {
                        ForEach(Array(snapshot.capital.assets.enumerated()), id: \.element.id) { index, asset in
                            let share =
                                asset.compactPercent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue / 100 }
                                ?? 0
                            Rectangle().fill(colors.ink.opacity(max(0.35, 1 - Double(index) * 0.18)))
                                .frame(width: max(0, geometry.size.width * share - 2))
                        }
                    }
                }
                .clipShape(Capsule())
            }
        }

        private var goal: some View {
            let percent = snapshot.firstGoal?.compactPercent
            let fraction = percent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue / 100 } ?? 0
            return GeometryReader { geometry in
                let diameter = Double(min(geometry.size.width, geometry.size.height) - 12)
                let trim = OverviewChartGeometry.progressRingTrim(fraction: fraction, diameter: diameter, lineWidth: 10)
                ZStack {
                    Circle().stroke(colors.ink.opacity(0.10), lineWidth: 10).padding(6)
                    if !hidden {
                        if trim > 0 {
                            Circle().trim(from: 0, to: trim)
                                .stroke(colors.ink, style: .init(lineWidth: 10, lineCap: .round))
                                .rotationEffect(.degrees(-90)).padding(6)
                        }
                        if !dynamicTypeSize.isAccessibilitySize {
                            Text(verbatim: OverviewPresentation.percentage(percent, locale: locale, compact: true))
                                .font(
                                    .headline
                                )
                        }
                    }
                }
            }
        }
    }
#endif
