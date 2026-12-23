#if os(iOS)
    import SwiftUI

    enum NativeIndiaScene {
        private static let center = 154.0

        static let gardens: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            for (spot, width, height): (SIMD2<Double>, Double, Double) in [
                (SIMD2(90.0, 103.0), 22.0, 17.0), (SIMD2(108.0, 103.0), 24.0, 21.0), (SIMD2(203.0, 103.0), 26.0, 20.0),
                (SIMD2(218.0, 103.0), 22.0, 24.0),
            ] { context.middleEastClump(spot, width: width, height: height, green) }
            for side in [-39.0, 39] { minaret(context, ink, center + side, top: 45, half: 1.9) }
        }

        static let tomb: NativeCountryDrawing = { context, ink in
            dome(context, ink)
            for side in [-24.0, 24] { chhatri(context, ink, center + side) }
            context.middleEastBoxes(ink.pale, [[center - 32, 58, 64, 36]])
            context.middleEastBoxes(ink.stone, [[center - 32, 58, 9, 36], [center + 23, 58, 9, 36]])
            context.middleEastBoxes(ink.haze, [[center - 32, 58, 9, 1.4], [center - 23, 58, 10.4, 1.4]])
            for side in [-27.5, -17.8, 17.8, 27.5] {
                for top in [62.0, 78] { niche(context, ink, [center + side - 3.2, top, 6.4, 13.4]) }
            }
            portal(context, ink)
            plinth(context, ink)
            for side in [-57.0, 57] { minaret(context, ink, center + side, top: 34, half: 2.7) }
        }

        static let river: NativeCountryDrawing = { context, ink in
            let clay = ink.middleEastClay, green = ink.middleEastGreen
            context.middleEastPaint([
                (clay.base, [(80, 116), (82, 103), (224, 103), (224, 116)]),
                (clay.light, [(81, 103), (224, 103), (224, 104.6), (81, 104.6)]),
                (clay.shade, [(80.6, 106.6), (224, 106.6), (224, 107.4), (80.6, 107.4)]),
            ])
            context.middleEastArches(clay.dark, [86, 108.6, 136, 7.4], count: 17, rise: 1.6)
            for left: Double in [79, 141, 203] {
                context.middleEastRound([left + 3, 101, 7.4, 15], flare: 0.4, clay)
                context.middleEastDome(
                    CGPoint(x: left + 3, y: 101), width: 8, height: 4.4, ink.pale, ink.stone)
            }
            context.middleEastSea(top: 115.4, from: 34, ink)
            for (left, top, width) in [(133.0, 119.0, 42.0), (138.0, 122.6, 32.0), (146.0, 126.0, 17.0)] {
                context.middleEastSwell(ink.stone, [[left, top, width]], height: 1.8)
            }
            for left in [95.0, 209] {
                context.middleEastSwell(
                    ink.stone, [[left - 3, 119, 6], [left - 2, 122, 5], [left - 2, 125, 4]], height: 1.4)
            }
            context.middleEastMold([
                (green.shade, [(6, 138), (28, 125), (62, 121), (94, 123), (122, 128.6), (134, 138)]),
                (green.base, [(18, 138), (40, 126.4), (68, 123.6), (96, 126), (118, 131), (124, 138)]),
            ])
            for (place, size) in [(98.0, 1.0), (106.0, 0.8), (18.0, 0.7), (208.0, 1.0), (216.0, 1.2)] {
                let spot = context.middleEastPlaced(place, 130, scale: size)
                for lean in [-5.0, -2, 1.4, 4.6] {
                    spot.middleEastPaint([
                        (
                            lean < 0 ? green.dark : green.light,
                            [(lean * 0.3 - 1, 0), (lean, -9 + abs(lean) * 0.6), (lean * 0.3 + 1, 0)]
                        )
                    ])
                }
            }
            context.ground(ink)
        }

        static func peacock(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastPeafowl.walk(
                context.middleEastPlaced(34 + 17 * travel, 127.4, scale: 0.98), ink,
                NativeMiddleEastGait(reach: 3.4, lift: 2.6, distance: 17, scale: 0.98, travel: travel))
        }

        private static func dome(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastBoxes(ink.stone, [[center - 15, 45, 30, 12]])
            context.middleEastBoxes(ink.pale, [[center - 15, 45, 19, 12]])
            context.middleEastBoxes(ink.slope, [[center - 15.4, 47.6, 30.8, 1]])
            context.middleEastDome(CGPoint(x: center, y: 46), width: 38, height: 32, ink.pale, ink.stone)
            context.middleEastPaint([
                (
                    ink.slope,
                    [
                        (center - 4.6, 17), (center, 12.6), (center + 4.6, 17), (center + 2.4, 18.4), (center, 16.8),
                        (center - 2.4, 18.4),
                    ]
                )
            ])
            context.middleEastLine(ink.accent, 1.2, [(center, 14), (center, 4.6)])
            context.disc(CGPoint(x: center, y: 11), 1.5, ink.accent)
            context.disc(CGPoint(x: center, y: 7.6), 1, ink.accent)
        }

        private static func chhatri(_ context: GraphicsContext, _ ink: NativeCountryInk, _ place: Double) {
            context.middleEastBoxes(ink.slope, [[place - 4.4, 50, 8.8, 8]])
            context.middleEastBoxes(
                ink.pale,
                [
                    [place - 5.4, 50, 1.6, 8.4], [place - 1.8, 50, 1.4, 8.4], [place + 1.2, 50, 1.4, 8.4],
                    [place + 4, 50, 1.6, 8.4],
                ])
            context.middleEastBoxes(ink.stone, [[place - 7, 49, 14, 1.4]])
            context.middleEastDome(CGPoint(x: place, y: 49), width: 13, height: 9, ink.pale, ink.stone)
            context.middleEastBoxes(ink.accent, [[place - 0.5, 37.4, 1, 3.4]])
        }

        private static func niche(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            context.middleEastBoxes(ink.haze, [[frame.x - 0.8, frame.y - 1.2, frame.z + 1.6, frame.w + 1.2]])
            context.fill(.middleEastArch(frame, rise: 4.6), with: .color(ink.slope))
            context.fill(
                .middleEastArch([frame.x + 1.4, frame.y + 4.4, frame.z - 2.8, frame.w - 4.4], rise: 2.8),
                with: .color(ink.ridge))
        }

        private static func portal(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastBoxes(ink.haze, [[center - 13, 51, 26, 43]])
            context.middleEastBoxes(ink.pale, [[center - 11.6, 52.6, 23.2, 41.4]])
            context.middleEastBoxes(
                ink.slope,
                [[center - 10.4, 53.8, 20.8, 1], [center - 10.4, 53.8, 1, 40.2], [center + 9.4, 53.8, 1, 40.2]])
            for side in [-1.0, 1] {
                context.middleEastMold([
                    (
                        ink.accent,
                        [
                            (center + side * 8.4, 56), (center + side * 4.6, 56.6), (center + side * 7, 58.6),
                            (center + side * 8.2, 62),
                        ]
                    )
                ])
                context.middleEastBoxes(ink.slope, [[center + side * 13 - 0.7, 45, 1.4, 6]])
                context.disc(CGPoint(x: center + side * 13, y: 44.6), 1.2, ink.slope)
            }
            context.fill(.middleEastArch([center - 8.2, 57, 16.4, 37], rise: 11), with: .color(ink.stone))
            context.fill(.middleEastArch([center - 6.6, 60, 14.8, 34], rise: 10), with: .color(ink.slope))
            context.middleEastBoxes(ink.haze, [[center - 5.6, 72.6, 11.2, 1.2]])
            context.fill(.middleEastArch([center - 4.2, 64.4, 8.4, 7.4], rise: 4.6), with: .color(ink.ridge))
            context.fill(.middleEastArch([center - 4.2, 76, 8.4, 18], rise: 5), with: .color(ink.deep))
        }

        private static func plinth(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastBoxes(ink.pale, [[90, 94, 128, 9]])
            context.middleEastBoxes(ink.stone, [[90, 94, 128, 1.3], [186, 95.3, 32, 7.7]])
            context.middleEastArches(ink.stone, [92, 96.6, 92, 6.4], count: 14, rise: 1.8)
            context.middleEastArches(ink.slope, [187, 96.6, 30, 6.4], count: 5, rise: 1.8)
        }

        private static func minaret(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ place: Double, top: Double, half: Double
        ) {
            context.middleEastPaint([
                (
                    ink.pale,
                    [
                        (place - half * 0.76, top), (place + half * 0.1, top), (place + half * 0.2, 95),
                        (place - half * 1.2, 95),
                    ]
                ),
                (
                    ink.stone,
                    [
                        (place + half * 0.1, top), (place + half * 0.76, top), (place + half * 1.2, 95),
                        (place + half * 0.2, 95),
                    ]
                ),
            ])
            for part in [0.0, 0.33, 0.66] {
                let level = top + (95 - top) * part
                context.middleEastPaint([
                    (
                        ink.slope,
                        [
                            (place - half * 1.7, level), (place + half * 1.7, level), (place + half, level + 2.6),
                            (place - half, level + 2.6),
                        ]
                    ),
                    (
                        ink.pale,
                        [
                            (place - half * 1.7, level - 0.9), (place + half * 1.7, level - 0.9),
                            (place + half * 1.7, level + 0.3), (place - half * 1.7, level + 0.3),
                        ]
                    ),
                ])
            }
            context.middleEastBoxes(ink.slope, [[place - half * 0.5, top - 4.6, half, 4]])
            context.middleEastBoxes(
                ink.pale, [[place - half * 1.05, top - 4.6, 1, 4], [place + half * 1.05 - 1, top - 4.6, 1, 4]])
            context.middleEastDome(
                CGPoint(x: place, y: top - 4.4), width: half * 2.8, height: half * 2, ink.pale, ink.stone)
            context.middleEastBoxes(ink.accent, [[place - 0.45, top - 6.2 - half * 2, 0.9, 2.4]])
        }
    }

    enum NativeMiddleEastPeafowl {
        static func walk(_ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait) {
            let blue = ink.mid, green = ink.middleEastGreen, sway = sin(gait.phase * 2 * .pi)
            leg(context, ink, gait.foot(0.5), [6.4, -9])
            context.middleEastMold([
                (
                    green.dark,
                    [
                        (8, -17), (-4, -16), (-18, -11 + sway * 0.6), (-34, -4.6 + sway), (-38, -1), (-24, -1.4),
                        (-8, -5), (4, -8),
                    ]
                ),
                (
                    green.base,
                    [
                        (7, -17), (-4, -15.4), (-18, -9.8 + sway * 0.6), (-33, -3.6 + sway), (-20, -5), (-8, -8),
                        (3, -11),
                    ]
                ),
            ])
            var rings = Path(), eyes = Path()
            for (index, spot) in [
                SIMD2(-31.0, -2.8), SIMD2(-26, -5.2), SIMD2(-21, -3.4), SIMD2(-19, -8), SIMD2(-13, -5.6),
                SIMD2(-11.4, -11), SIMD2(-5, -8.4), SIMD2(-3.4, -13.4),
            ].enumerated() {
                let size = 1.7 - Double(index) * 0.07
                rings.addEllipse(
                    in: CGRect(x: spot.x - size * 1.2, y: spot.y - size, width: size * 2.4, height: size * 2))
                eyes.addEllipse(
                    in: CGRect(x: spot.x - size * 0.2, y: spot.y - size * 0.55, width: size * 1.1, height: size * 1.1))
            }
            context.fill(rings, with: .color(ink.accent))
            context.fill(eyes, with: .color(ink.deep))
            leg(context, ink, gait.foot(0), [5, -8.6])
            context.middleEastMold([
                (blue, [(-1, -13), (4, -17.6), (10, -18.4), (14.6, -15.4), (13, -10), (6, -7.4), (0, -9)])
            ])
            context.middleEastInside(
                .middleEastSmooth([(-4, -13), (2, -16.4), (8, -15.4), (6.6, -11), (0, -9.6)]), ink.pale
            ) { inner in
                for left in [-2.6, 0.2, 3, 5.8] {
                    inner.middleEastLine(ink.ridge, 0.9, [(left, -18), (left + 1.4, -8)])
                }
            }
            head(context, ink, blue, nod: sin(gait.phase * 4 * .pi) * 0.7)
        }

        private static func head(_ context: GraphicsContext, _ ink: NativeCountryInk, _ blue: Color, nod: Double) {
            let crown = 17.4 + nod
            for lean in [-2.6, -0.9, 0.9, 2.6] {
                context.middleEastLine(blue, 0.7, [(crown - 0.6, -31.6), (crown - 1 + lean, -36.4 + abs(lean) * 0.2)])
                context.disc(CGPoint(x: crown - 1 + lean, y: -36.8 + abs(lean) * 0.2), 0.85, ink.leaf)
            }
            context.middleEastMold([
                (
                    blue,
                    [
                        (8.4, -17), (12.6, -21), (13.6 + nod * 0.6, -27), (crown - 2.6, -31.4), (crown + 0.6, -32),
                        (crown + 2, -29.8), (crown - 0.2, -25), (16.6, -18), (13.6, -12),
                    ]
                ),
                (
                    ink.slope,
                    [
                        (12, -19), (14.4 + nod * 0.4, -23), (14.8 + nod * 0.6, -28), (crown - 1.8, -29),
                        (16 + nod * 0.3, -23), (14.6, -17),
                    ]
                ),
                (ink.pale, [(crown - 1, -31), (crown + 1.4, -30.8), (crown + 0.4, -29.2), (crown - 1.6, -29.4)]),
                (ink.ridge, [(crown + 1.4, -31), (crown + 4.6, -29.2), (crown + 1.4, -29)]),
            ])
            context.disc(CGPoint(x: crown + 0.2, y: -30.2), 0.6, ink.deep)
        }

        private static func leg(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ step: SIMD2<Double>, _ hip: SIMD2<Double>
        ) {
            let limb = NativeMiddleEastLimb(hip: hip, upper: 4.4, lower: 5.4, width: [3, 1.4, 1.1], hind: true)
            context.middleEastLimb(limb, step, ink.ridge, hoof: ink.ridge)
            let foot = limb.joints(step).foot
            context.middleEastLine(ink.ridge, 0.9, [(foot.x - 1.4, foot.y - 0.2), (foot.x + 2.8, foot.y - 0.2)])
        }
    }
#endif
