#if os(iOS)
    import SwiftUI

    extension NativeDenmarkScene {
        static let quay: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.mid, [(14, 132), (28, 120), (220, 120), (220, 132)])
            for index in 0..<12 {
                context.westernEuropeBars(ink.westernEuropeTar, [[92 + Double(index) * 11.4, 116.4, 1.8, 7]])
            }
            moored(context, ink, at: 172, hull: ink.leaf)
            context.westernEuropeWaves(
                ink.pale, [CGPoint(x: 34, y: 126), CGPoint(x: 116, y: 126.4), CGPoint(x: 150, y: 123.6)], width: 13)
            context.ground(ink)
        }

        static func moored(_ context: GraphicsContext, _ ink: NativeCountryInk, at left: Double, hull: Color) {
            context.westernEuropeLine(ink.westernEuropeBrown, 1.4, [(left + 18, 118), (left + 18, 74)])
            context.westernEuropeLine(
                ink.westernEuropeBrown, 1.1, [(left + 6, 112), (left + 18, 109.4), (left + 34, 112)])
            context.westernEuropeLine(ink.haze, 2.2, [(left + 8, 110.6), (left + 17, 108.8)])
            context.westernEuropeLine(ink.deep, 0.7, [(left - 4, 115), (left + 18, 76), (left + 38, 116)])
            context.westernEuropeShapes([
                (hull, [(left - 2, 116), (left + 42, 115), (left + 38, 126), (left + 4, 126)]),
                (ink.pale, [(left - 2.6, 115.4), (left + 42.6, 114.4), (left + 42, 116.4), (left - 1.8, 117.4)]),
                (ink.deep, [(left + 2.6, 123), (left + 39.4, 123), (left + 38, 126), (left + 4, 126)]),
            ])
        }

        static func ketch(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 6 + 38 * travel, y: 127 + sin(travel * 14) * 0.6)
            let foam = 1 + 0.25 * sin(travel * 28)
            local.westernEuropeShapes([
                (ink.pale, [(-6 * foam, 0.8), (6, -1.8), (8, 1.2)]),
                (ink.pale, [(38, 0.6), (43, -2.6), (47 * foam, 1.2)]),
            ])
            local.rotate(by: .degrees(sin(travel * 10) * 1.6))
            let puff = 1 + sin(travel * 13) * 0.6, wood = ink.westernEuropeBrown
            local.westernEuropeLine(wood, 1.3, [(26, -6), (26, -43)])
            local.westernEuropeLine(wood, 1.1, [(10.4, -6), (10.4, -30)])
            local.westernEuropeLine(wood, 1.1, [(42, -9), (54, -13)])
            local.westernEuropeShapes([
                (ink.westernEuropeSand, [(25, -34), (25, -10), (12.4, -10), (15.4 - puff * 0.4, -29)]),
                (ink.stone, [(25, -20), (25, -10), (12.4, -10), (13.8, -20)]),
                (ink.westernEuropeSand, [(24.8, -42), (24.8, -35.6), (16.4, -30.6)]),
                (ink.westernEuropeSand, [(9.4, -26), (9.4, -10), (-0.4, -10), (2, -22)]),
                (ink.stone, [(9.4, -16), (9.4, -10), (-0.4, -10), (0.9, -16)]),
                (ink.haze, [(27.4, -38), (41 + puff, -12), (31 + puff, -14)]),
                (ink.westernEuropeSand, [(30.4, -35), (52 + puff * 0.4, -13.6), (43 + puff, -13.6)]),
            ])
            local.westernEuropeLine(wood, 1, [(12, -9.4), (25.6, -9.4)])
            local.westernEuropeLine(wood, 1, [(-1.4, -9.4), (10, -9.4)])
            hull(local, ink)
        }

        static func hull(_ local: GraphicsContext, _ ink: NativeCountryInk) {
            local.westernEuropeBars(ink.pale, [[13.4, -9.6, 7, 3.6]])
            local.westernEuropeBars(ink.deep, [[14.6, -8.8, 1.6, 1.8], [17.4, -8.8, 1.6, 1.8]])
            local.westernEuropeCurve(
                ink.ridge,
                [
                    (-2.4, -7.4), (8, -6.2), (24, -6), (38, -7.4), (45, -10), (42, -4), (36, 1.4), (22, 2), (6, 1.4),
                    (0, -2),
                ])
            local.westernEuropeCurve(
                ink.roof, [(1, -1.4), (12, -0.6), (28, -0.6), (39, -1.8), (35, 1.6), (22, 2), (6, 1.4)])
            local.westernEuropeLine(ink.pale, 1, [(-1.4, -5.8), (10, -4.4), (28, -4.4), (42, -7.4)])
        }
    }
#endif
