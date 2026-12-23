#if os(iOS)
    import SwiftUI

    extension NativeJerseyScene {
        static let causeway: NativeCountryDrawing = { context, ink in
            let path = ink.westernEuropeSand
            context.westernEuropeShapes([
                (ink.mid, [(118, 124), (156, 116), (220, 118), (220, 132), (112, 132)]),
                (
                    path.mix(with: ink.ridge, by: 0.4),
                    [
                        (132, 132), (142, 125.6), (166, 122), (184, 117), (191, 110), (192, 101), (199, 93), (199, 86),
                        (207, 86), (206, 95), (200, 103), (200, 113), (192, 121), (172, 127), (158, 132),
                    ]
                ),
                (
                    path,
                    [
                        (139, 132), (148, 126.4), (168, 122.8), (186, 117.4), (193, 110.6), (194, 101.6), (201, 93.6),
                        (201, 86), (205, 86), (204, 94.6), (198, 102.4), (197.6, 112), (190, 119), (171, 124.8),
                        (154, 128.4), (147, 132),
                    ]
                ),
            ])
            slabs(context, ink)
            for (left, top, width) in [
                (70.0, 122.0, 15.0), (88.0, 117.0, 20.0), (106.0, 121.0, 24.0), (176.0, 122.0, 18.0),
                (196.0, 117.0, 24.0),
            ] {
                context.westernEuropeRock(
                    CGRect(x: left, y: top, width: width, height: 131 - top), light: ink.westernEuropeGranite,
                    shade: ink.westernEuropeBrick)
            }
            context.westernEuropeWaves(
                ink.pale,
                [
                    CGPoint(x: 40, y: 121), CGPoint(x: 60, y: 126), CGPoint(x: 84, y: 124.6), CGPoint(x: 134, y: 121),
                ], width: 13)
            context.ground(ink)
        }

        static func slabs(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let path = ink.westernEuropeSand
            for (start, end) in [
                ((148.0, 126.4), (154.0, 128.4)), ((158.0, 124.6), (162.6, 126.6)), ((168.0, 122.8), (172.0, 124.6)),
                ((177.0, 120.2), (181.0, 121.8)), ((186.0, 117.4), (190.6, 118.6)), ((191.0, 113.0), (197.6, 113.0)),
                ((193.2, 109.6), (197.6, 109.6)), ((193.6, 106.2), (197.8, 106.2)), ((194.0, 102.8), (198.0, 102.8)),
                ((196.4, 99.2), (200.8, 99.2)), ((199.0, 95.8), (203.4, 95.8)), ((201.0, 92.4), (204.4, 92.4)),
                ((201.0, 89.0), (205.0, 89.0)),
            ] {
                context.westernEuropeLine(path.mix(with: ink.ridge, by: 0.5), 0.9, [start, end])
            }
        }

        static func yacht(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 28 + 42 * travel, y: 117 + sin(travel * 13) * 0.8)
            let foam = 1 + 0.3 * sin(travel * 26)
            local.westernEuropeShapes([
                (ink.pale, [(-9 * foam, 0.8), (3, -1.6), (4, 1.4)]),
                (ink.pale, [(27, 0.4), (31, -2.4), (34.6 * foam, 1.4), (26, 1.4)]),
            ])
            local.rotate(by: .degrees(-3 + 3 * sin(travel * 11)))
            let puff = sin(travel * 17) * 1.2
            local.westernEuropeLine(ink.deep, 1.1, [(14, -5), (14, -42)])
            local.westernEuropeShapes([
                (ink.pale, [(13, -41), (13, -9), (-1, -9), (1.6, -17), (6, -28)]),
                (ink.stone, [(13, -20), (13, -9), (-1, -9), (1.6, -17)]),
                (ink.slope, [(13, -30), (13, -29.2), (6.6, -26.2), (6.8, -27.2)]),
            ])
            local.westernEuropeLine(ink.deep, 1, [(-1.4, -8.2), (14, -8.2)])
            local.westernEuropeCurve(
                ink.accent,
                [(15, -40), (23 + puff, -35), (31 + puff, -24), (31 + puff, -14), (27, -7.6), (20, -14), (18, -26)])
            local.westernEuropeCurve(
                ink.pale,
                [(20 + puff, -37), (27.6 + puff, -29.6), (31 + puff, -22), (25 + puff, -22.6), (18.4, -25), (17, -32)])
            local.westernEuropeCurve(ink.roof, [(21, -14.6), (30.6 + puff, -14.6), (27, -7.6), (23, -11)])
            local.westernEuropeShapes([
                (ink.haze, [(8, -6), (9.6, -8.4), (18, -8.4), (20.6, -6)]),
                (ink.roof, [(-1.6, -6), (31, -6), (25, 1), (3, 1)]),
                (ink.pale, [(-1.8, -6.8), (31.6, -6.8), (30.4, -5.2), (-1.4, -5.2)]),
                (ink.deep, [(1.4, -1.4), (27.2, -1.4), (25, 1), (3, 1)]),
            ])
        }
    }
#endif
