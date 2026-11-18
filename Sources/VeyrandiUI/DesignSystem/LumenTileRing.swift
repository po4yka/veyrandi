#if os(iOS)
    import SwiftUI

    /// The progress ring of a tile: a neutral track and a lit part that starts at the top and runs clockwise.
    /// The lit part brightens toward its head and ends in a small bright core, so the head reads as
    /// the point that moves. `trim` is the part of the turn to light, from 0 to 1; `nil` draws the track only, for
    /// hidden amounts. A full turn is one plain color with no head. Increase Contrast draws the lit part in one plain
    /// color. The lit part grows from the top when the tile first shows.
    struct LumenTileRing: View {
        let trim: Double?
        var lineWidth: CGFloat = 10
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth

        var body: some View {
            let tint = Lumen.tint(palette)
            let ink = OverviewColors(palette: palette).ink
            let lit = (trim ?? 0) * growth
            GeometryReader { geometry in
                let side = min(geometry.size.width, geometry.size.height)
                let radius = max(0, (side - lineWidth) / 2)
                ZStack {
                    Circle().stroke(ink.opacity(NativeChartStyle.trackOpacity(scheme)), lineWidth: lineWidth)
                    if (trim ?? 0) > 0 {
                        Circle().trim(from: 0, to: lit)
                            .stroke(fill(tint, lit: lit), style: .init(lineWidth: lineWidth, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        if lit < 1, contrast != .increased {
                            Circle().fill(Color.white.opacity(0.85))
                                .frame(width: lineWidth * 0.4, height: lineWidth * 0.4)
                                .offset(y: -radius)
                                .rotationEffect(.degrees(360 * lit))
                        }
                    }
                }
                .frame(width: side - lineWidth, height: side - lineWidth)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .animation(reduceMotion ? nil : Motion.settle(Motion.lumenDuration), value: growth)
            .animation(reduceMotion ? nil : Motion.settle(), value: trim)
        }

        private func fill(_ tint: Color, lit: Double) -> AnyShapeStyle {
            guard lit < 1, contrast != .increased else { return AnyShapeStyle(tint) }
            return AnyShapeStyle(
                // The last stop returns to the soft color, so the round cap before the start is soft too.
                AngularGradient(
                    stops: [
                        .init(color: tint.opacity(0.5), location: 0), .init(color: tint, location: lit),
                        .init(color: tint.opacity(0.5), location: 1),
                    ], center: .center))
        }
    }
#endif
