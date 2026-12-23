#if os(iOS)
    import SwiftUI

    enum NativeSerbiaScene {
        static let gorge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 92, y: 42), radius: 12, ink)
            brush.land(ink.haze, [(30, 122), (52, 104), (74, 92), (96, 88), (124, 78), (170, 60), (221, 52)])
            brush.land(ink.slope, [(56, 122), (82, 106), (112, 98), (140, 80), (168, 62), (196, 46), (221, 40)])
            brush.shape(
                brush.dim(ink.slope, 0.2),
                [(196, 46), (208, 42.6), (221, 40), (221, 122), (170, 122), (184, 90), (178, 70)])
            brush.land(brush.dim(ink.leaf, 0.2), [(128, 122), (150, 98), (176, 76), (200, 62), (221, 54)])
            for (center, base) in [(172.0, 82.0), (186, 74), (202, 64), (214, 60)] {
                brush.tree(center, base, 11, 14, brush.dim(ink.leaf, 0.08))
            }
        }

        private struct Tower {
            let left: Double, top: Double, width: Double, base: Double
            var roofed = false
        }

        private static func tower(_ brush: NativeEasternEuropeBrush, _ spot: Tower) {
            let stone = brush.sand, wide = spot.width
            brush.block(stone, spot.left, spot.top, wide, spot.base - spot.top)
            for (part, drop) in [(0.1, 9.0), (0.38, 14), (0.14, 22), (0.36, 29), (0.08, 36), (0.4, 43)]
            where spot.top + drop < spot.base - 3 {
                brush.box(brush.dim(stone, 0.2), spot.left + wide * part, spot.top + drop, wide * 0.26, 1)
            }
            for (part, drop) in [(0.32, 5.0), (0.44, 18), (0.3, 32)] where spot.top + drop < spot.base - 9 {
                brush.box(brush.ink.deep, spot.left + wide * part, spot.top + drop, 1.9, 5)
            }
            if spot.roofed {
                let roof = brush.dim(brush.ink.roof, 0.4), rise = wide * 0.72
                brush.box(brush.dim(roof, 0.3), spot.left - 0.6, spot.top - 2, wide + 1.2, 2.2)
                brush.shape(
                    roof,
                    [
                        (spot.left - 2.4, spot.top - 1.6), (spot.left + wide / 2, spot.top - rise),
                        (spot.left + wide + 2.4, spot.top - 1.6),
                    ])
                brush.shape(
                    brush.shade(roof),
                    [
                        (spot.left + wide * 0.66, spot.top - 1.6), (spot.left + wide / 2, spot.top - rise),
                        (spot.left + wide + 2.4, spot.top - 1.6),
                    ])
            } else {
                brush.box(brush.lit(stone, 0.4), spot.left - 1, spot.top - 0.6, wide + 2, 1.6)
                brush.merlons(stone, spot.left - 1, spot.top - 0.4, wide + 2, count: wide > 14 ? 4 : 3)
            }
        }

        static let fortress: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), rock = brush.dim(brush.sand, 0.36)
            brush.shape(
                rock,
                [
                    (108, 122), (118, 112), (126, 98), (138, 88), (150, 76), (164, 66), (180, 58), (196, 54), (208, 60),
                    (221, 72), (221, 122),
                ])
            brush.shape(
                brush.lit(rock, 0.3),
                [(126, 98), (138, 88), (150, 76), (164, 66), (180, 58), (170, 74), (156, 88), (144, 102), (136, 112)])
            brush.shape(
                brush.dim(rock, 0.3), [(196, 54), (208, 60), (221, 72), (221, 122), (196, 122), (204, 96), (194, 76)])
            for crack in [
                [(178.0, 72.0), (172, 86), (178, 100)], [(150, 94), (146, 106)], [(188, 90), (184, 104), (190, 116)],
            ] {
                brush.line(brush.dim(rock, 0.44), 0.9, crack)
            }
            for (left, base) in [(160.0, 84.0), (178, 92), (134, 108), (196, 82), (166, 108)] {
                brush.shrub(left, base, 10, 4.4)
            }
            let wall = brush.dim(brush.sand, 0.06)
            brush.rampart(wall, (152, 74), (190, 48), height: 13)
            brush.rampart(wall, (122, 98), (156, 76), height: 14)
            brush.rampart(wall, (194, 50), (216, 84), height: 14)
            tower(brush, Tower(left: 182, top: 22, width: 17, base: 62))
            tower(brush, Tower(left: 146, top: 46, width: 15, base: 88, roofed: true))
            tower(brush, Tower(left: 204, top: 56, width: 16, base: 96, roofed: true))
            brush.rampart(wall, (126, 104), (172, 100), height: 17)
            brush.rampart(wall, (172, 100), (210, 94), height: 20)
            tower(brush, Tower(left: 116, top: 78, width: 17, base: 120))
            tower(brush, Tower(left: 162, top: 78, width: 17, base: 120))
        }

        static let river: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), stone = brush.sand
            brush.drum(stone, (200, 122), 30, 30)
            brush.crown(stone, 200, 92.4, 31, count: 6)
            for center in [190.0, 199, 207] { brush.arch(ink.deep, center, 106, 2.6, 6) }
            brush.band(brush.dim(stone, 0.2), (200, 109), 30, 1.2)
            brush.arch(ink.deep, 146, 121, 8, 13)
            brush.arch(brush.dim(stone, 0.36), 146.8, 121, 5, 10)
            for (left, base, wide) in [(98.0, 122.0, 15.0), (134, 121, 9), (176, 121, 11)] {
                brush.shrub(left, base, wide, 6)
            }
            for (left, wide) in [(108.0, 14.0), (152, 16), (212, 14)] {
                brush.boulder(brush.dim(stone, 0.36), left, 122.4, wide, 5)
            }
            context.water(top: 119.6, from: 8, ink)
            brush.box(ink.pale, 104, 119.6, 117, 0.9)
            brush.ripples([(44, 122.6, 15), (118, 125, 14), (152, 126.4, 16), (190, 123.6, 18)])
            context.ground(ink)
        }

        static func barge(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(16 + 34 * travel, 126.4 + sin(travel * 12) * 0.3)
            brush.wake(-12, -1.4, 13, travel * 20)
            brush.block(ink.pale, 3, -14, 13, 8)
            brush.box(ink.deep, 4.4, -12.4, 10, 2.8)
            brush.box(ink.pale, 9, -12.4, 1, 2.8)
            brush.box(brush.shade(ink.roof), 2, -15.4, 15, 1.7)
            brush.line(ink.deep, 0.9, [(12, -15), (12, -22)])
            brush.line(ink.ridge, 0.8, [(12, -20.6), (17.6, -14.4)])
            brush.oval(ink.accent, 10.9, -23.4, 2.2, 2.2)
            brush.block(ink.ridge, 0, -11, 3.4, 5)
            for (index, left) in [19.0, 28, 37, 46].enumerated() {
                brush.block([ink.roof, ink.stone, ink.leaf, ink.roof][index], left, -10.4, 8.4, 5)
                for part in [2.2, 4.2] { brush.box(ink.deep, left + part, -9.4, 0.8, 3) }
            }
            brush.shape(ink.accent, [(-3, -7), (57, -7), (62, -9), (58, -2), (52, 1.6), (0, 1.6), (-2, -1)])
            brush.shape(brush.shade(ink.accent), [(-2.4, -2.6), (58.6, -2.6), (58, -2), (52, 1.6), (0, 1.6), (-2, -1)])
            brush.line(ink.pale, 0.9, [(-2.6, -5.4), (56.6, -5.4), (60, -6.8)])
            brush.shape(ink.pale, [(50, 1.6), (56, -1 + sin(travel * 20) * 0.6), (61, 1.6)])
        }
    }
#endif
