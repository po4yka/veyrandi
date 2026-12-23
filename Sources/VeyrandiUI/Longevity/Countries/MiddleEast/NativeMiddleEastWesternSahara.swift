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
            tea(context.middleEastPlaced(90, 128.4), ink)
            for (center, size) in [(209.0, 1.0), (217.0, 0.8), (62.0, 0.6)] {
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

            let clay = ink.middleEastClay, sand = ink.middleEastSand
            context.middleEastPaint([(ink.deep, [(130, 123), (140, 106), (194, 105), (202, 121)])])
            for (index, left) in stride(from: 139.0, to: 192, by: 6).enumerated() {
                context.middleEastBoxes([clay.shade, clay.dark][index % 2], [[left, 109, 6, 11]])
            }
            context.middleEastBoxes(sand.shade, [[139, 112.6, 54, 1.4]])
            context.middleEastPaint([
                (clay.base, [(134, 119.4), (198, 118.6), (206, 124.6), (124, 125.6)]),
                (ink.accent, [(132, 120.8), (200, 120), (201.4, 121.8), (130, 122.6)]),
            ])
            for left in stride(from: 131.0, to: 196, by: 9) {
                context.middleEastPaint([
                    (ink.pale, [(left + 2, 124), (left + 4.4, 122.9), (left + 6.8, 123.8), (left + 4.4, 125)])
                ])
            }
            context.middleEastMold([
                (ink.leaf, [(176, 120), (176.4, 115.6), (182, 114.6), (188, 115.6), (188.6, 120)]),
                (ink.accent, [(180, 116), (180.6, 112.2), (185, 111.6), (189, 112.4), (189.6, 116)]),
                (ink.roof, [(148, 120.4), (148.4, 116.4), (153, 115.6), (158, 116.4), (158.4, 120.4)]),
            ])
        }

        private static func roof(_ context: GraphicsContext, _ ink: NativeCountryInk) {

            let wool = ink.deep.mix(with: ink.roof, by: 0.3), fold = ink.deep.mix(with: ink.roof, by: 0.12)
            for (foot, tip) in [((156.0, 100.0), (172.0, 77.0)), ((178.0, 100.0), (161.0, 78.0))] {
                context.middleEastLine(ink.middleEastSand.dark, 1.7, [foot, tip])
            }
            for (start, end) in [
                ((116.0, 119.0), (102.0, 125.0)), ((218.0, 116.0), (224.0, 121.0)), ((141.0, 106.4), (122.0, 127.0)),
            ] {
                context.middleEastLine(ink.ridge, 0.8, [start, end])
                context.middleEastLine(
                    ink.middleEastSand.dark, 1.2, [(end.0 - 0.5, end.1 - 1.4), (end.0 + 0.4, end.1 + 1)])
            }
            let cloth = Path { path in
                path.move(to: CGPoint(x: 111, y: 123))
                path.addQuadCurve(to: CGPoint(x: 162, y: 84), control: CGPoint(x: 143, y: 106))
                path.addQuadCurve(to: CGPoint(x: 171, y: 84), control: CGPoint(x: 166.5, y: 81.6))
                path.addQuadCurve(to: CGPoint(x: 223, y: 119), control: CGPoint(x: 190, y: 105))
                path.addLine(to: CGPoint(x: 203, y: 121.6))
                path.addQuadCurve(to: CGPoint(x: 193, y: 105.6), control: CGPoint(x: 200, y: 112))
                path.addQuadCurve(to: CGPoint(x: 141, y: 106.4), control: CGPoint(x: 167, y: 111.6))
                path.addQuadCurve(to: CGPoint(x: 129, y: 123.6), control: CGPoint(x: 133, y: 114))
                path.closeSubpath()
            }
            let stripe = ink.middleEastSand.base
            context.middleEastInside(cloth, wool) { inner in
                inner.middleEastPaint([
                    (fold, [(170, 80), (182, 100), (186, 112), (204, 124), (230, 124), (190, 98)]),
                    (fold, [(160, 82), (140, 100), (118, 126), (126, 126), (146, 104)]),
                ])
                for (tip, foot) in [
                    ((164.0, 82.0), (156.0, 112.0)), ((168.0, 82.0), (174.0, 112.0)), ((166.0, 82.0), (166.0, 112.0)),
                ] {
                    inner.middleEastLine(ink.ridge, 0.9, [tip, foot])
                }
                inner.middleEastLine(
                    stripe, 1.5,
                    [(121, 126), (131, 111), (140, 102.6), (166, 107), (193, 101.6), (203, 111), (212, 124)])
                inner.middleEastLine(
                    ink.roof, 1.3, [(116, 126), (128, 109), (141, 99), (166, 103), (192, 98), (206, 109), (219, 124)])
            }
            for post in [141.0, 193.0] {
                context.middleEastBoxes(ink.middleEastSand.dark, [[post - 0.8, 105, 1.6, 18]])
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
