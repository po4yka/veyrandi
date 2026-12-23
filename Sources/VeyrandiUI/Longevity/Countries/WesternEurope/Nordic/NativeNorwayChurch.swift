#if os(iOS)
    import SwiftUI

    extension NativeNorwayScene {
        static func nave(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.westernEuropeBrown, [[133, 70, 48, 7.4]])
            for left in [138.0, 145.0, 166.0, 173.0] { context.disc(CGPoint(x: left, y: 74), 1.2, ink.deep) }
            dragon(context, ink, at: CGPoint(x: 137.4, y: 46), side: -1)
            dragon(context, ink, at: CGPoint(x: 176.6, y: 46), side: 1)
            roof(context, ink, CGRect(x: 128, y: 45, width: 58, height: 27), inset: 9, rows: 6)
        }

        static func chancel(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.westernEuropeBrown, [[186, 84, 21, 31], [200, 98, 16, 17]])
            context.westernEuropeBars(ink.stone, [[196, 114.6, 21, 2.6]])
            dragon(context, ink, at: CGPoint(x: 204, y: 69), side: 1)
            roof(context, ink, CGRect(x: 178, y: 68, width: 33, height: 18), inset: 6, rows: 4)
            context.westernEuropeShapes([
                (ink.westernEuropeTar, [(196, 100), (203, 88), (212, 88), (219.6, 100)]),
                (ink.westernEuropeTar.mix(with: ink.deep, by: 0.55), [(209, 88), (212, 88), (219.6, 100), (209, 100)]),
                (ink.westernEuropeTar, [(203.4, 88), (207.6, 77), (211.8, 88)]),
            ])
            context.westernEuropeBars(ink.westernEuropeBrown, [[200, 94, 15, 0.9]])
            context.westernEuropeArcade(ink.deep, CGRect(x: 205, y: 104, width: 10, height: 6), count: 2, share: 0.54)
        }

        static func portals(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wood = ink.westernEuropeBrown
            for (top, half, drop) in [(74.0, 9.0, 16.0), (86.0, 12.0, 20.0)] {
                context.westernEuropeShapes([
                    (ink.westernEuropeTar, [(157 - half, top + drop), (157, top), (157 + half, top + drop)]),
                    (wood, [(157 - half * 0.68, top + drop), (157, top + 5), (157 + half * 0.68, top + drop)]),
                ])
                context.westernEuropeBars(ink.deep, [[156.5, top - 5, 1, 6], [155, top - 3.6, 4, 0.9]])
                context.disc(CGPoint(x: 157, y: top + drop * 0.68), 1.3, ink.deep)
            }
            context.westernEuropeBars(wood, [[148.6, 104, 16.8, 12]])
            context.westernEuropeArches(ink.deep, [[153, 104.6, 8, 12]])
            context.westernEuropeBars(ink.westernEuropeTar, [[149.4, 104, 1.6, 12], [163, 104, 1.6, 12]])
        }

        static func turret(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.westernEuropeBrown, [[149.6, 37, 14.8, 9], [152.6, 24, 8.8, 6]])
            context.westernEuropeArcade(ink.deep, CGRect(x: 150.4, y: 40, width: 13.2, height: 4), count: 4, share: 0.5)
            roof(context, ink, CGRect(x: 145, y: 29, width: 24, height: 9), inset: 6, rows: 2)
            context.westernEuropeArcade(ink.deep, CGRect(x: 153, y: 25.6, width: 8, height: 3), count: 2, share: 0.44)
            roof(context, ink, CGRect(x: 149, y: 17, width: 16, height: 7.6), inset: 4.6, rows: 1)
            context.westernEuropeShapes([
                (ink.westernEuropeTar, [(153.6, 17.6), (157, 7), (160.4, 17.6)]),
                (ink.westernEuropeTar.mix(with: ink.deep, by: 0.55), [(157, 7), (160.4, 17.6), (157.8, 17.6)]),
            ])
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (ink.leaf, [(100, 132), (110, 123), (130, 120), (170, 119), (220, 118), (220, 132)]),
                (ink.westernEuropeSand, [(150, 117), (163, 117), (172, 124), (166, 132), (146, 132), (156, 125)]),
            ])
            for (start, count) in [(112.0, 5), (170.0, 7)] {
                for index in 0..<count {
                    let left = start + Double(index) * 7.4
                    context.westernEuropeBars(index % 2 == 0 ? ink.slope : ink.stone, [[left, 124.6, 7, 4.8]])
                    context.westernEuropeBars(index % 2 == 0 ? ink.haze : ink.slope, [[left + 2.4, 121.4, 6.8, 3.2]])
                }
            }
            context.westernEuropeWaves(
                ink.pale, [CGPoint(x: 38, y: 126), CGPoint(x: 74, y: 127.4), CGPoint(x: 30, y: 117)], width: 13)
            context.ground(ink)
        }

        static func longship(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 18 + 34 * travel, y: 125 + sin(travel * 15) * 0.7)
            local.rotate(by: .degrees(sin(travel * 12) * 1.4))
            let wood = ink.westernEuropeBrown, billow = 2 + sin(travel * 14)
            local.westernEuropeShape(ink.pale, [(-6, 0.6), (6, -1.8), (8, 1.2)])
            local.westernEuropeLine(ink.deep, 1.1, [(23, -5), (23, -36)])
            local.westernEuropeLine(ink.westernEuropeTar, 1.1, [(9.6, -33.6), (36.4, -33.6)])
            for index in 0..<5 {
                let left = 10.4 + Double(index) * 5.1
                local.westernEuropeShape(
                    index % 2 == 0 ? ink.roof : ink.westernEuropeSand,
                    [
                        (left, -33), (left + 5.1, -33), (left + 5.1 + billow, -24), (left + 5.4 + billow * 0.6, -13),
                        (left + 0.3 + billow * 0.6, -13), (left + billow, -24),
                    ])
            }
            local.westernEuropeLine(ink.westernEuropeTar, 0.8, [(11, -13), (2, -8)])
            local.westernEuropeLine(ink.westernEuropeTar, 0.8, [(38, -13), (45, -8)])
            hull(local, ink, wood)
            let stroke = sin(travel * 9 * .pi), dip = cos(travel * 9 * .pi)
            for left in [12.0, 18.0, 24.0, 30.0, 36.0] {
                local.westernEuropeLine(
                    ink.westernEuropeSand, 0.9, [(left, -5), (left - 3 + stroke * 4, 1.6 - max(0, dip) * 2.6)])
            }
        }

        static func hull(_ local: GraphicsContext, _ ink: NativeCountryInk, _ wood: Color) {
            local.westernEuropeCurve(
                wood,
                [
                    (-2, -15), (1, -9), (8, -7), (23, -6.4), (38, -7), (45, -10), (48.4, -17), (50, -18), (50, -11),
                    (45, -3), (36, 0.8), (10, 0.8), (1, -4), (-3, -11),
                ])
            local.westernEuropeCurve(
                ink.westernEuropeTar,
                [(0, -5), (10, -2.4), (36, -2.4), (46.6, -5), (43, -1.6), (35, 0.8), (11, 0.8), (4, -1.6)])
            local.westernEuropeLine(ink.westernEuropeSand, 0.8, [(3, -7), (12, -5), (34, -5), (43, -7)])
            local.westernEuropeCurve(
                wood, [(-2.4, -14), (-3.6, -18), (-1.6, -20), (0.8, -18.4), (-1, -17.6), (-0.6, -14)])
            local.westernEuropeCurve(
                wood,
                [
                    (47.4, -15), (47.6, -20), (50, -22.6), (54.4, -21.4), (56, -19.4), (52.6, -19), (50.6, -17),
                    (50, -13),
                ])
            local.westernEuropeShape(wood, [(48.4, -21), (47, -24.4), (50.6, -22.4)])
            local.disc(CGPoint(x: 51.4, y: -20.6), 0.6, ink.westernEuropeSand)
        }
    }
#endif
