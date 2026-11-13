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
            // The compact rings of the mockup: Top spending about 80 pt, the goal about 72 pt beside its caption.
            if kind == .topSpending { return 80 }
            if kind == .goals { return 72 }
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
                        BarMark(
                            x: .value("Day", date, unit: .day), y: .value("Track", weekTop), width: .fixed(6),
                            stacking: .unstacked
                        )
                        .foregroundStyle(colors.ink.opacity(0.10)).cornerRadius(3)
                        if !hidden, day.canSelect, day.complete {
                            BarMark(
                                x: .value("Day", date, unit: .day),
                                y: .value("Expense", OverviewPresentation.geometry(day.netSpending)),
                                width: .fixed(6), stacking: .unstacked
                            )
                            .foregroundStyle(colors.ink).cornerRadius(3)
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
                // swiftlint:disable:next native_spacing_scale - a stroke inset, not spacing.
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
                    Image(snapshot.week.categories.first?.icon?.rawValue ?? "tag", bundle: .module)
                        .resizable().scaledToFit().frame(width: 24, height: 24)
                        .foregroundStyle(snapshot.week.categories.first.map(OverviewColors.category) ?? colors.ink)
                }
            }
        }

        /// The change of each of the last six months on one scale through zero, with a zero line when a month is a
        /// loss. The first month end of the history only gives the basis of the second.
        private var worth: some View {
            NativeNetWorthTileColumns(
                months: snapshot.capital.monthly.suffix(6).map {
                    NativeNetWorthTileMonth(date: $0.date, change: $0.change)
                })
        }

        /// The liabilities of each snapshot as a trend line; the point of today is the current period.
        private var liabilities: some View {
            NativeLiabilitiesTileLine(
                points: snapshot.capital.monthly.map { point in
                    NativeTrendPoint(
                        day: point.date, value: point.liabilities.map { OverviewPresentation.geometry($0) },
                        isCurrent: point.date == snapshot.query.today,
                        spoken: point.liabilities.map {
                            OverviewPresentation.spoken($0, estimated: point.isEstimated, locale: locale)
                        } ?? Localizer(locale: locale)("Unavailable"))
                })
        }

        /// The neutral shade of the asset at this rank, in the strip and in the tile legend.
        static func assetShade(_ index: Int) -> Double {
            max(0.35, 1 - Double(index) * 0.18)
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
                            Rectangle().fill(colors.ink.opacity(Self.assetShade(index)))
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
                    // swiftlint:disable:next native_spacing_scale - a stroke inset, not spacing.
                    Circle().stroke(colors.ink.opacity(0.10), lineWidth: 10).padding(6)
                    if !hidden {
                        if trim > 0 {
                            Circle().trim(from: 0, to: trim)
                                .stroke(colors.ink, style: .init(lineWidth: 10, lineCap: .round))
                                // swiftlint:disable:next native_spacing_scale - a stroke inset, not spacing.
                                .rotationEffect(.degrees(-90)).padding(6)
                        }
                        if !dynamicTypeSize.isAccessibilitySize {
                            Text(verbatim: OverviewPresentation.percentage(percent, locale: locale, compact: true))
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }
            }
        }
    }
#endif
