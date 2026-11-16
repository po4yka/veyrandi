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
        private static let radius: CGFloat = 4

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
#endif
