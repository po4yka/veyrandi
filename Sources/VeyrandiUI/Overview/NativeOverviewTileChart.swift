#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The one micro chart of each Overview tile. Each chart answers the question of its tile at a glance, in a form
    /// that no other tile uses: Week, columns, how the days so far compare; Top spending, ranked bars, which
    /// categories take the week; Net worth, columns through zero, how the months moved; Liabilities, a line, where
    /// the debt goes; Assets, a share strip, how the holdings split; the goal, a ring, how far it is. The tile hides
    /// the chart from assistive technology; the tile text carries the values. The rank list is the exception: its
    /// rows are the legend, so they stay readable.
    struct NativeOverviewTileChart: View {
        let kind: DashboardBlockKind
        let snapshot: NativeOverviewSnapshot
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        var body: some View {
            Group {
                switch kind {
                case .week:
                    LumenTileColumns(columns: weekColumns, showsLabels: !dynamicTypeSize.isAccessibilitySize)
                case .topSpending: LumenTileRanks(ranks: hidden ? [] : ranks)
                case .netWorth: worth
                case .liabilities: liabilities
                case .assets: LumenTileShareBar(parts: hidden ? [] : assetShares)
                case .goals: goal
                default: EmptyView()
                }
            }
            .frame(height: chartHeight)
            // Only the rank list speaks. `accessibilityHidden(false)` would make an element of each placeholder
            // bar, and VoiceOver would stop on a bar that has no words.
            .accessibilityHidden(kind != .topSpending || hidden || snapshot.week.categories.isEmpty)
        }

        /// The charts of one row share a height, so they share a top and a base when the row makes the tiles equal.
        /// The rank list and the strip take the height of their content.
        private var chartHeight: CGFloat? {
            switch kind {
            case .topSpending: return nil
            case .assets: return 12
            case .goals: return 72
            case .liabilities:
                let values = snapshot.capital.monthly.map(\.liabilities)
                let flat = values.allSatisfy { $0 != nil } && Set(values.compactMap(\.self)).count == 1
                return hidden || values.isEmpty || flat ? 32 : 88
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

        /// The four largest categories of the week, each with its share as the length of its bar.
        private var ranks: [LumenTileRank] {
            snapshot.week.categories.prefix(4).enumerated().map { index, category in
                LumenTileRank(
                    id: index,
                    name: category.name ?? Localizer(locale: locale)(category.isOther ? "Other" : "Uncategorized"),
                    percent: OverviewPresentation.percentage(category.compactPercent, locale: locale, compact: true),
                    share: category.compactPercent.map {
                        max(0, NSDecimalNumber(decimal: $0.decimalValue).doubleValue)
                    },
                    color: OverviewColors.category(category))
            }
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

        /// The goal ring lights from the top, clockwise, when the tile first shows and when the funding changes. A
        /// ring below the target keeps its gap; only a reached target closes it.
        private var goal: some View {
            let percent = snapshot.firstGoal?.compactPercent
            let fraction = percent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue / 100 } ?? 0
            return GeometryReader { geometry in
                // The centerline of the ring stroke.
                let diameter = Double(min(geometry.size.width, geometry.size.height) - 10)
                let trim = OverviewChartGeometry.progressRingTrim(fraction: fraction, diameter: diameter, lineWidth: 10)
                ZStack {
                    LumenTileRing(trim: hidden ? nil : trim)
                    if !hidden, !dynamicTypeSize.isAccessibilitySize {
                        Text(verbatim: OverviewPresentation.percentage(percent, locale: locale, compact: true))
                            .font(.subheadline.weight(.semibold)).monospacedDigit()
                            .contentTransition(reduceMotion ? .identity : .numericText(value: fraction))
                    }
                }
            }
        }
    }
#endif
