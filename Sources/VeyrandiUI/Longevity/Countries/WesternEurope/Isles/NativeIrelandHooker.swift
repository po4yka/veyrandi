#if os(iOS)
    import SwiftUI

    extension NativeIrelandScene {
        static func castle(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let light = ink.haze, dark = ink.stone.mix(with: ink.mid, by: 0.4)
            context.westernEuropeTower(CGRect(x: 170, y: 26, width: 22, height: 40), light: light, shade: dark)
            context.westernEuropeBars(ink.stone, [[168.4, 24, 25.2, 3.4]])
            context.westernEuropeBars(dark, [[182, 24, 11.6, 3.4]])
            context.westernEuropeBattlement(CGRect(x: 168.4, y: 20.6, width: 25.2, height: 3.6), count: 6, light)
            context.westernEuropeBars(
                ink.deep,
                [[178.6, 31.4, 3.4, 4.6], [186.4, 31.4, 2.8, 4.6], [172.6, 42, 3, 4.4], [180.4, 42, 3.4, 4.4]])
            context.westernEuropeTower(CGRect(x: 160, y: 40, width: 11, height: 27), light: light, shade: dark)
            context.westernEuropeBars(ink.stone, [[159, 38.4, 13, 2.2]])
            context.westernEuropeBattlement(CGRect(x: 159, y: 35.4, width: 13, height: 3.2), count: 4, light)
            context.westernEuropeBars(ink.deep, [[163.6, 44, 2.4, 4.4], [163.6, 54, 2.4, 4.4]])
            for (left, top) in [
                (173.0, 37.0), (182.0, 50.0), (175.0, 57.0), (185.0, 59.0), (161.6, 50.4), (166.4, 61.0),
            ] {
                context.westernEuropeBars(ink.slope, [[left, top, 4, 0.9]])
            }
        }

        static func wing(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let light = ink.haze, dark = ink.stone.mix(with: ink.mid, by: 0.4)
            context.westernEuropeTower(CGRect(x: 191, y: 47, width: 17, height: 19), light: light, shade: dark)
            context.westernEuropeBattlement(CGRect(x: 191, y: 44, width: 17, height: 3.2), count: 4, light)
            context.westernEuropeArches(ink.deep, [[196.4, 53, 5.4, 12]])
            context.westernEuropeShapes([
                (ink.stone, [(154, 68), (155, 63.6), (212, 62), (216, 66)]),
                (light, [(154, 63.8), (213, 61.6), (213, 63.2), (154, 65.4)]),
            ])
        }

        static let sea: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (ink.mid, [(98, 124), (101, 112), (103, 98), (105, 90), (109, 88), (111, 96), (113, 108), (118, 124)]),
                (ink.ridge, [(108, 124), (107.6, 104), (109, 88), (111, 96), (113, 108), (118, 124)]),
                (ink.leaf, [(104.4, 92), (105, 89), (109, 87), (110.4, 91.4), (107, 93)]),
            ])
            for top in [98.0, 105.0, 112.0] {
                context.westernEuropeLine(ink.slope, 0.8, [(103, top), (107.4, top - 0.6)])
            }
            context.westernEuropeShapes([
                (ink.ridge, [(14, 132), (26, 122.6), (60, 121), (220, 121), (220, 132)]),
                (
                    ink.pale,
                    [
                        (92, 123), (97, 119.4), (102, 121.6), (108, 119), (114, 121), (122, 118.6), (130, 121.4),
                        (140, 118.4),
                        (150, 121.4), (162, 118.6), (172, 121.6), (184, 118.4), (196, 121.4), (208, 118.6), (220, 121),
                        (220, 123.4),
                        (180, 124.2), (130, 123.6),
                    ]
                ),
            ])
            context.westernEuropeWaves(
                ink.slope, [CGPoint(x: 110, y: 126.6), CGPoint(x: 150, y: 127), CGPoint(x: 186, y: 126)], width: 15)
            context.ground(ink)
        }

        static func hooker(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 10 + 38 * travel, y: 125.8 + sin(travel * 15) * 0.6)
            let foam = 1 + 0.25 * sin(travel * 30), puff = sin(travel * 13)
            local.westernEuropeShapes([
                (ink.pale, [(-9 * foam, 1), (3, -2), (6, 1.4)]), (ink.pale, [(31, 1), (36, -3.4), (41 * foam, 1.4)]),
            ])
            local.rotate(by: .degrees(2 + sin(travel * 11) * 1.8))
            let sail = ink.roof, dark = ink.westernEuropeBrick, wood = ink.westernEuropeBrown
            local.westernEuropeLine(wood, 1.4, [(20, -5), (20, -35)])
            local.westernEuropeLine(wood, 1.1, [(33, -8.6), (47, -13)])
            local.westernEuropeShapes([
                (sail, [(19, -30), (19, -9), (-6 - puff, -9.6), (2 - puff * 0.7, -41)]),
                (dark, [(19, -18), (19, -9), (-6 - puff, -9.6), (-3.4 - puff, -19)]),
                (sail, [(21, -34), (32 + puff * 0.6, -9.6), (24 + puff, -10)]),
                (dark, [(24, -29), (45 + puff * 0.5, -13.4), (34 + puff, -13)]),
            ])
            local.westernEuropeLine(wood, 1.2, [(19.6, -29.4), (1.4 - puff * 0.7, -41.6)])
            local.westernEuropeLine(wood, 1.1, [(-7 - puff, -8.8), (20, -8.2)])
            local.westernEuropeCurve(
                ink.deep,
                [(-3, -7.6), (8, -5.8), (22, -6), (34, -10.4), (36.4, -9.8), (34, -2), (28, 1.8), (12, 2.4), (0, 1)])
            local.westernEuropeLine(ink.westernEuropeSand, 1, [(-1.8, -5.6), (9, -4), (22, -4.2), (34, -7.8)])
            local.westernEuropeCurve(ink.westernEuropeBrown, [(-3, -7.6), (8, -5.8), (18, -5.8), (12, -7.6), (2, -8)])
        }
    }
#endif
