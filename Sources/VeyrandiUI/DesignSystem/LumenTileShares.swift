#if os(iOS)
    import SwiftUI

    /// One part of a tile share bar. `share` is a geometry hint from 0 to 1; the legend carries the exact percent.
    struct LumenTileShare: Hashable, Identifiable {
        let id: String
        let share: Double
        let color: Color
    }

    /// A gapped share bar: one rounded segment for each part, a surface gap between them (DESIGN.md section 5, the
    /// share strip). The segments open from the leading edge when the tile first shows. With `parts` empty, for
    /// hidden amounts or an unavailable share, the bar draws its track only.
    struct LumenTileShareBar: View {
        let parts: [LumenTileShare]
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth

        private static let gap: CGFloat = 3
        private static let radius: CGFloat = 5

        var body: some View {
            GeometryReader { geometry in
                let visible = parts.filter { $0.share > 0 }
                let usable = max(0, geometry.size.width - Self.gap * CGFloat(max(0, visible.count - 1)))
                ZStack(alignment: .leading) {
                    if visible.isEmpty {
                        let ink = OverviewColors(palette: palette).ink
                        Capsule().fill(ink.opacity(NativeChartStyle.trackOpacity(scheme)))
                    } else {
                        HStack(spacing: Self.gap) {
                            ForEach(visible) { part in
                                RoundedRectangle(cornerRadius: Self.radius, style: .continuous).fill(part.color)
                                    .frame(width: max(2, usable * part.share))
                            }
                        }
                        // Many small parts at their minimum width stay inside the bar.
                        .frame(width: geometry.size.width, alignment: .leading)
                        .clipShape(.rect(cornerRadius: Self.radius, style: .continuous))
                        .scaleEffect(x: growth, anchor: .leading)
                        .opacity(growth > 0 ? 1 : 0)
                    }
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: parts)
            .animation(reduceMotion ? nil : Motion.settle(Motion.long), value: growth)
        }
    }

    /// A legend row of a share chart: the color key, the name, and the whole percent at the trailing edge with
    /// tabular digits. At an accessibility text size the percent moves under the name, so no name truncates.
    struct LumenTileLegendRow: View {
        let color: Color
        let name: String
        let percent: String
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .caption) private var keySide: CGFloat = 8

        var body: some View {
            let key = RoundedRectangle(cornerRadius: keySide / 4, style: .continuous).fill(color)
                .frame(width: keySide, height: keySide).accessibilityHidden(true)
            Group {
                if textSize.isAccessibilitySize {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        key
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: name).fixedSize(horizontal: false, vertical: true)
                            Text(verbatim: percent).foregroundStyle(OverviewColors.secondaryLabel)
                        }
                    }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        key
                        Text(verbatim: name).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        Text(verbatim: percent).foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
            }
            .font(.caption).monospacedDigit()
        }
    }

    /// One row of a tile rank list. `share` is a geometry hint (zero or more; nil when the share is not known);
    /// `percent` is the exact shown text.
    struct LumenTileRank: Hashable, Identifiable {
        let id: Int
        let name: String
        let percent: String
        let share: Double?
        let color: Color
    }

    /// A ranked list where each row is its own legend: the name, the percent at the trailing edge, and under them a
    /// thin bar in the color of the row. The bars share one scale, with the largest row at the full width, so the
    /// list reads as an order before a number is read. The first row is the subject of the tile and takes the
    /// emphasis. The bars open from the leading edge one after another when the tile first shows. With `ranks` empty,
    /// for hidden amounts or no data, the list draws three tracks only. At an accessibility text size the percent
    /// moves under the name, so no name truncates.
    struct LumenTileRanks: View {
        let ranks: [LumenTileRank]
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth

        private static let barHeight: CGFloat = 4

        private var track: Color {
            OverviewColors(palette: palette).ink.opacity(NativeChartStyle.trackOpacity(scheme))
        }

        private var top: Double { max(ranks.compactMap(\.share).max() ?? 0, .leastNonzeroMagnitude) }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                if ranks.isEmpty {
                    ForEach(0..<3, id: \.self) { _ in
                        Capsule().fill(track).frame(height: Self.barHeight).padding(.vertical, 4)
                    }
                    .accessibilityHidden(true)
                } else {
                    ForEach(ranks) { rank in
                        VStack(alignment: .leading, spacing: 4) {
                            names(rank)
                            bar(rank)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: ranks)
        }

        @ViewBuilder private func names(_ rank: LumenTileRank) -> some View {
            let lead = rank.id == ranks.first?.id
            let name = Text(verbatim: rank.name)
                .fontWeight(lead ? .semibold : .regular)
                .foregroundStyle(lead ? Color.primary : OverviewColors.secondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
            let percent = Text(verbatim: rank.percent)
                .fontWeight(lead ? .semibold : .regular)
                .foregroundStyle(lead ? Color.primary : OverviewColors.secondaryLabel)
            Group {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 2) {
                        name
                        percent
                    }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        name
                        Spacer(minLength: 4)
                        percent
                    }
                }
            }
            .font(.caption).monospacedDigit()
        }

        private func bar(_ rank: LumenTileRank) -> some View {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    let width = geometry.size.width * (rank.share ?? 0) / top
                    if rank.share == nil {
                        // A share that is not known is not a zero: the track is dashed.
                        Capsule().strokeBorder(track, style: .init(lineWidth: 1, dash: NativeChartStyle.dash))
                    } else {
                        Capsule().fill(track)
                    }
                    // A part shorter than its round cap does not show; the percent text has the value.
                    if width >= Self.barHeight {
                        Capsule().fill(rank.color)
                            .frame(width: width)
                            .scaleEffect(x: growth, anchor: .leading)
                            .opacity(growth > 0 ? 1 : 0)
                            .animation(
                                reduceMotion ? nil : Motion.settle(Motion.long).delay(Lumen.growthDelay(rank.id)),
                                value: growth)
                    }
                }
            }
            .frame(height: Self.barHeight)
            .accessibilityHidden(true)
        }
    }
#endif
