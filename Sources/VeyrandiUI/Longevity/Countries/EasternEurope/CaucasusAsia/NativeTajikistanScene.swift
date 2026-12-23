#if os(iOS)
    import SwiftUI

    enum NativeTajikistanScene {
        static let pamir: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.peak(
                NativeEasternEuropePeak(apex: (86, 48), left: 32, right: 142, base: 122, snow: 0.4, tint: ink.haze))
            brush.peak(
                NativeEasternEuropePeak(apex: (206, 20), left: 130, right: 290, base: 122, snow: 0.48, tint: ink.haze))
            brush.peak(NativeEasternEuropePeak(apex: (146, 15), left: 72, right: 226, base: 122, snow: 0.5))
            brush.land(brush.dim(brush.sand, 0.22), [(34, 131), (62, 112), (96, 102), (150, 98), (221, 94)])
        }

        static let gate: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), brick = brush.clay
            brush.land(brush.sand, [(56, 131), (82, 114), (110, 108), (150, 106), (190, 107), (221, 105)])
            let wall = brush.dim(brick, 0.06)
            brush.rampart(wall, (76, 92), (112, 86), height: 26)
            brush.rampart(wall, (190, 86), (221, 88), height: 26)
            for (left, base) in [(84.0, 108.0), (94, 106), (104, 104), (200, 106), (211, 106)] {
                brush.box(brush.dim(wall, 0.42), left, base - 9, 1.6, 5)
            }
            brush.block(brick, 132, 58, 38, 52)
            brush.box(brush.lit(brick, 0.4), 130.6, 56.4, 40.8, 2.2)
            brush.merlons(brick, 131, 56.8, 40, count: 7)
            brush.box(brush.dim(brick, 0.24), 136, 62, 30, 48)
            for index in 0..<7 {
                let left = 138 + Double(index) * 4
                brush.shape(
                    brush.lit(brick, 0.44), [(left, 65.4), (left + 1.5, 63.6), (left + 3, 65.4), (left + 1.5, 67.2)])
            }
            brush.pointed(brush.lit(brick, 0.44), 151, 111, 25, 42)
            brush.pointed(brush.dim(brick, 0.46), 151, 111, 21, 38)
            brush.pointed(ink.deep, 151, 111, 13, 26)
            brush.box(brush.dim(ink.roof, 0.46), 144.6, 97, 5.8, 14)
            brush.box(brush.dim(ink.roof, 0.46), 151.6, 97, 5.8, 14)
            for center in [120.0, 182] { tower(brush, center, brick) }
        }

        private static func tower(_ brush: NativeEasternEuropeBrush, _ center: Double, _ brick: Color) {
            let ink = brush.ink
            brush.drum(brick, (center, 113), 32, 58, top: 0.8)
            for (top, wide) in [(66.0, 27.0), (78, 28.6), (90, 30), (102, 31)] {
                brush.band(brush.dim(brick, 0.2), (center, top), wide, 1.2, sag: 1.4)
            }
            for (side, top) in [(-7.0, 71.0), (3, 71), (-9, 95), (4, 96), (-3, 84)] {
                brush.box(brush.dim(brick, 0.3), center + side, top, 4, 1.1)
            }
            brush.box(ink.deep, center - 1.4, 86, 2, 6)
            brush.band(brush.lit(brick, 0.4), (center, 54), 27.4, 2.2, sag: 1.2)
            brush.drum(brick, (center, 55), 18, 17, top: 0.92)
            for side in [-5.6, -1.4, 2.8] {
                brush.arch(brush.lit(brick, 0.4), center + side, 52, 3.8, 9.4)
                brush.arch(ink.deep, center + side, 52, 2.4, 8)
            }
            brush.band(brush.dim(ink.roof, 0.52), (center, 37.4), 18, 2.6, sag: 1)
            brush.context.dome(center, base: 38, width: 17, height: 9, brick)
            brush.shape(
                brush.lit(brick, 0.34), [(center - 7, 37), (center - 5.6, 32), (center - 2, 29.6), (center - 3.4, 37)])
            brush.box(ink.deep, center - 0.5, 26, 1, 3.6)
        }

        static let road: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for row in 0..<4 {
                let half = 12 + Double(row) * 2, top = 109.4 + Double(row) * 2
                brush.box(brush.lit(brush.sand, 0.5), 151 - half, top, half * 2, 1.1)
                brush.box(brush.dim(brush.sand, 0.24), 151 - half, top + 1.1, half * 2, 0.9)
            }
            for (center, tall) in [(57.0, 25.0), (65, 31), (212, 32), (219, 26)] {
                brush.spindle(center, 121, 7, tall)
            }
            brush.tree(200, 121, 14, 18)
            for (left, wide) in [(94.0, 13.0), (124, 11), (172, 14), (186, 11)] { brush.shrub(left, 119.6, wide, 5.4) }
            brush.shape(brush.dim(ink.stone, 0.3), [(20, 130), (36, 118.6), (221, 118), (221, 130)])
            brush.shape(ink.pale, [(34, 120), (36, 118.6), (221, 118), (221, 119.2)])
            for left in stride(from: 44.0, to: 218, by: 17) { brush.box(ink.pale, left, 125.6, 9, 1) }
            context.ground(ink)
        }

        static func truck(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bounce = sin(travel * 40) * 0.25
            let brush = NativeEasternEuropeBrush(context, ink).moved(20 + 52 * travel, 128.4),
                wood = brush.dim(ink.roof, 0.3)
            for index in 0..<9 {
                let left = 1.4 + Double(index % 5) * 4.6 + (index > 4 ? 2.3 : 0), top = index > 4 ? -20.6 : -17
                brush.oval([ink.leaf, ink.accent, brush.lit(ink.leaf, 0.3)][index % 3], left, top + bounce, 5.2, 4.8)
            }
            brush.box(ink.deep, 1, -5.4, 42, 2)
            brush.box(wood, 0, -14 + bounce, 26, 8.4)
            brush.line(brush.lit(wood, 0.4), 0.9, [(0.4, -11.2 + bounce), (25.6, -11.2 + bounce)])
            brush.line(brush.lit(wood, 0.4), 0.9, [(0.4, -8.4 + bounce), (25.6, -8.4 + bounce)])
            for post in [0.0, 8.4, 16.8, 24.8] { brush.box(brush.shade(wood), post, -14.8 + bounce, 1.2, 9.4) }
            brush.shape(
                ink.accent,
                [(27, -5), (27, -18), (28.4, -19.4), (35, -19.4), (38, -12.6), (43, -11.6), (44.4, -9.6), (44.4, -5)]
                    .map {
                        ($0.0, $0.1 + bounce)
                    })
            brush.shape(
                ink.deep, [(29.4, -17.4), (34, -17.4), (36.2, -12.4), (29.4, -12.4)].map { ($0.0, $0.1 + bounce) })
            brush.box(ink.pale, 27, -8.4 + bounce, 17.4, 1.1)
            brush.box(ink.ridge, 43, -9 + bounce, 1.8, 3.4)
            brush.oval(ink.pale, 41.6, -10.6 + bounce, 2, 2)
            brush.box(ink.ridge, 40, -5.4, 5.4, 1.6)
            for center in [7.0, 14.4, 37] { brush.roller(center, 0, 3.2, travel * 17) }
        }
    }
#endif
