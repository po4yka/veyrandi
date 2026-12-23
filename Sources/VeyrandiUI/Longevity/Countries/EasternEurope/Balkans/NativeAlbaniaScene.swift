#if os(iOS)
    import SwiftUI

    enum NativeAlbaniaScene {
        private static func deck(_ place: Double) -> Double { 113 - 5 * sin(.pi * min(max((place - 36) / 190, 0), 1)) }

        static let hill: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.peak(NativeEasternEuropePeak(apex: (106, 44), left: 52, right: 172, base: 122, tint: ink.haze))
            brush.peak(NativeEasternEuropePeak(apex: (150, 14), left: 66, right: 244, base: 122, snow: 0.3))
            let slope = ink.leaf.mix(with: ink.slope, by: 0.42), sand = brush.sand
            brush.land(slope, [(66, 122), (84, 98), (106, 74), (132, 59), (160, 53), (192, 48), (221, 46)])
            brush.land(brush.dim(slope, 0.2), [(96, 122), (112, 88), (138, 72), (170, 66), (221, 62)])
            brush.rampart(sand, (134, 53), (221, 41), height: 9)
            brush.shape(brush.dim(sand, 0.2), [(134, 59), (221, 47), (221, 50), (134, 62)])
            for (left, top, wide) in [(128.0, 44.0, 12.0), (168, 38, 12), (204, 32, 13)] {
                brush.block(sand, left, top, wide, 20)
                brush.merlons(sand, left, top, wide, count: 3)
                brush.box(ink.deep, left + 3, top + 5, 1.8, 4.6)
            }
        }

        private static func home(_ brush: NativeEasternEuropeBrush, _ left: Double, _ top: Double, _ wide: Double) {
            let ink = brush.ink, sand = brush.sand
            brush.block(brush.dim(sand, 0.1), left + 1.6, top + 8, wide - 3.2, 8)
            brush.arch(ink.deep, left + wide * 0.32, top + 16, 3.6, 6)
            brush.box(brush.dim(sand, 0.4), left + 1.6, top + 9.4, wide - 3.2, 1)
            brush.block(ink.pale, left, top, wide, 9.4)
            brush.panes(CGRect(x: left + 2.2, y: top + 2, width: wide - 4.4, height: 5.4), columns: 5, rows: 1)
            brush.box(brush.shade(ink.roof), left + 1.2, top + 7.4, wide - 2.4, 0.9)
            brush.block(ink.pale, left + wide * 0.7, top - 7.4, 2.2, 5)
            brush.tiles(ink.roof, CGRect(x: left, y: top - 5.4, width: wide, height: 5.4), inset: 5, eave: 2.4)
        }

        static let houses: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.spindle(131, 78, 5.6, 19)
            brush.spindle(196, 74, 5.6, 18)
            for (left, top, wide) in [(140.0, 67.0, 22.0), (168, 63, 23), (199, 60, 24)] {
                home(brush, left, top, wide)
            }
            brush.shrub(160, 84, 11, 6)
            brush.tree(112, 92, 11, 16)
            for (left, top, wide) in [(119.0, 80.0, 23.0), (149, 77, 22), (178, 76, 22), (206, 74, 22)] {
                home(brush, left, top, wide)
            }
            brush.spindle(125, 106, 6.4, 24)
            brush.shrub(140, 98, 12, 6)
            brush.shrub(170, 96, 11, 6)
            for (left, top, wide) in [(131.0, 92.0, 23.0), (161, 91, 23), (191, 90, 24)] {
                home(brush, left, top, wide)
            }
            for (center, wide, tall) in [
                (90.0, 13.0, 18.0), (128, 9, 14), (157.6, 9, 15), (187.6, 8, 14), (217, 11, 18), (78, 11, 13),
            ] { brush.tree(center, 113, wide, tall) }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), sand = brush.sand
            context.water(top: 120, from: 26, ink)
            let edge: [(Double, Double)] = stride(from: 44.0, through: 224, by: 6).map { ($0, deck($0)) }
            brush.shape(sand, edge + [(224, 127), (54, 127), (36, 122)])
            brush.shape(
                brush.lit(sand, 0.5), edge.map { ($0.0, $0.1 - 2.2) } + edge.reversed().map { ($0.0, $0.1 + 0.6) })
            brush.shape(
                brush.dim(sand, 0.24), edge.map { ($0.0, $0.1 + 0.8) } + edge.reversed().map { ($0.0, $0.1 + 1.8) })
            for (center, wide, tall) in [
                (68.0, 15.0, 7.4), (92, 19, 9.6), (120, 23, 11.6), (150, 23, 11.6), (178, 19, 9.6), (202, 15, 7.8),
                (223, 13, 6.4),
            ] {
                brush.arch(brush.dim(sand, 0.42), center, 128, wide, tall + 1)
                brush.arch(ink.mid, center + 1.2, 128, wide - 2.8, tall - 0.6)
                brush.arch(brush.dim(sand, 0.5), center + wide / 2 + 2.6, 118.6, 2, 3.4)
                brush.shape(
                    brush.lit(sand, 0.4),
                    [(center + wide / 2 + 0.6, 128), (center + wide / 2 + 2.6, 119.6), (center + wide / 2 + 4.6, 128)])
            }
            brush.box(ink.mid, 46, 126.6, 175, 2.6)
            brush.ripples([(80, 127.2, 10), (134, 127, 12), (186, 127.2, 10)])
            context.ground(ink)
        }

        static func van(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 47 + 42 * travel, tilt = (deck(left + 24) - deck(left + 4)) / 20 * 57
            let brush = NativeEasternEuropeBrush(context, ink).moved(left, deck(left + 14) - 0.6)
                .turned(tilt, (14, 0))
            let bounce = sin(travel * 40) * 0.25
            for (start, wide) in [(5.0, 6.0), (12, 5)] {
                brush.box(brush.shade(ink.roof), start, -18.4 + bounce, wide, 3)
                brush.box(ink.pale, start + wide * 0.4, -18.4 + bounce, 0.9, 3)
            }
            brush.line(ink.deep, 0.8, [(3, -15.4 + bounce), (19, -15.4 + bounce)])
            brush.shape(
                ink.accent,
                [(0, -14), (1.4, -15), (19.6, -15), (24, -8.6), (29, -7), (29.6, -2.2), (0, -2.2)].map {
                    ($0.0, $0.1 + bounce)
                })
            brush.box(ink.pale, 0, -6.4 + bounce, 29.4, 1.2)
            brush.box(brush.shade(ink.accent), 0, -3.6 + bounce, 29.6, 1.6)
            for start in [2.0, 7.4, 12.8] { brush.box(ink.deep, start, -13 + bounce, 4.4, 4.4) }
            brush.shape(
                ink.deep, [(18, -13 + bounce), (19.4, -13 + bounce), (22.6, -8.6 + bounce), (18, -8.6 + bounce)])
            brush.line(brush.shade(ink.accent), 0.7, [(12.2, -8 + bounce), (12.2, -3 + bounce)])
            brush.box(ink.pale, 28, -5.6 + bounce, 1.6, 1.6)
            for center in [6.0, 23.4] { brush.roller(center, 0, 2.9, travel * 20) }
        }
    }
#endif
