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
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.colorSchemeContrast) private var contrast

        private static let width: CGFloat = 12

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
                        .font(Font.allo(.caption2, weight: column.state == .current ? .medium : .regular))
                        .foregroundStyle(column.state == .current ? Color.primary : OverviewColors.secondaryLabel)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }
#endif
