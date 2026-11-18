#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    /// One month of the Net worth tile. `change` is the change from the preceding month end; `nil` means that the
    /// change is unavailable, because the month has no complete net worth or the month before it has none. An
    /// unavailable change is different from a change of zero.
    struct NativeNetWorthTileMonth: Hashable, Sendable {
        let date: FinancialDate
        let change: Money?
        /// The selected month: its column and its label take the emphasis.
        var isCurrent = false
    }

    /// The columns of the Net worth tile (DESIGN.md section 5, the zero-line rule). The selected month is the
    /// palette tint; an earlier gain is ink, lit from its top, and an earlier loss is the softer ink, so a loss reads
    /// by its direction and its weight and not by a color. The columns grow out of the zero line when the tile first
    /// shows. One scale includes zero. Each column has its own track over the whole scale: gains rise from the zero
    /// line and losses hang below it, and one zero line crosses the row when a month is negative. A valid zero draws
    /// its track only. A month with an unavailable change draws a dashed empty track, the track capsule stroked
    /// with a dash. Hidden amounts keep every track on a fixed scale and hide the marks and the zero line. The tile
    /// hides the chart from assistive technology; the tile text carries the values.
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
        /// A capsule track.
        private static let width: CGFloat = 10
        private static let radius: CGFloat = 5

        private var colors: OverviewColors { .init(palette: palette) }
        private var track: Color { colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)) }

        /// The scale from the lowest loss to the highest gain, always through zero. Hidden amounts use a fixed
        /// scale, so the tracks say nothing about the values.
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
            // DESIGN.md section 10: hide replaces the marks at once; only the show fades them in.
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

        /// The column from the zero line up for a gain and down for a loss: the tint for the selected month, ink
        /// for the others. It grows out of the zero line.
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
                    .font(month.isCurrent ? .caption2.weight(.bold) : .caption2)
                    .foregroundStyle(month.isCurrent ? Color.primary : OverviewColors.secondaryLabel)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    /// The line of the Liabilities tile: the compact Lumen trend line, with the earlier snapshots neutral, the
    /// current period tinted and heavier, and the end dot in the tint. Hidden amounts draw the 3 pt neutral track
    /// only.
    struct NativeLiabilitiesTileLine: View {
        let points: [NativeTrendPoint]

        var body: some View {
            LumenTileTrendLine(values: points.map(\.value), current: points.firstIndex(where: \.isCurrent))
        }
    }
#endif
