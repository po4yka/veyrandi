#if os(iOS)
    import SwiftUI

    extension NativeAndorraScene {
        static let meadow: NativeCountryDrawing = { context, ink in
            house(context, ink, CGRect(x: 106, y: 101, width: 26, height: 18))
            context.westernEuropeShapes([
                (
                    ink.leaf,
                    [
                        (36, 132), (62, 122), (90, 117), (120, 117.6), (150, 115), (184, 116), (220, 113), (220, 132),
                    ]
                ),
                (
                    ink.westernEuropeMeadow,
                    [(62, 122), (90, 117), (120, 117.6), (150, 115), (140, 119), (104, 121), (76, 124)]
                ),
                (
                    ink.westernEuropeSand,
                    [(120, 132), (132, 125), (156, 121), (180, 116), (190, 116), (174, 123), (156, 132)]
                ),
            ])
            for index in 0..<8 {
                let left = 60 + Double(index) * 9
                context.westernEuropeBars(index % 2 == 0 ? ink.stone : ink.slope, [[left, 124.6, 8.4, 5]])
                context.westernEuropeBars(index % 2 == 0 ? ink.slope : ink.haze, [[left + 3, 121.8, 8, 3]])
            }
            context.westernEuropeSpruce(CGPoint(x: 212, y: 128), height: 30, ink)
            context.westernEuropeSpruce(CGPoint(x: 200, y: 130), height: 20, ink)
            context.westernEuropeBush(CGPoint(x: 180, y: 129), width: 13, bloom: nil, ink)
            context.ground(ink)
        }

        static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let light = ink.stone, shade = ink.slope
            context.westernEuropeBars(shade, [[frame.maxX - 7, frame.minY - 13, 3.6, 7]])
            context.westernEuropeTower(frame, light: light, shade: shade)
            context.westernEuropeShapes([
                (
                    ink.ridge,
                    [
                        (frame.minX - 2.6, frame.minY + 1), (frame.minX + 5, frame.minY - 9),
                        (frame.maxX - 5, frame.minY - 9), (frame.maxX + 2.6, frame.minY + 1),
                    ]
                ),
                (
                    ink.deep,
                    [
                        (frame.maxX - 10, frame.minY - 9), (frame.maxX - 5, frame.minY - 9),
                        (frame.maxX + 2.6, frame.minY + 1), (frame.maxX - 10, frame.minY + 1),
                    ]
                ),
            ])
            context.westernEuropeBars(
                ink.deep,
                [
                    [frame.minX + 3, frame.minY + 4, 3, 4], [frame.minX + 11, frame.minY + 4, 3, 4],
                    [frame.minX + 19.4, frame.minY + 4, 3, 4],
                ])
            context.westernEuropeBars(
                ink.westernEuropeBrown,
                [[frame.minX + 1.4, frame.minY + 9, 15, 1], [frame.minX + 1.4, frame.minY + 11.6, 15, 1.2]])
            for index in 0..<6 {
                context.westernEuropeBars(
                    ink.westernEuropeBrown, [[frame.minX + 1.4 + Double(index) * 2.8, frame.minY + 9, 1, 3]])
            }
        }

        static func vulture(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 8 + 78 * travel, y: 62 - 18 * travel + sin(travel * 7) * 3)
            local.rotate(by: .degrees(-8 + 5 * sin(travel * 8)))
            let beat = 0.86 + 0.14 * cos(travel * 5 * .pi)
            let rust = ink.accent.mix(with: ink.pale, by: 0.25)
            wing(local, ink, side: -1, beat: beat)
            local.westernEuropeCurve(
                ink.deep, [(-7, -2.4), (-15, -3.6), (-22, -3), (-28, 0.4), (-22, 3.4), (-14, 3.6), (-7, 3)])
            local.westernEuropeCurve(ink.ridge, [(-8, -0.4), (-16, -1), (-24, 0.4), (-16, 1.4), (-8, 1.4)])
            local.westernEuropeCurve(
                rust, [(-9, -1.6), (-2, -3.8), (6, -4), (12, -3), (13, 1), (8, 3.4), (0, 4), (-8, 2.4)])
            wing(local, ink, side: 1, beat: beat)
            local.westernEuropeCurve(
                ink.westernEuropeSand, [(8, -3.4), (13, -4.4), (17, -3.2), (18, -0.6), (15, 1.4), (10, 1.6)])
            local.westernEuropeShapes([
                (ink.deep, [(13.4, -3.4), (17.4, -3), (17.8, -1), (14, -1.8)]),
                (ink.deep, [(17.2, -3), (20.6, -2), (21.2, 1.2), (19.4, 0), (17.6, -0.6)]),
                (ink.deep, [(17, -0.6), (18.6, 0), (17.2, 3.8), (16, 0.8)]),
            ])
            local.disc(CGPoint(x: 14.6, y: -2.7), 0.6, ink.accent)
        }

        static func wing(_ local: GraphicsContext, _ ink: NativeCountryInk, side: Double, beat: Double) {
            let reach = side * beat
            local.westernEuropeShape(
                side < 0 ? ink.ridge : ink.deep,
                [
                    (9, reach * 1), (11.4, reach * 9), (10.4, reach * 16), (6.4, reach * 23), (1.6, reach * 30),
                    (0, reach * 30.6), (0.4, reach * 27), (-2, reach * 28.6), (-1.8, reach * 24.6), (-4, reach * 25.4),
                    (-3, reach * 21), (-4.6, reach * 20.6), (-2.6, reach * 14), (-4.8, reach * 8), (-6, reach * 1),
                ])
            local.westernEuropeShape(
                side < 0 ? ink.mid : ink.ridge,
                [
                    (6.4, reach * 2.6), (8.4, reach * 9), (7, reach * 16), (3.4, reach * 21.6), (1, reach * 18),
                    (1, reach * 9), (-0.6, reach * 2.6),
                ])
        }
    }
#endif
