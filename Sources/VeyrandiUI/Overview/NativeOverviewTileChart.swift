#if os(iOS)
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The one micro chart of each Overview tile. Each chart answers the question of its tile at a glance:
    /// Week, how the days so far compare; Top spending, which categories take the week; Net worth, how the months
    /// moved; Liabilities, where the debt goes; Assets, how the holdings split; the goal, how far it is. The tile
    /// hides the chart from assistive technology; the tile text carries the values.
    struct NativeOverviewTileChart: View {
        let kind: DashboardBlockKind
        let snapshot: NativeOverviewSnapshot
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth
        private var colors: OverviewColors {
            .init(palette: palette)
        }

        var body: some View {
            Group {
                switch kind {
                case .week:
                    LumenTileColumns(columns: weekColumns, showsLabels: !dynamicTypeSize.isAccessibilitySize)
                case .topSpending: ring
                case .netWorth: worth
                case .liabilities: liabilities
                case .assets: LumenTileShareBar(parts: hidden ? [] : assetShares)
                case .goals: goal
                default: EmptyView()
                }
            }
            .frame(height: chartHeight)
            .accessibilityHidden(true)
        }

        private var chartHeight: CGFloat {
            switch kind {
            case .assets: return 12
            // The compact rings: Top spending about 80 pt, the goal about 72 pt beside its caption.
            case .topSpending: return 80
            case .goals: return 72
            case .liabilities:
                let values = snapshot.capital.monthly.map(\.liabilities)
                let flat = values.allSatisfy { $0 != nil } && Set(values.compactMap(\.self)).count == 1
                return hidden || values.isEmpty || flat ? 32 : 72
            default: return 88
            }
        }

        /// Today is the tint, the days before it are ink, and the days after it are stubs.
        private var weekColumns: [LumenTileColumn] {
            snapshot.week.days.enumerated().map { index, day in
                let label = NativeFinancialDay.display(day.date)?.formatted(
                    .dateTime.locale(locale).weekday(.narrow))
                return LumenTileColumn(
                    id: index, label: label ?? "",
                    value: max(0, OverviewPresentation.geometry(day.netSpending)), state: weekState(day))
            }
        }

        private func weekState(_ day: NativeOverviewDay) -> LumenTileColumn.State {
            guard day.canSelect else { return .future }
            guard day.complete else { return .unavailable }
            return day.date == snapshot.query.today ? .current : .past
        }

        private var chartCategories: [NativeOverviewCategory] {
            (try? NativeOverviewProjection.chartCategories(snapshot.week.categories)) ?? []
        }

        /// The category shares as gapped rounded sectors in the category colors around the icon of the top category.
        /// The ring sweeps in clockwise when the tile first shows.
        private var ring: some View {
            ZStack {
                // swiftlint:disable:next native_spacing_scale - a stroke inset, not spacing.
                Circle().stroke(colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)), lineWidth: 13).padding(9)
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
                    .mask { NativeTileSweep(progress: growth) }
                    .animation(reduceMotion ? nil : Motion.settle(Motion.lumenDuration), value: growth)
                    Image(snapshot.week.categories.first?.icon?.rawValue ?? "tag", bundle: .module)
                        .resizable().scaledToFit().frame(width: 24, height: 24)
                        .foregroundStyle(snapshot.week.categories.first.map(OverviewColors.category) ?? colors.ink)
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: chartCategories)
        }

        /// The change of each of the last six months on one scale through zero, with a zero line when a month is a
        /// loss. The first month end of the history only gives the basis of the second.
        private var worth: some View {
            let period = snapshot.query.period
            return NativeNetWorthTileColumns(
                months: snapshot.capital.monthly.suffix(6).map {
                    NativeNetWorthTileMonth(
                        date: $0.date, change: $0.change, isCurrent: $0.date >= period.start && $0.date <= period.end)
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

        /// The tint of the asset at this rank, in the share bar and in the tile legend.
        static func assetColor(_ index: Int, palette: NativePalette) -> Color {
            Lumen.tint(palette).opacity(max(0.3, 1 - Double(index) * 0.22))
        }

        /// The asset shares; an unavailable share leaves the bar as a track, and the tile says why.
        private var assetShares: [LumenTileShare] {
            let assets = snapshot.capital.assets
            guard assets.allSatisfy({ $0.compactPercent != nil }) else { return [] }
            return assets.enumerated().map { index, asset in
                let percent = asset.compactPercent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue } ?? 0
                return LumenTileShare(
                    id: "\(asset.id)", share: percent / 100, color: Self.assetColor(index, palette: palette))
            }
        }

        /// The goal ring fills in the tint from the top, clockwise, when the tile first shows and when the funding
        /// changes. A ring below the target keeps its gap; only a reached target closes it.
        private var goal: some View {
            let percent = snapshot.firstGoal?.compactPercent
            let fraction = percent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue / 100 } ?? 0
            return GeometryReader { geometry in
                let diameter = Double(min(geometry.size.width, geometry.size.height) - 12)
                let trim = OverviewChartGeometry.progressRingTrim(fraction: fraction, diameter: diameter, lineWidth: 10)
                ZStack {
                    // swiftlint:disable:next native_spacing_scale - a stroke inset, not spacing.
                    Circle().stroke(colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)), lineWidth: 10).padding(6)
                    if !hidden {
                        if trim > 0 {
                            Circle().trim(from: 0, to: trim * growth)
                                .stroke(Lumen.tint(palette), style: .init(lineWidth: 10, lineCap: .round))
                                // swiftlint:disable:next native_spacing_scale - a stroke inset, not spacing.
                                .rotationEffect(.degrees(-90)).padding(6)
                                .animation(reduceMotion ? nil : Motion.settle(Motion.lumenDuration), value: growth)
                                .animation(reduceMotion ? nil : Motion.settle(), value: trim)
                        }
                        if !dynamicTypeSize.isAccessibilitySize {
                            Text(verbatim: OverviewPresentation.percentage(percent, locale: locale, compact: true))
                                .font(.subheadline.weight(.semibold)).monospacedDigit()
                                .contentTransition(reduceMotion ? .identity : .numericText(value: fraction))
                        }
                    }
                }
            }
        }
    }

    /// A pie wedge from the top, clockwise, over `progress` of the turn: the mask that sweeps a ring in.
    private struct NativeTileSweep: Shape {
        var progress: Double

        var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }

        func path(in rect: CGRect) -> Path {
            guard progress < 1 else { return Path(rect) }
            let center = CGPoint(x: rect.midX, y: rect.midY)
            var path = Path()
            path.move(to: center)
            path.addArc(
                center: center, radius: max(rect.width, rect.height), startAngle: .degrees(-90),
                endAngle: .degrees(-90 + 360 * max(0, progress)), clockwise: false)
            path.closeSubpath()
            return path
        }
    }
#endif
