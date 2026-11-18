#if os(iOS)
    import SwiftUI

    /// One column of a tile column chart. `value` is a geometry hint only (zero or more); the tile text carries the
    /// exact amount.
    struct LumenTileColumn: Hashable, Identifiable {
        enum State: Hashable {
            /// A past period with a complete value.
            case past
            /// The period of today: the mark takes the palette tint and the label is bold.
            case current
            /// A period after today: a short stub, no track.
            case future
            /// A past period without a complete value: a dashed track.
            case unavailable
        }

        let id: Int
        let label: String
        let value: Double
        let state: State
    }

    /// Capsule columns on full-height tracks (DESIGN.md section 5, the compact column rule). Earlier periods are
    /// ink, lit from the top; the current period is the palette tint with a soft light of its own in dark mode; the
    /// future periods are stubs, so the chart reads as "so far" at a glance. Reduce Transparency and Increase
    /// Contrast remove the light. The marks grow from the base one after another when the tile first shows, and move to
    /// new heights when the period changes. Hidden amounts keep the tracks and the stubs and hide every mark.
    struct LumenTileColumns: View {
        let columns: [LumenTileColumn]
        var showsLabels = true
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.colorSchemeContrast) private var contrast

        private static let width: CGFloat = 12

        /// The light of the current column: dark mode only, where a glow reads as light and not as a smudge.
        private var glow: Double {
            scheme == .dark && !reduceTransparency && contrast != .increased ? 0.5 : 0
        }

        private var colors: OverviewColors { .init(palette: palette) }
        private var plainFill: LinearGradient { Lumen.columnFill(colors.ink, plain: contrast == .increased) }
        private var track: Color { colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)) }
        private var top: Double { max(1, columns.map(\.value).max() ?? 0) }

        var body: some View {
            VStack(spacing: 6) {
                GeometryReader { geometry in
                    HStack(alignment: .bottom, spacing: 0) {
                        ForEach(columns) { column in
                            bar(column, height: geometry.size.height).frame(maxWidth: .infinity)
                        }
                    }
                }
                if showsLabels { labels }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: columns)
            // DESIGN.md section 10: hide replaces the marks at once; only the show fades them in.
            .animation(reduceMotion || hidden ? nil : Motion.fade, value: hidden)
        }

        private func bar(_ column: LumenTileColumn, height: CGFloat) -> some View {
            ZStack(alignment: .bottom) {
                switch column.state {
                case .future:
                    Capsule().fill(track).frame(height: Self.width)
                case .unavailable where hidden:
                    // Hidden amounts keep one plain track, as the Net worth columns do.
                    Capsule().fill(track)
                case .unavailable:
                    Capsule().strokeBorder(track, style: .init(lineWidth: 1, dash: NativeChartStyle.dash))
                case .past, .current:
                    Capsule().fill(track)
                    if !hidden, column.value > 0 {
                        let current = column.state == .current
                        Capsule()
                            .fill(
                                current
                                    ? AnyShapeStyle(Lumen.tint(palette)) : AnyShapeStyle(plainFill)
                            )
                            .frame(height: max(Self.width, height * column.value / top))
                            .shadow(color: Lumen.tint(palette).opacity(current ? glow : 0), radius: 6)
                            .scaleEffect(y: growth, anchor: .bottom)
                            .animation(
                                reduceMotion ? nil : Motion.settle(Motion.long).delay(Lumen.growthDelay(column.id)),
                                value: growth)
                    }
                }
            }
            .frame(width: Self.width, height: height, alignment: .bottom)
        }

        private var labels: some View {
            HStack(spacing: 0) {
                ForEach(columns) { column in
                    Text(verbatim: column.label)
                        .font(column.state == .current ? .caption2.weight(.bold) : .caption2)
                        // The tint is for the mark; the label keeps the text contrast in full ink.
                        .foregroundStyle(column.state == .current ? Color.primary : OverviewColors.secondaryLabel)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }
#endif
