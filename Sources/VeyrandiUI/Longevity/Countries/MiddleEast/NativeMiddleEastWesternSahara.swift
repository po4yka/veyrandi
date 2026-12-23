#if os(iOS)
    import SwiftUI

    enum NativeWesternSaharaScene {
        static let coast: NativeCountryDrawing = { context, ink in
            let dune = Path.middleEastSmooth([
                (84, 112), (98, 98), (114, 84), (130, 71), (144, 65), (158, 70), (176, 80), (196, 86), (226, 92),
                (232, 116), (150, 118),
            ])
            context.middleEastInside(dune, ink.pale) { inner in
                inner.middleEastMold([
                    (
                        ink.stone,
                        [
                            (144, 62), (141, 76), (148, 88), (144, 100), (154, 120), (236, 120), (236, 88), (196, 82),
                            (170, 72),
                        ]
                    ),
                    (ink.haze, [(176, 76), (172, 90), (182, 100), (180, 118), (236, 120), (236, 84)]),
                ])
                for (start, level) in [(108.0, 100.0), (118.0, 93.0), (112.0, 106.0), (126.0, 86.0)] {
                    inner.middleEastLine(
                        ink.haze, 1, [(start, level), (start + 10, level - 2.6), (start + 22, level - 1)])
                }
            }
            context.middleEastMold([
                (ink.slope, [(34, 138), (62, 112), (94, 107), (140, 106), (190, 107), (234, 105), (244, 138)]),
                (ink.mid, [(40, 138), (70, 115), (110, 111), (160, 111), (234, 109), (244, 138)]),
            ])
            context.middleEastSwell(ink.pale, [[76, 112, 12], [102, 109.6, 14], [70, 117, 14]], height: 1.2)
        }

        static let tent: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            context.middleEastMold([
                (sand.shade, [(68, 138), (92, 121), (124, 115), (170, 114), (234, 112), (244, 138)]),
                (sand.base, [(14, 138), (44, 127), (88, 121.6), (136, 119), (188, 119), (234, 117), (244, 138)]),
                (sand.light, [(32, 134), (58, 126.6), (92, 122.6), (124, 121), (108, 125), (70, 129)]),
            ])
            interior(context, ink)
            roof(context, ink)
        }

        static let sand: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, green = ink.middleEastGreen
            context.middleEastSwell(sand.shade, [[88, 127.4, 26], [130, 128.4, 28], [172, 127.6, 26]], height: 1.2)
            tea(context.middleEastPlaced(112, 128), ink)
            for (center, size) in [(209.0, 1.0), (217.0, 0.8), (80.0, 0.7)] {
                let place = context.middleEastPlaced(center, 129.6, scale: size)
                place.middleEastPaint([
                    (
                        green.shade,
                        [
                            (-4, 0), (-7, -6), (-2.4, -3), (-3, -10), (0.4, -3.6), (3.4, -9.4), (2.6, -2.8), (7, -5.6),
                            (4, 0),
                        ]
                    ),
                    (green.light, [(-1.6, 0), (-3.4, -6.4), (-0.2, -2), (1.4, -6.4), (1.4, 0)]),
                ])
            }
            context.ground(ink)
        }

        static func flamingos(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, spot) in [SIMD2(62.0, 76.0), SIMD2(46.0, 95.0), SIMD2(30.0, 114.0)].enumerated() {
                let lag = travel - Double(index) * 0.07
                var place = context.middleEastPlaced(
                    spot.x + 30 * travel, spot.y - 34 * travel + sin(lag * 9) * 1.4, scale: 0.62 - Double(index) * 0.04)
                place.rotate(by: .degrees(-10 + 6 * travel))
                NativeMiddleEastFlyers.flamingo(place, ink, NativeMiddleEastWing.beat(lag, count: 7.5))
            }
        }

        private static func interior(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let clay = ink.middleEastClay
            context.middleEastPaint([
                (clay.dark, [(124, 122), (127, 106), (146, 97), (178, 95), (203, 105), (208, 121)])
            ])
            for (index, left) in stride(from: 128.0, to: 204, by: 6.4).enumerated() {
                let color = [clay.shade, clay.base, ink.middleEastSand.base, clay.base][index % 4]
                context.middleEastBoxes(color, [[left, 106, 4.6, 13]])
            }
            context.middleEastPaint([
                (clay.base, [(126, 119), (206, 118), (212, 124), (118, 125)]),
                (ink.accent, [(124, 120.6), (208, 119.6), (209.6, 121.4), (122, 122.4)]),
            ])
            for left in stride(from: 126.0, to: 204, by: 9) {
                context.middleEastPaint([
                    (ink.pale, [(left + 2, 122.8), (left + 4.4, 121.6), (left + 6.8, 122.6), (left + 4.4, 123.8)])
                ])
            }
            for post in [146.0, 178.0] {
                context.middleEastBoxes(ink.middleEastSand.dark, [[post - 0.9, 94, 1.8, 29]])
            }
            context.middleEastMold([
                (ink.leaf, [(186, 119.4), (186.6, 114.6), (192, 113.6), (198, 114.6), (198.6, 119.4)]),
                (ink.accent, [(190, 115), (190.6, 111), (195, 110.4), (199.6, 111.4), (200, 115)]),
            ])
        }

        private static func roof(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wool = ink.deep.mix(with: ink.roof, by: 0.3), stripe = ink.middleEastSand.base
            let cloth = Path { path in
                path.move(to: CGPoint(x: 116, y: 113))
                path.addQuadCurve(to: CGPoint(x: 146, y: 89), control: CGPoint(x: 134, y: 101))
                path.addQuadCurve(to: CGPoint(x: 178, y: 86), control: CGPoint(x: 162, y: 96))
                path.addQuadCurve(to: CGPoint(x: 214, y: 111), control: CGPoint(x: 192, y: 101))
                path.addQuadCurve(to: CGPoint(x: 178, y: 104), control: CGPoint(x: 196, y: 104))
                path.addQuadCurve(to: CGPoint(x: 146, y: 105.6), control: CGPoint(x: 162, y: 108))
                path.addQuadCurve(to: CGPoint(x: 116, y: 113), control: CGPoint(x: 132, y: 106))
            }
            context.middleEastInside(cloth, wool) { inner in
                inner.middleEastLine(
                    stripe, 1.3, [(114, 111), (130, 103), (146, 96), (162, 99.6), (178, 94), (196, 101), (216, 109)])
                inner.middleEastLine(
                    ink.roof, 1.2,
                    [(114, 113), (130, 106), (146, 100.4), (162, 103.4), (178, 98.6), (196, 103.6), (216, 111)])
                inner.middleEastMold([
                    (ink.ridge, [(147, 88), (156, 92), (162, 95), (158, 97), (150, 94)]),
                    (ink.ridge, [(179, 85), (190, 93), (200, 100), (192, 99), (183, 93)]),
                ])
            }
            for (start, end) in [
                ((117.0, 112.4), (103.0, 122.0)), ((213.0, 110.6), (222.0, 118.0)), ((122.0, 110.0), (112.0, 125.0)),
            ] {
                context.middleEastLine(ink.ridge, 0.7, [start, end])
                context.middleEastLine(ink.deep, 1.3, [(end.0 - 0.8, end.1 - 1.6), (end.0 + 0.6, end.1 + 1)])
            }
            for post in [146.0, 178.0] {
                context.middleEastBoxes(ink.middleEastSand.dark, [[post - 0.8, post < 160 ? 86 : 83, 1.6, 4]])
            }
        }

        private static func tea(_ place: GraphicsContext, _ ink: NativeCountryInk) {
            place.middleEastMold([(ink.middleEastClay.base, [(-15, 1), (-11, -2), (12, -2.4), (17, 0.6), (2, 2.6)])])
            place.middleEastPaint([(ink.stone, [(-8, -2), (9, -2), (7.6, -0.4), (-6.6, -0.4)])])
            place.middleEastLine(ink.ridge, 1.1, [(-3.6, -7), (-6.4, -6.4), (-6, -3.6), (-3.2, -3)])
            place.middleEastMold([
                (ink.slope, [(-3.6, -2), (-4, -5), (-2.4, -8), (1.6, -8), (3.2, -5), (2.8, -2)]),
                (ink.pale, [(-2.8, -4), (-2.4, -6.6), (-0.6, -7.4), (-1.2, -3.6)]),
                (ink.slope, [(2.4, -4.2), (5, -6), (6.4, -9), (7, -8.4), (6, -5), (3.4, -2.6)]),
                (ink.ridge, [(-2.2, -8), (-0.4, -10.4), (1.4, -8)]),
            ])
            for left in [-7.4, 6.4] { place.middleEastBoxes(ink.accent, [[left, -4.6, 2.4, 2.8]]) }
        }
    }
#endif
