#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenTileColumn: Hashable, Identifiable {
        enum State: Hashable {
            case past
            case current
            case future
            case unavailable
        }

        let id: Int
        let label: String
        let value: Double
        let state: State
    }

    struct LumenTileColumns: View {
        let columns: [LumenTileColumn]
        var showsLabels = true
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth

        private static let width = NativeChartStyle.columnWidth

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
            .animation(reduceMotion || hidden ? nil : Motion.fade, value: hidden)
        }

        private func bar(_ column: LumenTileColumn, height: CGFloat) -> some View {
            ZStack(alignment: .bottom) {
                switch column.state {
                case .future:
                    Capsule().fill(track).frame(height: Self.width)
                case .unavailable where hidden:
                    Capsule().fill(track)
                case .unavailable:
                    Capsule().strokeBorder(track, style: .init(lineWidth: 1, dash: NativeChartStyle.dash))
                case .past, .current:
                    Capsule().fill(track)
                    if !hidden, column.value > 0 {
                        Capsule()
                            .fill(column.state == .current ? Lumen.tint(palette) : colors.ink)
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
                        .font(Font.allo(.caption2, weight: column.state == .current ? .medium : .regular))
                        .foregroundStyle(column.state == .current ? Color.primary : OverviewColors.secondaryLabel)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }
#endif
