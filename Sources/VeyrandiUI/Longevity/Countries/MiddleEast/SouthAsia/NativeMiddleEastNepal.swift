#if os(iOS)
    import SwiftUI

    enum NativeNepalScene {
        private static let center = 172.0

        static let mountain: NativeCountryDrawing = { context, ink in
            let snow = Path.polygon([
                (34, 134), (58, 106), (74, 90), (88, 66), (96, 58), (106, 40), (114, 50), (121, 36), (128, 14),
                (134, 8), (141, 20), (146, 40), (158, 54),
                (170, 50), (188, 70), (204, 72), (224, 90), (224, 134),
            ])
            context.middleEastInside(snow, ink.pale) { inner in
                inner.middleEastPaint([
                    (
                        ink.slope,
                        [
                            (134, 8), (141, 20), (146, 40), (158, 54), (170, 50), (188, 70), (204, 72), (224, 90),
                            (224, 134), (140, 134), (146, 100), (134, 78), (140, 54), (131, 34),
                        ]
                    ),
                    (
                        ink.stone,
                        [(106, 40), (114, 50), (121, 36), (120, 58), (128, 80), (112, 92), (116, 70), (108, 58)]
                    ),
                    (ink.pale, [(134, 8), (141, 20), (146, 40), (142, 38), (140, 48), (136, 34), (133, 24)]),
                    (ink.stone, [(150, 48), (158, 54), (170, 50), (166, 64), (158, 60), (152, 70)]),
                    (ink.haze, [(88, 66), (96, 58), (98, 72), (90, 84), (92, 74)]),
                    (ink.haze, [(121, 60), (131, 46), (128, 62), (134, 78), (126, 72)]),
                    (ink.stone, [(74, 90), (82, 78), (84, 90), (76, 100)]),
                    (ink.slope, [(124, 28), (128, 22), (127, 36), (122, 44)]),
                ])
            }
            let ridge = Path.polygon([
                (32, 134), (58, 106), (74, 90), (80, 98), (90, 82), (98, 98), (108, 88), (120, 104), (132, 90),
                (144, 106), (158, 88), (170, 98), (184, 84), (200, 96), (224, 90), (224, 134),
            ])
            context.middleEastInside(ridge, ink.mid) { inner in
                inner.middleEastPaint([
                    (ink.ridge, [(90, 82), (98, 98), (108, 88), (104, 104), (112, 134), (90, 134), (94, 104)]),
                    (ink.ridge, [(74, 90), (80, 98), (78, 112), (88, 134), (70, 134), (72, 108)]),
                    (ink.ridge, [(132, 90), (144, 106), (150, 134), (130, 134), (134, 108)]),
                    (ink.ridge, [(184, 84), (200, 96), (224, 90), (224, 134), (190, 134), (190, 100)]),
                ])
            }
        }

        static let stupa: NativeCountryDrawing = { context, ink in
            terraces(context, ink)
            context.middleEastInside(shell, ink.pale) { inner in
                inner.middleEastMold([
                    (
                        ink.stone,
                        [
                            (center + 6, 70), (center + 13, 84), (center + 12, 108), (center + 40, 108),
                            (center + 40, 70),
                        ]
                    )
                ])
                for step in 0..<8 {
                    let left = center - 30 + Double(step) * 7.6
                    inner.middleEastMold([
                        (
                            ink.accent,
                            [
                                (left, 86), (left + 3.8, 90.6), (left + 7.6, 86), (left + 7, 84.8), (left + 3.8, 88.8),
                                (left + 0.6, 84.8),
                            ]
                        )
                    ])
                }
                inner.middleEastBoxes(ink.accent, [[center - 30, 97.6, 60, 1.8]])
                inner.middleEastBoxes(ink.roof, [[center - 30, 100.4, 60, 1]])
            }
            tower(context, ink)
            spire(context, ink)
        }

        static let trail: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            context.middleEastFlags(
                ink, from: CGPoint(x: center, y: 30), to: CGPoint(x: 124, y: 109), sag: 9, count: 12)
            context.middleEastFlags(
                ink, from: CGPoint(x: center, y: 30), to: CGPoint(x: 226, y: 100), sag: 7, count: 12)
            context.middleEastMold([
                (ink.slope, [(18, 138), (52, 125.6), (92, 121), (140, 123), (190, 121.4), (234, 122), (240, 138)]),
                (ink.stone, [(38, 138), (70, 125.4), (104, 122.6), (144, 125), (190, 124), (234, 125), (240, 138)]),
            ])
            for (left, top, width) in [
                (104.0, 125.0, 8.0), (113.0, 126.4, 6.0), (176.0, 125.4, 8.0), (62.0, 127.0, 6.0),
            ] {
                context.middleEastMold([
                    (
                        ink.mid,
                        [
                            (left, top + 5), (left + 0.6, top + 1), (left + width * 0.5, top - 0.6),
                            (left + width, top + 1.6), (left + width + 0.6, top + 5),
                        ]
                    ),
                    (
                        ink.haze,
                        [
                            (left + 1.4, top + 2), (left + width * 0.44, top + 0.2), (left + width * 0.6, top + 1.4),
                            (left + 2.6, top + 3),
                        ]
                    ),
                ])
            }
            for (spot, width, height) in [
                (SIMD2(150.0, 130.0), 18.0, 9.0), (SIMD2(200.0, 130.0), 24.0, 13.0), (SIMD2(218.0, 130.0), 22.0, 16.0),
            ] {
                context.middleEastClump(spot, width: width, height: height, green)
                for (along, rise) in [(-0.3, 0.4), (-0.06, 0.7), (0.2, 0.46), (0.36, 0.24), (0.0, 0.24)] {
                    let bloom = CGPoint(x: spot.x + width * along, y: spot.y - height * rise)
                    context.disc(bloom, 1.5, ink.roof)
                    context.disc(CGPoint(x: bloom.x - 0.4, y: bloom.y - 0.4), 0.6, ink.middleEastClay.light)
                }
            }
            context.ground(ink)
        }

        static func yak(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastYak.walk(
                context.middleEastPlaced(12 + 40 * travel, 129, scale: 0.98), ink,
                NativeMiddleEastGait(reach: 3.6, lift: 2, distance: 40, scale: 0.98, travel: travel))
        }

        private static var shell: Path {
            Path { path in
                path.move(to: CGPoint(x: center - 27, y: 105))
                path.addCurve(
                    to: CGPoint(x: center - 9, y: 73), control1: CGPoint(x: center - 30, y: 88),
                    control2: CGPoint(x: center - 20, y: 76))
                path.addLine(to: CGPoint(x: center + 9, y: 73))
                path.addCurve(
                    to: CGPoint(x: center + 27, y: 105), control1: CGPoint(x: center + 20, y: 76),
                    control2: CGPoint(x: center + 30, y: 88))
                path.closeSubpath()
            }
        }

        private static func terraces(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (half, top) in [(46.0, 117.0), (39.0, 110.4), (32.0, 104.0)] {
                context.middleEastBoxes(ink.pale, [[center - half, top, half * 1.36, 7]])
                context.middleEastBoxes(ink.stone, [[center + half * 0.36, top, half * 0.64, 7]])
                context.middleEastBoxes(ink.roof, [[center - half - 0.8, top - 0.6, half * 2 + 1.6, 1.6]])
                for left in stride(from: center - half + 3, to: center + half - 3, by: 6.4) {
                    context.middleEastBoxes(ink.slope, [[left, top + 2.4, 2.6, 3.4]])
                    context.middleEastBoxes(ink.accent, [[left + 0.7, top + 3.2, 1.2, 2.6]])
                }
            }
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastBoxes(ink.stone, [[center - 12, 72, 24, 2.4]])
            context.middleEastBoxes(ink.pale, [[center - 10, 58, 13, 14.4]])
            context.middleEastBoxes(ink.stone, [[center + 3, 58, 7, 14.4]])
            for side in [-5.2, 3.6] {
                context.middleEastMold([
                    (
                        ink.deep,
                        [
                            (center + side - 3.2, 66), (center + side, 63.6), (center + side + 3.4, 65.2),
                            (center + side, 67.2),
                        ]
                    ),
                    (
                        ink.pale,
                        [
                            (center + side - 2, 65.8), (center + side, 64.6), (center + side + 2, 65.2),
                            (center + side, 66.4),
                        ]
                    ),
                ])
                context.disc(CGPoint(x: center + side + 0.1, y: 65.5), 0.9, ink.roof)
                context.middleEastLine(
                    ink.deep, 0.8, [(center + side - 3.4, 62.8), (center + side, 61.4), (center + side + 3.4, 62.4)])
            }
            context.middleEastLine(
                ink.roof, 1, [(center - 1.2, 66.8), (center - 0.2, 68.6), (center - 1.4, 69.6), (center + 0.4, 70.8)])
            context.middleEastBoxes(ink.roof, [[center - 11, 57.4, 22, 2.6]])
            context.middleEastBoxes(ink.middleEastClay.shade, [[center + 3, 57.4, 8, 2.6]])
            context.middleEastBoxes(ink.accent, [[center - 12, 55.4, 24, 2]])
        }

        private static func spire(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let gold = ink.middleEastSand
            for ring in 0..<13 {
                let half = 9.4 - Double(ring) * 0.58, top = 53.7 - Double(ring) * 1.62
                context.middleEastBoxes(
                    ring.isMultiple(of: 2) ? ink.accent : gold.base, [[center - half, top, half * 1.3, 1.8]])
                context.middleEastBoxes(
                    ring.isMultiple(of: 2) ? ink.roof : gold.shade, [[center + half * 0.3, top, half * 0.7, 1.8]])
            }
            context.middleEastPaint([
                (ink.accent, [(center - 5, 34.4), (center + 5, 34.4), (center + 3.2, 30.8), (center - 3.2, 30.8)]),
                (ink.roof, [(center + 1.4, 34.4), (center + 5, 34.4), (center + 3.2, 30.8), (center + 0.8, 30.8)]),
                (
                    ink.accent,
                    [(center - 1.8, 31), (center - 0.9, 26.4), (center, 21), (center + 0.9, 26.4), (center + 1.8, 31)]
                ),
            ])
        }
    }

    enum NativeMiddleEastYak {
        static func walk(_ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait) {
            let far = ink.deep.mix(with: ink.mid, by: 0.3), sway = sin(gait.phase * 2 * .pi)
            context.middleEastMold([
                (
                    ink.stone,
                    [
                        (3, -21), (-1.6, -17), (-3.6 + sway, -9), (-3 + sway * 1.4, -3), (0.4 + sway, -5), (2, -11),
                        (5, -16),
                    ]
                ),
                (ink.slope, [(2, -17), (-0.4, -12), (-1 + sway, -5), (1 + sway * 0.8, -6), (2.6, -12)]),
            ])
            for (hip, offset, hind) in [(9.0, 0.5, true), (29.4, 0.75, false)] {
                limb(context, ink, (hip, hind), gait.foot(offset), far)
            }
            for (hip, offset, hind) in [(6.6, 0.0, true), (27.0, 0.25, false)] {
                limb(context, ink, (hip, hind), gait.foot(offset), ink.deep)
            }
            context.middleEastMold([
                (
                    ink.deep,
                    [
                        (1.6, -18), (4, -23.4), (12, -25), (20, -25.4), (26, -29), (31.6, -28), (35, -23), (36.6, -16),
                        (34, -9), (31.6, -5 - sway * 0.6), (28.6, -8.4), (25, -4.6 + sway * 0.6),
                        (21, -8), (17, -4.4 - sway * 0.6), (13, -7.6), (9.4, -4.4 + sway * 0.6), (6, -8), (3, -6),
                        (1.4, -11),
                    ]
                )
            ])
            for (start, drop) in [(7.0, 6.0), (13.6, 6.6), (21.6, 6.4), (28.0, 7.0), (32.0, 6.0)] {
                context.middleEastLine(ink.mid, 0.9, [(start, -16), (start - 0.8, -12.6), (start - 0.4, -15 + drop)])
            }
            load(context, ink)
            head(context.middleEastPlaced(34, -17 + sin(gait.phase * 4 * .pi) * 0.5), ink)
        }

        private static func limb(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ joint: (Double, Bool), _ step: SIMD2<Double>,
            _ color: Color
        ) {
            let (hip, hind) = joint
            context.middleEastLimb(
                NativeMiddleEastLimb(hip: [hip, -10], upper: 5, lower: 6, width: [6, 3.4, 2.8], hind: hind), step,
                color, hoof: ink.ridge)
        }

        private static func load(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastPaint([
                (ink.accent, [(8.6, -25.4), (21.6, -26.2), (22.4, -13), (9.4, -12.4)]),
                (ink.roof, [(8.8, -22), (21.8, -22.8), (22, -19.4), (9, -18.6)]),
                (ink.pale, [(9.1, -16.8), (22.2, -17.4), (22.3, -16.2), (9.2, -15.6)]),
            ])
            context.middleEastMold([
                (ink.middleEastSand.base, [(9.4, -25), (9.8, -29.4), (15, -31), (20.4, -30), (21, -26)]),
                (ink.middleEastSand.shade, [(16.4, -25.6), (17, -30.6), (20.4, -30), (21, -26)]),
            ])
            context.middleEastLine(ink.roof, 0.9, [(13, -30.6), (12.6, -25.4)])
        }

        private static func head(_ place: GraphicsContext, _ ink: NativeCountryInk) {
            place.middleEastMold([
                (ink.stone, [(3.4, -7), (1.6, -11), (3, -15.4), (4.6, -15.8), (4, -11.4), (5.4, -8)])
            ])
            place.middleEastMold([
                (
                    ink.deep,
                    [
                        (-4, -7), (1, -9.4), (6, -8.4), (10, -3), (12.4, 2.4), (11, 5), (7, 4.6), (2, 4.4), (-3, 6),
                        (-5, 1),
                    ]
                ),
                (ink.stone, [(8.4, 0.4), (11.6, 0), (12.6, 3), (11, 5.2), (7.8, 4.4)]),
                (ink.mid, [(1, -8.8), (5, -8), (7, -4), (3.6, -3), (0.6, -5)]),
                (ink.pale, [(6, -7), (9, -9.4), (10.6, -13.4), (9.4, -17), (11.8, -14.6), (12, -10), (8.6, -5.4)]),
            ])
            place.disc(CGPoint(x: 6.6, y: -3), 0.8, ink.pale)
            place.disc(CGPoint(x: 11.2, y: 2.4), 0.6, ink.deep)
            place.middleEastLine(ink.roof, 1.4, [(-2, -6.4), (-1, 0), (-2, 5.6)])
            place.disc(CGPoint(x: -1.4, y: 7), 1.5, ink.accent)
        }
    }
#endif
