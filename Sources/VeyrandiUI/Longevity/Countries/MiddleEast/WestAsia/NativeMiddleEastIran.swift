#if os(iOS)
    import SwiftUI

    enum NativeIranScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            let hill = Path.middleEastSmooth([
                (40, 150), (66, 118), (82, 100), (100, 86), (122, 76), (142, 66), (160, 60), (182, 64), (204, 72),
                (234, 70), (250, 150),
            ])
            context.middleEastInside(hill, ink.stone) { inner in
                inner.middleEastPaint([
                    (ink.haze, [(40, 130), (80, 96), (122, 72), (160, 58), (150, 80), (120, 96), (104, 130)]),
                    (ink.slope, [(160, 58), (168, 78), (160, 96), (176, 126), (212, 126), (196, 92), (190, 66)]),
                    (ink.slope, [(206, 70), (212, 90), (206, 126), (244, 126), (244, 66)]),
                ])
            }
        }

        static let hall: NativeCountryDrawing = { context, ink in
            for (place, top) in [(112.0, 34.0), (153.0, 18.0), (176.0, 22.0)] {
                column(context, ink, [place, top], capital: true)
            }
            column(context, ink, [98, 76], capital: false)
            column(context, ink, [124, 60], capital: false)
            pier(context, ink, 134)
            pier(context, ink, 187)
            terrace(context, ink)
        }

        static let terrace: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            context.middleEastMold([
                (sand.shade, [(38, 138), (66, 124.6), (106, 121.6), (160, 121), (234, 119), (244, 138)]),
                (sand.base, [(10, 138), (42, 127.6), (84, 124.4), (140, 124), (200, 123), (244, 122), (244, 138)]),
                (sand.light, [(28, 134), (56, 127.4), (92, 125.4), (122, 125), (98, 128), (60, 130.6)]),
            ])
            drum(context, ink, [92, 126], size: 1)
            drum(context, ink, [208, 127], size: 1.2)
            for (place, size) in [(108.0, 10.0), (190.0, 12.0), (222.0, 12.0)] {
                context.middleEastClump([place, 130], width: size, height: size * 0.5, ink.middleEastGreen)
            }
            context.ground(ink)
        }

        static func cheetah(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastCheetah.gallop(
                context.middleEastPlaced(17 + 26 * travel, 129, scale: 0.86), ink,
                NativeMiddleEastGait(reach: 8.4, lift: 4, stance: 0.42, distance: 50, scale: 0.86, travel: travel))
        }

        private static func column(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>, capital: Bool
        ) {
            let tone = ink.middleEastSand, place = spot.x, top = spot.y + (capital ? 15 : 0)
            let shaft =
                capital
                ? Path.polygon([(place - 2.3, top), (place + 2.3, top), (place + 2.7, 98), (place - 2.7, 98)])
                : Path.polygon([
                    (place - 2.4, top + 2), (place - 0.6, top + 0.4), (place + 0.8, top + 3), (place + 2.4, top + 1),
                    (place + 2.7, 98), (place - 2.7, 98),
                ])
            context.middleEastInside(shaft, tone.light) { inner in
                inner.middleEastBoxes(tone.base, [[place - 1, top - 2, 1.1, 90]])
                inner.middleEastBoxes(tone.shade, [[place + 0.7, top - 2, 3, 90]])
                for level in stride(from: top + 13, to: 96, by: 17) {
                    inner.middleEastBoxes(tone.dark, [[place - 3, level, 6, 0.8]])
                }
            }
            context.middleEastPaint([
                (tone.base, [(place - 2.6, 97), (place + 2.6, 97), (place + 4.6, 103), (place - 4.6, 103)]),
                (tone.dark, [(place + 0.8, 97), (place + 2.6, 97), (place + 4.6, 103), (place + 1.8, 103)]),
                (tone.shade, [(place - 5, 102.4), (place + 5, 102.4), (place + 5, 104.4), (place - 5, 104.4)]),
            ])
            if capital { bulls(context, tone, spot) }
        }

        private static func bulls(_ context: GraphicsContext, _ tone: NativeMiddleEastTone, _ spot: SIMD2<Double>) {
            let place = spot.x
            context.middleEastPaint([
                (
                    tone.shade,
                    [
                        (place - 2.4, spot.y + 15), (place - 3.6, spot.y + 10.6), (place + 3.6, spot.y + 10.6),
                        (place + 2.4, spot.y + 15),
                    ]
                ),
                (
                    tone.base,
                    [
                        (place - 2.4, spot.y + 10.6), (place - 2.4, spot.y + 7), (place + 2.4, spot.y + 7),
                        (place + 2.4, spot.y + 10.6),
                    ]
                ),
            ])
            for side in [-1.0, 1] {
                context.middleEastMold([
                    (
                        side < 0 ? tone.light : tone.shade,
                        [
                            (place, spot.y + 7.6), (place, spot.y + 3.4), (place + side * 3.6, spot.y + 2.2),
                            (place + side * 5, spot.y - 0.6),
                            (place + side * 7.4, spot.y - 0.2), (place + side * 9.6, spot.y + 2),
                            (place + side * 9, spot.y + 3.4), (place + side * 7, spot.y + 3.4),
                            (place + side * 6.4, spot.y + 6), (place + side * 7.4, spot.y + 7.6),
                        ]
                    )
                ])
                context.middleEastLine(
                    tone.dark, 0.9, [(place + side * 5.4, spot.y - 0.2), (place + side * 6.6, spot.y - 2.6)])
            }
        }

        private static func pier(_ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double) {
            let tone = ink.middleEastSand
            context.middleEastPaint([
                (tone.shade, [(left, 48), (left + 27, 48), (left + 27, 105), (left, 105)]),
                (tone.dark, [(left + 27, 48), (left + 31, 50), (left + 31, 105), (left + 27, 105)]),
                (tone.base, [(left - 1.6, 44), (left + 28.6, 44), (left + 27, 48.4), (left, 48.4)]),
                (tone.light, [(left - 1.6, 43), (left + 28.6, 43), (left + 28.6, 44.4), (left - 1.6, 44.4)]),
                (tone.dark, [(left + 28.6, 43), (left + 32.4, 45.4), (left + 31, 50.4), (left + 27, 48.4)]),
            ])
            let place = context.middleEastPlaced(left - 1, 104)
            for (foot, color) in [(9.0, tone.base), (22.6, tone.base), (3.0, tone.light), (17.6, tone.light)] {
                place.middleEastPaint([
                    (
                        color,
                        [
                            (foot, -20), (foot + 4.4, -20), (foot + 3.4, -8), (foot + 3.8, 0), (foot - 0.6, 0),
                            (foot + 0.4, -8),
                        ]
                    )
                ])
            }
            place.middleEastMold([
                (
                    tone.light,
                    [
                        (2, -20), (1.4, -29), (6, -34), (14, -31), (23, -30), (27, -26), (26.4, -18), (16, -17.4),
                        (7, -16.4),
                    ]
                )
            ])
            let wing = Path.middleEastSmooth([
                (8, -25), (10, -33), (17, -41), (26.4, -49), (25.4, -39), (20, -30), (13, -24),
            ])
            place.middleEastInside(wing, tone.base) { inner in
                for step in 0..<5 {
                    let shift = Double(step) * 3.2
                    inner.middleEastLine(tone.dark, 0.9, [(8 + shift, -23), (12 + shift, -32), (22 + shift, -46)])
                }
            }
            place.middleEastPaint([
                (tone.light, [(1.6, -42), (9.4, -42), (9.8, -34), (7.8, -29), (2.6, -29), (0.8, -36)]),
                (tone.dark, [(1.2, -36), (5.8, -36), (5.4, -27.6), (1.8, -27.6)]),
                (tone.base, [(1.6, -48.6), (9.6, -48.6), (9.4, -42), (1.8, -42)]),
                (tone.dark, [(1.6, -46), (9.6, -46), (9.6, -44.9), (1.6, -44.9)]),
                (ink.ridge, [(2.4, -39.6), (4.8, -39.6), (4.8, -38.4), (2.4, -38.4)]),
            ])
        }

        private static func terrace(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let tone = ink.middleEastSand
            context.middleEastPaint([
                (tone.base, [(82, 126), (84, 104), (224, 104), (224, 126)]),
                (tone.light, [(83, 104), (224, 104), (224, 105.8), (83, 105.8)]),
                (tone.shade, [(82, 120), (224, 120), (224, 126), (82, 126)]),
            ])
            for left in stride(from: 87.0, to: 130, by: 8.4) {
                context.middleEastPaint([
                    (
                        tone.light,
                        [
                            (left, 104), (left, 101.8), (left + 1.4, 101.8), (left + 1.4, 99.6), (left + 2.8, 99.6),
                            (left + 2.8, 97.4), (left + 4.8, 97.4),
                            (left + 4.8, 99.6), (left + 6.2, 99.6), (left + 6.2, 101.8), (left + 7.6, 101.8),
                            (left + 7.6, 104),
                        ]
                    )
                ])
            }
            for (index, left) in stride(from: 90.0, to: 218, by: 7.6).enumerated() {
                if index.isMultiple(of: 3) {
                    context.disc(CGPoint(x: left + 1.6, y: 113), 2.3, tone.shade)
                    context.disc(CGPoint(x: left + 1.6, y: 113), 0.9, tone.light)
                } else {
                    context.middleEastPaint([
                        (tone.shade, [(left - 0.4, 117.6), (left + 1.6, 108), (left + 3.6, 117.6)])
                    ])
                }
            }
        }

        private static func drum(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>, size: Double
        ) {
            let tone = ink.middleEastSand, place = context.middleEastPlaced(spot.x, spot.y, scale: size)
            place.middleEastMold([
                (tone.shade, [(-6, 2), (-6.4, -3), (-3.6, -5), (4, -5), (6, -3), (6, 2)]),
                (tone.light, [(-6.4, -1.4), (-4, -4.8), (-1.6, -1.4), (-4, 2)]),
            ])
            place.disc(CGPoint(x: -4, y: -1.4), 0.9, tone.dark)
        }
    }
#endif
