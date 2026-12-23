#if os(iOS)
    import SwiftUI

    enum NativeIraqScene {
        static let walls: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 84, y: 50), radius: 17, ink)
            context.middleEastBoxes(ink.slope, [[70, 88, 150, 30]])
            for left in stride(from: 74.0, to: 220, by: 20) {
                context.middleEastBoxes(ink.stone, [[left, 85, 7, 33]])
                context.middleEastBoxes(ink.mid, [[left + 5, 85, 2.6, 33]])
            }
            context.middleEastBoxes(ink.mid, [[70, 93, 150, 1]])
            context.middleEastPaint([(ink.slope, [(52, 118), (60, 106), (70, 104), (70, 118)])])
        }

        static let spiral: NativeCountryDrawing = { context, ink in
            let center = 156.0
            plinth(context, ink, center)
            var base = 101.0
            for (half, height) in [(32.0, 18.0), (26.5, 17), (21, 16), (15.6, 14.4), (10.4, 12)] {
                let top = base - height, slim = half - 2.2
                context.middleEastPaint([
                    (
                        ink.pale,
                        [
                            (center - half, base), (center - slim, top + 5), (center + half * 0.3, top),
                            (center + half * 0.34, base),
                        ]
                    ),
                    (
                        ink.stone,
                        [
                            (center + half * 0.34, base), (center + half * 0.3, top), (center + slim, top - 3.6),
                            (center + half, base),
                        ]
                    ),
                    (
                        ink.slope,
                        [
                            (center + half * 0.7, base), (center + slim * 0.7, top - 2), (center + slim, top - 3.6),
                            (center + half, base),
                        ]
                    ),
                    (
                        ink.ridge,
                        [
                            (center - slim - 0.8, top + 4.4), (center + half * 0.3, top - 1),
                            (center + slim + 0.8, top - 4.6),
                            (center + slim + 0.8, top - 1.8), (center + half * 0.3, top + 1.6),
                            (center - slim - 0.8, top + 6.8),
                        ]
                    ),
                ])
                base = top + 1
            }
            lantern(context, ink, center, base: base)
        }

        private static func plinth(_ context: GraphicsContext, _ ink: NativeCountryInk, _ center: Double) {
            context.middleEastBoxes(ink.pale, [[center - 42, 105, 56, 13], [center - 37, 100, 48, 6]])
            context.middleEastBoxes(ink.stone, [[center + 14, 105, 28, 13], [center + 11, 100, 26, 6]])
            context.middleEastArches(ink.ridge, [center - 41, 107.6, 54, 8], count: 8)
            context.middleEastArches(ink.ridge, [center + 14, 107.6, 27, 8], count: 4)
        }

        private static func lantern(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ center: Double, base: Double
        ) {
            context.middleEastBoxes(ink.pale, [[center - 6, 15, 8, base - 13]])
            context.middleEastBoxes(ink.stone, [[center + 2, 15, 4, base - 13]])
            context.middleEastArches(ink.ridge, [center - 5.4, 18, 11, 6.4], count: 3)
            context.middleEastBoxes(ink.slope, [[center - 6.8, 14, 13.6, 1.8]])
        }

        static let tigris: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([(ink.ridge, [(44, 126), (54, 116), (220, 116), (220, 126)])])
            for (center, height, lean) in [(76.0, 36.0, -5.0), (90, 26, 4), (207, 50, 4), (216, 34, 3)] {
                context.palm(center, base: 118, height: height, lean: lean, ink)
            }
            context.water(top: 118, from: 30, ink)
            for center in [186.0, 190, 194, 198, 203, 208, 213, 217] {
                context.middleEastLine(ink.leaf, 1.4, [(center, 130), (center + 1, 118), (center + 3.4, 109)])
                context.middleEastLine(ink.roof, 2, [(center + 2.4, 113), (center + 3.4, 109)])
            }
            context.ground(ink)
        }

        static func mashoof(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.middleEastPlaced(38 + 74 * travel, 127)
            boat.middleEastMold([
                (ink.leaf, [(14, -4), (16, -10), (24, -13), (34, -12), (42, -8), (43, -4)]),
                (ink.leaf.mix(with: ink.pale, by: 0.3), [(17, -8), (24, -11.6), (33, -11), (30, -8.4), (22, -7.4)]),
            ])
            boat.middleEastPaint([
                (
                    ink.accent,
                    [
                        (-3, -15), (1, -9), (8, -5.4), (20, -4.4), (36, -4.4), (48, -6), (55, -11), (59, -18), (58, -9),
                        (53, -2.4), (46, 0), (10, 0), (3, -3), (-1, -8),
                    ]
                ),
                (ink.roof, [(3, -3), (8, -2.6), (46, -2.6), (53, -2.6), (46, 0), (10, 0)]),
            ])
            boat.middleEastLine(ink.deep, 1.1, [(8, -4), (4, -26)])
        }
    }

    enum NativeIranScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.haze,
                    [
                        (32, 132), (58, 108), (76, 92), (92, 86), (108, 74), (130, 68), (150, 58), (176, 54), (198, 62),
                        (220, 58), (220, 132),
                    ]
                ),
                (ink.stone, [(150, 58), (176, 54), (198, 62), (220, 58), (220, 110), (180, 104), (166, 84)]),
                (ink.stone, [(92, 86), (108, 74), (120, 90), (112, 112), (84, 112)]),
            ])
        }

        static let hall: NativeCountryDrawing = { context, ink in
            for (center, top) in [(214.0, 30.0), (196, 24), (178, 24), (160, 24), (142, 52)] {
                column(context, ink, center, top: top, whole: top < 50)
            }
            for (left, top) in [(74.0, 74.0), (100.0, 64.0)] {
                let wide = 20.0
                context.middleEastBoxes(
                    ink.pale,
                    [
                        [left, top + 6, 5.4, 106 - top], [left + wide - 5.4, top + 6, 5.4, 106 - top],
                        [left, top + 6, wide, 6],
                    ])
                context.middleEastBoxes(
                    ink.slope, [[left + 5.4, top + 12, 1.6, 100 - top], [left + wide - 1.6, top + 6, 1.6, 106 - top]])
                context.middleEastPaint([
                    (
                        ink.stone,
                        [
                            (left - 1.6, top), (left + wide + 1.6, top), (left + wide - 0.4, top + 6),
                            (left + 0.4, top + 6),
                        ]
                    )
                ])
                for slot in 0..<6 {
                    context.middleEastBoxes(ink.slope, [[left + 1 + Double(slot) * 3.2, top + 1.4, 1, 4]])
                }
            }
        }

        static let terrace: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.stone, [(52, 124), (60, 106), (220, 106), (220, 124)]),
                (ink.pale, [(58, 109), (60, 106), (220, 106), (220, 109)]),
                (ink.slope, [(128, 124), (146, 109), (182, 109), (200, 124)]),
                (ink.pale, [(142, 124), (164, 110), (186, 124)]),
            ])
            for step in 0..<6 {
                let drop = Double(step) * 2.4
                context.middleEastBoxes(
                    ink.mid,
                    [
                        [143 - drop * 1.2, 110.4 + drop, 8, 0.9], [177 + drop * 1.2, 110.4 + drop, 8, 0.9],
                    ])
            }
            for center in [72.0, 82, 92, 102, 112, 122, 210] {
                context.middleEastMold([
                    (
                        ink.slope,
                        [(center, 111), (center + 2, 117), (center + 1.4, 121), (center - 1.4, 121), (center - 2, 117)]
                    )
                ])
            }
            context.middleEastMold([
                (ink.slope, [(20, 138), (54, 123), (110, 120), (170, 123), (232, 120), (240, 138)])
            ])
            for (center, height) in [(214.0, 40.0), (205.0, 28.0)] {
                context.cypress(center, base: 128, height: height, ink)
            }
            context.ground(ink)
        }

        static func cheetah(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAnimals.cheetah(
                context.middleEastPlaced(44 + 88 * travel, 128), ink, gather: 0.5 - 0.5 * cos((1 - travel) * .pi * 10))
        }

        private static func column(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ center: Double, top: Double, whole: Bool
        ) {
            context.middleEastBoxes(ink.pale, [[center - 2.8, top, 3.6, 108 - top]])
            context.middleEastBoxes(ink.stone, [[center + 0.8, top, 2, 108 - top]])
            context.middleEastPaint([
                (ink.pale, [(center - 3, 98), (center + 3, 98), (center + 5, 106), (center - 5, 106)]),
                (ink.slope, [(center + 0.8, 98), (center + 3, 98), (center + 5, 106), (center + 1.4, 106)]),
            ])
            guard whole else {
                context.middleEastPaint([
                    (ink.pale, [(center - 2.8, top + 1), (center - 1, top - 3), (center + 0.8, top + 1)])
                ])
                return
            }
            context.middleEastBoxes(
                ink.slope, [[center - 3.4, top + 12, 6.8, 1.4], [center - 3.4, top + 4, 6.8, 1.4]])
            for side in [-1.0, 1.0] {
                context.middleEastPaint([
                    (
                        side < 0 ? ink.pale : ink.stone,
                        [
                            (center, top + 3), (center, top - 4), (center + side * 3.4, top - 4.6),
                            (center + side * 4.6, top - 8), (center + side * 8.4, top - 6),
                            (center + side * 8.8, top - 3.4),
                            (center + side * 6.6, top - 2.4), (center + side * 6.8, top + 2.6),
                        ]
                    )
                ])
            }
        }
    }
#endif
