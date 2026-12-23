#if os(iOS)
    import SwiftUI

    extension NativeSanMarinoScene {
        static func fortress(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(
                CGRect(x: 136, y: 27, width: 17, height: 30), light: ink.westernEuropeSand, shade: dark(ink))
            context.westernEuropeBars(ink.westernEuropeSand, [[134, 24, 21, 4]])
            context.westernEuropeBars(dark(ink), [[146, 24, 9, 4]])
            context.westernEuropeArcade(ink.mid, CGRect(x: 135, y: 26, width: 19, height: 2.6), count: 6, share: 0.4)
            context.westernEuropeShape(
                ink.roof, [(135, 24.2), (135.4, 21.6), (144.5, 14.8), (153.6, 21.6), (154, 24.2)])
            context.westernEuropeBattlement(
                CGRect(x: 134, y: 20.8, width: 21, height: 3.4), count: 5, ink.westernEuropeSand)
            context.westernEuropeBars(ink.deep, [[139, 33, 2, 4.4], [148, 33, 1.8, 4.4], [143, 42, 2, 4]])
            for (left, top) in [(138.0, 39.0), (140.0, 48.0), (147.0, 45.0), (148.0, 51.0)] {
                context.westernEuropeBars(ink.slope, [[left, top, 3.4, 0.9]])
            }
        }

        static func ring(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let rampart = ink.westernEuropeSand.mix(with: ink.pale, by: 0.5)
            for (left, top, width) in [(110.0, 56.0, 14.0), (123.0, 50.0, 18.0), (140.0, 47.0, 18.0)] {
                context.westernEuropeBars(rampart, [[left, top, width, 13]])
                context.westernEuropeBattlement(
                    CGRect(x: left, y: top - 2.6, width: width, height: 2.8), count: Int(width / 4), rampart)
                context.westernEuropeBars(ink.deep, [[left + width * 0.4, top + 4, 1.4, 3.6]])
                context.westernEuropeBars(ink.stone, [[left, top + 12, width, 1.2]])
            }
            context.westernEuropeTower(
                CGRect(x: 106, y: 53, width: 8, height: 18), light: ink.westernEuropeSand, shade: dark(ink))
            context.westernEuropeBattlement(
                CGRect(x: 105.4, y: 50.4, width: 9.2, height: 2.8), count: 3, ink.westernEuropeSand)
        }

        static let town: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (
                    ink.westernEuropeForest,
                    [
                        (54, 126), (74, 112), (88, 101), (100, 98), (112, 103), (130, 100), (146, 106), (168, 101),
                        (190, 106), (220, 100), (220, 126),
                    ]
                ),
                (ink.leaf, [(34, 130), (60, 121), (84, 116), (120, 118), (160, 115), (220, 116), (220, 130)]),
            ])
            for (left, base, width, height) in [
                (100.0, 116.0, 15.0, 11.0), (118.0, 114.0, 14.0, 14.0), (135.0, 117.0, 17.0, 11.0),
                (156.0, 113.0, 15.0, 13.0),
                (174.0, 117.0, 17.0, 12.0), (194.0, 114.0, 15.0, 14.0), (208.0, 119.0, 16.0, 13.0),
                (110.0, 128.0, 18.0, 12.0),
                (159.0, 129.0, 19.0, 13.0), (184.0, 129.0, 20.0, 12.0),
            ] {
                house(context, ink, CGRect(x: left, y: base - height, width: width, height: height))
            }
            palazzo(context, ink)
            for (left, height) in [(98.0, 15.0), (138.0, 14.0), (173.0, 15.0), (212.0, 13.0)] {
                context.westernEuropeTree(CGPoint(x: left, y: 129.4), height: height, ink)
            }
            station(context, ink)
            context.ground(ink)
        }

        static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let wall = Int(frame.minX) % 4 == 0 ? ink.westernEuropeSand : ink.pale
            context.westernEuropeTower(frame, light: wall, shade: wall.mix(with: ink.mid, by: 0.35))
            context.westernEuropeShapes([
                (
                    ink.roof,
                    [
                        (frame.minX - 1.4, frame.minY + 0.6), (frame.minX + 2.6, frame.minY - 4.6),
                        (frame.maxX - 2.6, frame.minY - 4.6), (frame.maxX + 1.4, frame.minY + 0.6),
                    ]
                ),
                (
                    ink.westernEuropeBrick,
                    [
                        (frame.midX + 2, frame.minY - 4.6), (frame.maxX - 2.6, frame.minY - 4.6),
                        (frame.maxX + 1.4, frame.minY + 0.6), (frame.midX + 2, frame.minY + 0.6),
                    ]
                ),
            ])
            for left in [frame.minX + 2, frame.midX - 1, frame.maxX - 4] {
                context.westernEuropeBars(ink.deep, [[left, frame.minY + 3, 1.9, 3.2]])
            }
        }

        static func palazzo(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.pale, dark = ink.stone
            context.westernEuropeTower(CGRect(x: 131, y: 99, width: 24, height: 18), light: wall, shade: dark)
            context.westernEuropeBattlement(CGRect(x: 131, y: 96.6, width: 24, height: 2.6), count: 6, wall)
            context.westernEuropeArches(
                ink.deep, [[132.4, 109, 3.6, 8], [137.4, 109, 3.6, 8], [142.4, 109, 3.6, 8]])
            context.westernEuropeBars(ink.deep, [[133.2, 101.6, 2, 4], [138.2, 101.6, 2, 4], [143.2, 101.6, 2, 4]])
            context.westernEuropeTower(CGRect(x: 147, y: 84, width: 9, height: 33), light: wall, shade: dark)
            context.westernEuropeBattlement(CGRect(x: 146.4, y: 81.4, width: 10.2, height: 2.8), count: 3, wall)
            context.disc(CGPoint(x: 151.5, y: 89), 2.6, ink.deep)
            context.disc(CGPoint(x: 151.5, y: 89), 1.6, ink.accent)
        }

        static func cable(_ left: Double) -> Double { 104 - (left - 14) * 0.36 }

        static func station(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.deep, [[84, 72, 20, 13]])
            context.westernEuropeBars(ink.stone, [[82, 72, 1.6, 13], [92, 72, 1.6, 13], [88, 85, 16, 20]])
            context.westernEuropeBars(shade(ink), [[98, 72, 6, 33]])
            context.westernEuropeBars(ink.slope, [[79, 69.4, 27, 3], [79, 84, 14, 2]])
            context.westernEuropeBars(ink.deep, [[91, 89, 3.4, 5], [91, 97, 3.4, 5]])
            context.westernEuropeLine(ink.mid, 1.1, [(14, cable(14)), (90, cable(90))])
            context.westernEuropeLine(ink.mid, 0.8, [(14, cable(14) + 3), (90, cable(90) + 3)])
            context.westernEuropeShapes([
                (ink.stone, [(6, 129), (12, 101), (17, 101), (23, 129), (19, 129), (14.6, 107), (10, 129)])
            ])
            context.westernEuropeBars(ink.slope, [[9.4, 100, 10, 2.2], [9, 116, 11, 1.4]])
        }

        static func cabin(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 33 + 32 * travel * (2 - travel)
            var local = context
            local.translateBy(x: left, y: cable(left))
            local.westernEuropeShape(ink.deep, [(-6, 1), (6, -3.4), (6.6, -1.4), (-5.4, 3)])
            local.westernEuropeDiscs(ink.ridge, [[-4.4, 0.8, 1.5], [0, -0.8, 1.5], [4.4, -2.4, 1.5]])
            local.rotate(by: .degrees(sin(travel * 12) * 2.2 * (1.2 - travel)))
            local.westernEuropeLine(ink.ridge, 1.1, [(0, 0), (-4, 12)])
            local.westernEuropeLine(ink.ridge, 1.1, [(0, 0), (4, 12)])
            local.westernEuropeLine(ink.ridge, 0.8, [(-2, 6), (2, 6), (-3.2, 9.4), (3.2, 9.4)])
            local.westernEuropeCurve(
                ink.pale, [(-7, 11.4), (7, 11.4), (9, 14), (9, 24), (6.6, 27.6), (-6.6, 27.6), (-9, 24), (-9, 14)])
            local.westernEuropeShapes([
                (ink.deep, [(-7.8, 13.6), (7.8, 13.6), (7.8, 20.8), (-7.8, 20.8)]),
                (ink.accent, [(-8.8, 22.4), (8.8, 22.4), (8.6, 24.4), (-8.6, 24.4)]),
                (ink.stone, [(4, 20.8), (9, 20.8), (9, 22.4), (4, 22.4)]),
            ])
            local.westernEuropeBars(ink.pale, [[-3.2, 13, 1, 8.4], [2.2, 13, 1, 8.4]])
            local.westernEuropeBars(ink.ridge, [[-7, 10.6, 14, 1.4]])
        }
    }
#endif
