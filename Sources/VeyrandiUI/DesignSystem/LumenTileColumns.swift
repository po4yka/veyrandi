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

    /// Thin capsule columns on full-height tracks (DESIGN.md section 5, the compact column rule). Earlier periods
    /// are ink, the current period is the palette tint, and the future periods are stubs, so the chart reads as
    /// "so far" at a glance. The marks grow from the base one after another when the tile first shows, and move to
    /// new heights when the period changes. Hidden amounts keep the tracks and the stubs and hide every mark.
    struct LumenTileColumns: View {
        let columns: [LumenTileColumn]
        var showsLabels = true
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth

        private static let width: CGFloat = 10

        private var colors: OverviewColors { .init(palette: palette) }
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
                        Capsule().fill(column.state == .current ? Lumen.tint(palette) : colors.ink)
                            .frame(height: max(Self.width, height * column.value / top))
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
