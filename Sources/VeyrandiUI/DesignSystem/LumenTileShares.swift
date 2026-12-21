#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenTileShare: Hashable, Identifiable {
        let id: String
        let share: Double
        let color: Color
    }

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
            .font(Font.allo(.footnote)).monospacedDigit()
        }
    }

    struct LumenTileRank: Hashable, Identifiable {
        let id: Int
        let name: String
        let percent: String
        let share: Double?
        let color: Color
    }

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
                .fontWeight(lead ? .medium : .regular)
                .foregroundStyle(lead ? Color.primary : OverviewColors.secondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
            let percent = Text(verbatim: rank.percent)
                .fontWeight(lead ? .medium : .regular)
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
            .font(Font.allo(.footnote)).monospacedDigit()
        }

        private func bar(_ rank: LumenTileRank) -> some View {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    let width = geometry.size.width * (rank.share ?? 0) / top
                    if rank.share == nil {
                        Capsule().strokeBorder(track, style: .init(lineWidth: 1, dash: NativeChartStyle.dash))
                    } else {
                        Capsule().fill(track)
                    }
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
