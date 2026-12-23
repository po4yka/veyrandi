#if os(iOS)
    import SwiftUI

    enum NativeNigerScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(
                ink.slope,
                [
                    (56, 132), (76, 104), (88, 98), (98, 82), (108, 84), (118, 74), (132, 80), (146, 92), (176, 88),
                    (190, 74), (204, 70), (220, 78), (220, 132),
                ])
            context.westAfricaShape(
                ink.stone,
                [(98, 82), (108, 84), (118, 74), (116, 90), (108, 100), (98, 104), (90, 118), (76, 116), (88, 98)])
        }

        static let mosque: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [(112.0, 99.0, 34.0), (178.0, 95.0, 42.0)] {
                context.westAfricaBox(ink.westAfricaClay, left, top, width, 132 - top)
                context.westAfricaBox(ink.westAfricaClayShade, left + width * 0.68, top, width * 0.32, 132 - top)
                for horn in 0..<3 {
                    let center = left + 2.4 + Double(horn) * (width - 4.8) / 2
                    context.westAfricaCurve(
                        ink.westAfricaClay,
                        [
                            (center - 2.6, top + 3), (center - 1.6, top - 4), (center, top - 7),
                            (center + 1.6, top - 4), (center + 2.6, top + 3),
                        ])
                }
                context.westAfricaTeeth(
                    ink.pale, CGRect(x: left + 4, y: top + 4, width: width - 8, height: 4), count: 6)
            }
            let shape = Path.westAfricaCurve([
                (140, 138), (143, 100), (147.4, 66), (152, 36), (154.4, 17), (158, 15), (165.6, 15), (169.2, 17),
                (171.6, 36), (176, 66), (180.6, 100),
                (184, 138),
            ])
            context.fill(shape, with: .color(ink.roof))
            var clipped = context
            clipped.clip(to: shape)
            clipped.westAfricaShape(
                ink.westAfricaClayShade, [(164.4, 10), (190, 10), (190, 140), (168.4, 140), (166.4, 70)])
            for row in 0..<11 {
                let level = 23 + Double(row) * 8.6, half = 8 + (level - 18) * 0.135
                for stick in 0..<5 {
                    let part = Double(stick) / 4 * 2 - 1
                    context.westAfricaBox(ink.deep, 161.8 + part * (half + 0.6) - 1.7, level, 3.4, 1.4)
                }
            }
            for corner in [155.4, 161.8, 168.2] {
                context.westAfricaCurve(
                    ink.roof, [(corner - 1.8, 18), (corner - 1, 12), (corner, 9), (corner + 1, 12), (corner + 1.8, 18)])
            }
            for level in [27.4, 53.2, 79.0] { context.westAfricaBox(ink.deep, 160.2, level, 3.2, 5) }
        }

        static let square: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.haze, [(24, 142), (60, 124), (110, 120), (170, 121), (236, 118), (236, 142)])
            for (left, top, width) in [(188.0, 104.0, 8.0), (120.0, 107.0, 7.0)] {
                context.arches(CGRect(x: left, y: top, width: width * 1.6, height: 123 - top), count: 1, ink.deep)
            }
            for left in [204.0, 210.0] { context.westAfricaBox(ink.deep, left, 107, 3, 4) }
            context.ground(ink)
        }

        static func caravan(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let start = 4 + 40 * travel
            context.westAfricaLine(ink.deep, 0.8, [(start + 28, 112), (start + 37, 116), (start + 45, 112)])
            for index in 0..<2 {
                camel(
                    context.westAfricaLocal(start + Double(index) * 43, 129, scale: 0.98), ink,
                    travel + Double(index) * 0.05,
                    load: index == 0 ? ink.pale : ink.accent)
            }
        }

        private static func camel(
            _ local: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double, load: Color
        ) {
            local.westAfricaLegs(
                ink.westAfricaThatchShade, [(7, -14, 2.4), (22, -14, 0.6)], width: 2, reach: 2.4, travel)
            local.westAfricaLegs(ink.westAfricaThatch, [(4, -15, 0.4), (24, -15, 2.8)], width: 2.3, reach: 2.4, travel)
            local.westAfricaCurve(
                ink.westAfricaThatch,
                [
                    (1, -18), (5, -22.6), (10, -24), (13.6, -29), (18, -24.4), (24, -22.6), (28.4, -20.4), (31, -26),
                    (32.4, -32.6), (36, -34.6), (41.4, -31.4), (40.6, -29.4), (36, -29.4), (34.4, -23), (30, -15.6),
                    (22, -13.4), (12, -13), (3, -13.6),
                ])
            local.westAfricaShape(ink.westAfricaThatch, [(33, -33.4), (32.4, -36.4), (35, -34.4)])
            local.disc(CGPoint(x: 37, y: -32.4), 0.7, ink.deep)
            local.westAfricaShape(ink.ridge, [(8, -25), (19.6, -25), (20.6, -20.4), (7, -20.4)])
            local.westAfricaShape(load, [(7, -21.6), (20.6, -21.6), (20, -13.4), (8, -13.4)])
            local.westAfricaBox(ink.roof, 7.4, -18.6, 13, 1.8)
            local.westAfricaLine(ink.westAfricaThatch, 1, [(1.4, -18), (-0.4, -14), (0, -9)])
        }
    }
#endif
