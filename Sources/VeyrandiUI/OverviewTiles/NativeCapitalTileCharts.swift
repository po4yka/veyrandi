#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeNetWorthTileMonth: Hashable, Sendable {
        let date: FinancialDate
        let change: Money?
        var isCurrent = false
    }

    struct NativeNetWorthTileColumns: View {
        let months: [NativeNetWorthTileMonth]
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.lumenTileGrowth) private var growth
        @Environment(\.colorSchemeContrast) private var contrast

        private static let spacing: CGFloat = 8
        private static let width: CGFloat = 10
        private static let radius: CGFloat = 5

        private var colors: OverviewColors { .init(palette: palette) }
        private var track: Color { colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)) }

        private var scale: ClosedRange<Double> {
            let values = hidden ? [] : months.compactMap(\.change).map { OverviewPresentation.geometry($0) }
            let low = min(0, values.min() ?? 0)
            let high = max(0, values.max() ?? 0)
            return low...(high > low ? high : low + 1)
        }

        private var hasLoss: Bool { !hidden && scale.lowerBound < 0 }

        var body: some View {
            VStack(spacing: 4) {
                GeometryReader { geometry in
                    plot(height: geometry.size.height)
                }
                if !textSize.isAccessibilitySize { labels }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: months)
            .animation(reduceMotion || hidden ? nil : Motion.fade, value: hidden)
        }

        private func plot(height: CGFloat) -> some View {
            let zero = CGFloat(scale.upperBound / (scale.upperBound - scale.lowerBound)) * height
            return ZStack(alignment: .top) {
                HStack(spacing: Self.spacing) {
                    ForEach(Array(months.enumerated()), id: \.element.date) { index, month in
                        column(month, index: index, height: height, zero: zero)
                    }
                }
                if hasLoss {
                    Rectangle().fill(colors.neutral).frame(height: NativeChartStyle.ruleWidth)
                        .offset(y: zero - NativeChartStyle.ruleWidth / 2)
                }
            }
        }

        private func column(
            _ month: NativeNetWorthTileMonth, index: Int, height: CGFloat, zero: CGFloat
        ) -> some View {
            ZStack(alignment: .top) {
                if month.change == nil, !hidden {
                    RoundedRectangle(cornerRadius: Self.radius)
                        .strokeBorder(track, style: .init(lineWidth: 1, dash: NativeChartStyle.dash))
                } else {
                    RoundedRectangle(cornerRadius: Self.radius).fill(track)
                }
                if !hidden, let change = month.change, !change.isZero {
                    mark(change, current: month.isCurrent, height: height, zero: zero)
                        .animation(
                            reduceMotion ? nil : Motion.settle(Motion.long).delay(Lumen.growthDelay(index)),
                            value: growth)
                }
            }
            .frame(width: Self.width, height: height)
            .frame(maxWidth: .infinity)
        }

        private func mark(_ change: Money, current: Bool, height: CGFloat, zero: CGFloat) -> some View {
            let value = OverviewPresentation.geometry(change)
            let length = CGFloat(abs(value) / (scale.upperBound - scale.lowerBound)) * height
            return RoundedRectangle(cornerRadius: min(Self.radius, length / 2))
                .fill(fill(gain: value > 0, current: current))
                .frame(height: length)
                .scaleEffect(y: growth, anchor: value > 0 ? .bottom : .top)
                .offset(y: value > 0 ? zero - length : zero)
        }

        private func fill(gain: Bool, current: Bool) -> AnyShapeStyle {
            if current { return AnyShapeStyle(Lumen.tint(palette)) }
            let strong = contrast == .increased
            return gain
                ? AnyShapeStyle(Lumen.columnFill(colors.ink, plain: strong))
                : AnyShapeStyle(colors.ink.opacity(strong ? 1 : 0.6))
        }

        private var labels: some View {
            HStack(spacing: Self.spacing) {
                ForEach(months, id: \.date) { month in
                    Text(
                        NativeFinancialDay.display(month.date) ?? .distantPast,
                        format: .dateTime.month(.narrow)
                    )
                    .font(Font.allo(.caption2, weight: month.isCurrent ? .medium : .regular))
                    .foregroundStyle(month.isCurrent ? Color.primary : OverviewColors.secondaryLabel)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    struct NativeLiabilitiesTileLine: View {
        let points: [NativeTrendPoint]

        var body: some View {
            LumenTileTrendLine(values: points.map(\.value), current: points.firstIndex(where: \.isCurrent))
        }
    }
#endif
