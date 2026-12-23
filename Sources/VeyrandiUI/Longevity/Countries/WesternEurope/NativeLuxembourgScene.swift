#if os(iOS)
    import SwiftUI

    enum NativeLuxembourgScene {
        static let town: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (
                    ink.westernEuropeForest,
                    [(60, 124), (64, 100), (72, 89), (100, 82), (130, 84), (160, 82), (220, 82), (220, 124)]
                ),
                (
                    ink.leaf,
                    [
                        (86, 124), (92, 108), (108, 100), (124, 104), (140, 98), (158, 104), (176, 98), (196, 106),
                        (220, 100), (220, 124),
                    ]
                ),
            ])
            cathedral(context, ink)
            bank(context, ink)
            clock(context, ink)
        }

        static func cathedral(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(CGRect(x: 86, y: 70, width: 44, height: 14), light: ink.haze, shade: ink.stone)
            context.westernEuropeShape(ink.mid, [(84, 70.6), (90, 62), (126, 62), (132, 70.6)])
            for (left, base, height) in [(92.0, 64.0, 26.0), (104.0, 64.0, 32.0), (118.0, 64.0, 24.0)] {
                context.westernEuropeTower(
                    CGRect(x: left, y: base - 7, width: 5, height: 14), light: ink.haze, shade: ink.stone)
                context.westernEuropeShapes([
                    (ink.mid, [(left - 1, base - 6.6), (left + 2.5, base - height), (left + 6, base - 6.6)]),
                    (ink.ridge, [(left + 2.5, base - height), (left + 6, base - 6.6), (left + 3.4, base - 6.6)]),
                ])
                context.westernEuropeBars(ink.deep, [[left + 1.8, base - 4, 1.4, 4]])
            }
            context.westernEuropeArcade(ink.ridge, CGRect(x: 88, y: 74, width: 40, height: 8), count: 7, share: 0.4)
        }

        static func bank(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand, shade = wall.mix(with: ink.mid, by: 0.35)
            context.westernEuropeTower(CGRect(x: 170, y: 48, width: 50, height: 36), light: wall, shade: shade)
            context.westernEuropeShapes([
                (ink.ridge, [(168, 49), (174, 33), (220, 33), (220, 49)]),
                (ink.deep, [(204, 33), (220, 33), (220, 49), (204, 49)]),
                (
                    wall,
                    [
                        (180, 49), (180, 43), (182.4, 43), (182.4, 38), (185, 38), (185, 33), (189, 28), (193, 33),
                        (193, 38), (195.6, 38), (195.6, 43), (198, 43), (198, 49),
                    ]
                ),
                (
                    shade,
                    [(189, 28), (193, 33), (193, 38), (195.6, 38), (195.6, 43), (198, 43), (198, 49), (191.4, 49)]
                ),
            ])
            context.westernEuropeBars(ink.pale, [[169, 48, 51, 1.6], [170, 61, 50, 1.1], [170, 72.4, 50, 1.1]])
            for row in [52.0, 64.0, 75.4] {
                for index in 0..<7 {
                    let left = 173 + Double(index) * 6.9
                    context.westernEuropeBars(ink.pale, [[left - 0.6, row - 0.6, 4.2, 7]])
                    context.westernEuropeArches(ink.deep, [[left, row, 3, 6.4]])
                }
            }
            context.westernEuropeArches(ink.deep, [[185.4, 40, 2.6, 6], [189.6, 40, 2.6, 6]])
            for left in [173.0, 203.0, 212.0] {
                context.westernEuropeShape(
                    ink.pale, [(left, 47), (left, 42), (left + 2.4, 39), (left + 4.8, 42), (left + 4.8, 47)])
                context.westernEuropeBars(ink.deep, [[left + 1.5, 42.4, 1.8, 3.6]])
            }
        }

        static func clock(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand, shade = wall.mix(with: ink.mid, by: 0.35)
            context.westernEuropeTower(CGRect(x: 152, y: 36, width: 18, height: 48), light: wall, shade: shade)
            context.westernEuropeShapes([
                (
                    ink.westernEuropeCopper,
                    [(149.4, 36.6), (154, 26), (158, 14.6), (161, 8), (164, 14.6), (168, 26), (172.6, 36.6)]
                ),
                (ink.leaf, [(161, 8), (164, 14.6), (168, 26), (172.6, 36.6), (163, 36.6)]),
            ])
            context.westernEuropeBars(
                ink.pale, [[150, 35.6, 22, 1.8], [151.4, 52.4, 19.2, 1.4], [151.4, 68, 19.2, 1.2]])
            context.disc(CGPoint(x: 161, y: 44.8), 5.4, ink.pale)
            context.disc(CGPoint(x: 161, y: 44.8), 4.2, ink.deep)
            context.westernEuropeLine(ink.accent, 0.9, [(161, 41.8), (161, 44.8), (163.4, 46)])
            context.westernEuropeArches(
                ink.deep,
                [
                    [155.4, 56, 2.8, 9], [160, 56, 2.8, 9], [164.6, 56, 2.8, 9], [156.4, 72, 3, 9], [162.6, 72, 3, 9],
                ])
            context.westernEuropeShape(ink.pale, [(158.8, 28), (161, 24), (163.2, 28), (163.2, 32), (158.8, 32)])
            context.westernEuropeBars(ink.deep, [[160.2, 28, 1.6, 3], [160.55, 6.2, 0.9, 3]])
        }
    }
#endif
