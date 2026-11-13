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
    }

    /// The columns of the Net worth tile (DESIGN.md section 5, the zero-line rule; root mockup `ovColumns`). One
    /// scale includes zero. Each column has its own track over the whole scale: gains rise from the zero line and
    /// losses hang below it, and one zero line crosses the row when a month is negative. A valid zero draws its
    /// track only. A month with an unavailable change draws a dashed empty track, the track capsule stroked with
    /// a dash. Hidden
    /// amounts keep every track on a fixed scale and hide the marks and the zero line. The tile hides the chart
    /// from assistive technology; the tile text carries the values.
    struct NativeNetWorthTileColumns: View {
        let months: [NativeNetWorthTileMonth]
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        private static let spacing: CGFloat = 8
        /// A thin capsule track, as the mockup's `.tcol .trk`.
        private static let width: CGFloat = 6
        private static let radius: CGFloat = 3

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
                    ForEach(months, id: \.date) { month in column(month, height: height, zero: zero) }
                }
                if hasLoss {
                    Rectangle().fill(colors.neutral).frame(height: NativeChartStyle.ruleWidth)
                        .offset(y: zero - NativeChartStyle.ruleWidth / 2)
                }
            }
        }

        private func column(_ month: NativeNetWorthTileMonth, height: CGFloat, zero: CGFloat) -> some View {
            ZStack(alignment: .top) {
                if month.change == nil, !hidden {
                    RoundedRectangle(cornerRadius: Self.radius)
                        .strokeBorder(track, style: .init(lineWidth: 1, dash: NativeChartStyle.dash))
                } else {
                    RoundedRectangle(cornerRadius: Self.radius).fill(track)
                }
                if !hidden, let change = month.change, !change.isZero {
                    mark(change, height: height, zero: zero)
                }
            }
            .frame(width: Self.width, height: height)
            .frame(maxWidth: .infinity)
        }

        /// The ink column from the zero line up for a gain and down for a loss.
        private func mark(_ change: Money, height: CGFloat, zero: CGFloat) -> some View {
            let value = OverviewPresentation.geometry(change)
            let length = CGFloat(abs(value) / (scale.upperBound - scale.lowerBound)) * height
            return RoundedRectangle(cornerRadius: min(Self.radius, length / 2)).fill(colors.ink)
                .frame(height: length)
                .offset(y: value > 0 ? zero - length : zero)
        }

        private var labels: some View {
            HStack(spacing: Self.spacing) {
                ForEach(months, id: \.date) { month in
                    Text(
                        NativeFinancialDay.display(month.date) ?? .distantPast,
                        format: .dateTime.month(.narrow)
                    )
                    .font(.caption2).foregroundStyle(OverviewColors.secondaryLabel)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    /// The line of the Liabilities tile: the trend-line rule in the compact form, with the earlier snapshots
    /// neutral, the current period tinted and heavier, and the end dot in the tint. Hidden amounts draw the
    /// 3 pt neutral track only.
    struct NativeLiabilitiesTileLine: View {
        let points: [NativeTrendPoint]
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            NativeTrendLineChart(points: points, compact: true)
                // The line and the end dot keep clear of the edge of the frame.
                .padding(.vertical, 8)
                .background(alignment: .center) {
                    Capsule().fill(OverviewColors(palette: palette).ink.opacity(NativeChartStyle.trackOpacity(scheme)))
                        .frame(height: hidden ? 3 : 0)
                }
        }
    }
#endif
