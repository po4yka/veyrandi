#if os(iOS)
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
            .accessibilityHidden(kind != .topSpending || hidden || snapshot.week.categories.isEmpty)
        }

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

        private var worth: some View {
            let period = snapshot.query.period
            return NativeNetWorthTileColumns(
                months: snapshot.capital.monthly.suffix(6).map {
                    NativeNetWorthTileMonth(
                        date: $0.date, change: $0.change, isCurrent: $0.date >= period.start && $0.date <= period.end)
                })
        }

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

        static func assetColor(_ index: Int, palette: NativePalette) -> Color {
            Lumen.tint(palette).opacity(max(0.3, 1 - Double(index) * 0.22))
        }

        private var assetShares: [LumenTileShare] {
            let assets = snapshot.capital.assets
            guard assets.allSatisfy({ $0.compactPercent != nil }) else { return [] }
            return assets.enumerated().map { index, asset in
                let percent = asset.compactPercent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue } ?? 0
                return LumenTileShare(
                    id: "\(asset.id)", share: percent / 100, color: Self.assetColor(index, palette: palette))
            }
        }

        private var goal: some View {
            let percent = snapshot.firstGoal?.compactPercent
            let fraction = percent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue / 100 } ?? 0
            return GeometryReader { geometry in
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
