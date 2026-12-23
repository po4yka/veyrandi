#if os(iOS)
    import SwiftUI

    enum NativeJordanScene {
        private static let center = 162.0

        static let cliff: NativeCountryDrawing = { context, ink in
            let clay = ink.middleEastClay
            let rock = Path.middleEastSmooth([
                (82, 138), (88, 118), (92, 100), (90, 84), (98, 66), (100, 48), (110, 34), (118, 22), (132, 14),
                (150, 8), (172, 9), (190, 5), (212, 8), (240, 6), (244, 138),
            ])
            context.middleEastInside(rock, clay.shade) { inner in
                for (index, start) in stride(from: 88.0, to: 226, by: 7).enumerated() {
                    let color = [clay.base, clay.dark, clay.shade, ink.middleEastSand.shade, clay.dark][index % 5]
                    inner.middleEastLine(
                        color, [2.6, 1.2, 0, 1.8, 1][index % 5],
                        [
                            (start + 14, 0), (start + 5, 26), (start + 9, 52), (start - 1, 78), (start + 4, 104),
                            (start - 4, 138),
                        ])
                }
                inner.middleEastMold([
                    (
                        clay.base,
                        [
                            (80, 138), (88, 100), (96, 66), (108, 34), (124, 14), (116, 44), (110, 70), (106, 98),
                            (104, 138),
                        ]
                    )
                ])
                inner.middleEastPaint([
                    (
                        clay.dark,
                        [(124, 122), (126, 40), (132, 22), (146, 13), (178, 13), (192, 22), (198, 40), (200, 122)]
                    )
                ])
            }
        }

        static let treasury: NativeCountryDrawing = { context, ink in
            lower(context, ink)
            upper(context, ink)
        }

        static let sand: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, clay = ink.middleEastClay
            context.middleEastPaint([
                (clay.base, [(130, 117), (194, 117), (197, 121), (127, 121)]),
                (clay.light, [(130, 116.4), (194, 116.4), (194, 117.8), (130, 117.8)]),
            ])
            context.middleEastMold([
                (sand.shade, [(30, 138), (62, 124), (98, 120), (134, 121), (166, 120), (234, 118), (244, 138)]),
                (sand.base, [(6, 138), (38, 127), (84, 123.4), (130, 124.4), (180, 123), (244, 122), (244, 138)]),
                (sand.light, [(26, 134), (52, 126.6), (86, 124.4), (118, 125.4), (94, 128), (58, 130.4)]),
            ])
            for (spot, width, height) in [
                (SIMD2(212.0, 126.0), 22.0, 15.0), (SIMD2(119.0, 124.0), 15.0, 8.0), (SIMD2(198.0, 127.0), 13.0, 7.0),
            ] {
                context.middleEastPaint([
                    (
                        clay.base,
                        [
                            (spot.x - width / 2, spot.y), (spot.x - width * 0.36, spot.y - height * 0.7),
                            (spot.x - width * 0.06, spot.y - height), (spot.x + width * 0.1, spot.y),
                        ]
                    ),
                    (
                        clay.dark,
                        [
                            (spot.x - width * 0.06, spot.y - height), (spot.x + width * 0.34, spot.y - height * 0.72),
                            (spot.x + width / 2, spot.y), (spot.x + width * 0.06, spot.y),
                        ]
                    ),
                ])
            }
            for (place, size) in [(134.0, 9.0), (186.0, 10.0), (216.0, 10.0)] {
                context.middleEastClump([place, 130], width: size, height: size * 0.6, ink.middleEastGreen)
            }
            context.ground(ink)
        }

        static func camel(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastCamel.walk(
                context.middleEastPlaced(4 + 34 * travel, 128.6, scale: 0.98), ink,
                NativeMiddleEastGait(reach: 5.6, lift: 2.8, distance: 34, scale: 0.98, travel: travel))
        }
    }

    extension NativeJordanScene {
        private static func column(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ place: Double, _ level: SIMD2<Double>, half: Double
        ) {
            let clay = ink.middleEastClay
            context.middleEastBoxes(clay.light, [[place - half, level.x, half * 1.2, level.y - level.x]])
            context.middleEastBoxes(clay.base, [[place + half * 0.2, level.x, half * 0.8, level.y - level.x]])
            context.middleEastPaint([
                (
                    clay.light,
                    [
                        (place - half * 1.6, level.x), (place + half * 1.6, level.x), (place + half, level.x + 3.4),
                        (place - half, level.x + 3.4),
                    ]
                ),
                (
                    clay.shade,
                    [
                        (place + half * 0.4, level.x + 0.8), (place + half * 1.6, level.x + 0.8),
                        (place + half, level.x + 3.4), (place + half * 0.4, level.x + 3.4),
                    ]
                ),
                (
                    clay.light,
                    [
                        (place - half * 1.5, level.y - 1.6), (place + half * 1.5, level.y - 1.6),
                        (place + half * 1.5, level.y), (place - half * 1.5, level.y),
                    ]
                ),
            ])
        }

        private static func lower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let clay = ink.middleEastClay
            context.middleEastBoxes(clay.base, [[center - 31, 76, 62, 42]])
            context.middleEastBoxes(clay.shade, [[center - 19, 80, 38, 38], [center + 22.6, 80, 5, 38]])
            context.middleEastBoxes(
                clay.dark, [[center - 9, 80, 18, 38], [center - 16.6, 88, 4.6, 20], [center + 12, 88, 4.6, 20]])
            context.middleEastBoxes(clay.base, [[center - 6.4, 86, 12.8, 32]])
            context.middleEastBoxes(ink.deep, [[center - 4.4, 89, 8.8, 29]])
            context.middleEastPaint([
                (clay.light, [(center - 7.4, 86.4), (center + 7.4, 86.4), (center + 6, 84), (center - 6, 84)])
            ])
            for side in [-1.0, 1] {
                context.middleEastMold([
                    (
                        clay.shade,
                        [
                            (center + side * 26 - 2, 106), (center + side * 26 - 1.6, 94), (center + side * 26, 89),
                            (center + side * 26 + 1.8, 95), (center + side * 26 + 2, 106),
                        ]
                    )
                ])
                for place in [11.0, 20, 30] { column(context, ink, center + side * place, [80, 118], half: 1.9) }
            }
            context.middleEastBoxes(clay.light, [[center - 33.4, 75.4, 66.8, 1.8]])
            context.middleEastBoxes(clay.base, [[center - 32.4, 77.2, 64.8, 3]])
            context.middleEastBoxes(clay.dark, [[center - 32.4, 80, 64.8, 0.9]])
            for left in stride(from: center - 30, to: center + 30, by: 5) {
                context.disc(CGPoint(x: left + 2, y: 78.7), 0.85, clay.shade)
            }
            context.middleEastPaint([
                (clay.light, [(center - 23, 75.6), (center, 66), (center + 23, 75.6)]),
                (clay.shade, [(center - 16.6, 74.4), (center, 67.8), (center + 16.6, 74.4)]),
            ])
            context.middleEastMold([
                (
                    clay.light,
                    [
                        (center - 5, 74), (center - 2, 71.4), (center, 69.4), (center + 2, 71.4), (center + 5, 74),
                        (center, 73),
                    ]
                )
            ])
        }

        private static func upper(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let clay = ink.middleEastClay
            for side in [-1.0, 1] {
                let wall = center + side * 22.4
                context.middleEastBoxes(side < 0 ? clay.base : clay.shade, [[wall - 8.4, 42, 16.8, 25]])
                context.middleEastBoxes(clay.dark, [[wall - 3, 47, 6, 18]])
                context.middleEastMold([
                    (clay.base, [(wall - 1.8, 64), (wall - 1.4, 54), (wall, 49), (wall + 1.6, 54), (wall + 1.8, 64)])
                ])
                for place in [-6.4, 6.4] { column(context, ink, wall + place, [42, 67], half: 1.7) }
                context.middleEastBoxes(clay.light, [[wall - 10, 38.4, 20, 1.6], [wall - 10, 66, 20, 1.4]])
                context.middleEastBoxes(clay.base, [[wall - 9.2, 40, 18.4, 2.4]])
                context.middleEastPaint([
                    (clay.light, [(wall + side * 10, 38.6), (wall - side * 9, 38.6), (wall - side * 9, 28)]),
                    (clay.shade, [(wall + side * 4, 37.4), (wall - side * 7.4, 37.4), (wall - side * 7.4, 31.4)]),
                ])
            }
            tholos(context, ink)
        }

        private static func tholos(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let clay = ink.middleEastClay
            context.middleEastRound(
                [center, 43, 18, 24], flare: 0,
                NativeMiddleEastTone(light: clay.base, base: clay.shade, shade: clay.dark, dark: clay.dark))
            context.middleEastMold([
                (
                    clay.light,
                    [(center - 2.6, 65), (center - 2.2, 54), (center, 47), (center + 2.4, 54), (center + 2.6, 65)]
                )
            ])
            for place in [-8.4, -4.6, 4.6, 8.4] { column(context, ink, center + place, [42, 67], half: 1.4) }
            context.middleEastBoxes(clay.light, [[center - 11.6, 37.6, 23.2, 1.7], [center - 11.4, 66, 22.8, 1.4]])
            context.middleEastBoxes(clay.base, [[center - 10.8, 39.3, 21.6, 3]])
            let cone = Path { path in
                path.move(to: CGPoint(x: center - 10.6, y: 37.8))
                path.addQuadCurve(to: CGPoint(x: center - 1.8, y: 24.4), control: CGPoint(x: center - 5, y: 33))
                path.addLine(to: CGPoint(x: center + 1.8, y: 24.4))
                path.addQuadCurve(to: CGPoint(x: center + 10.6, y: 37.8), control: CGPoint(x: center + 5, y: 33))
                path.closeSubpath()
            }
            context.middleEastInside(cone, clay.light) { inner in
                inner.middleEastPaint([
                    (clay.shade, [(center + 0.6, 20), (center + 14, 20), (center + 14, 40), (center + 3.4, 40)])
                ])
            }
            context.middleEastPaint([
                (clay.light, [(center - 3.4, 24.6), (center - 2, 22), (center + 2, 22), (center + 3.4, 24.6)])
            ])
            context.middleEastMold([
                (
                    clay.light,
                    [
                        (center - 1.4, 22.4), (center - 3.6, 18.6), (center - 3, 15.8), (center, 14.8),
                        (center + 3, 15.8), (center + 3.6, 18.6), (center + 1.4, 22.4),
                    ]
                ),
                (
                    clay.shade,
                    [
                        (center + 0.8, 22.2), (center + 1.8, 18), (center + 1, 15), (center + 3, 15.8),
                        (center + 3.6, 18.6), (center + 1.4, 22.4),
                    ]
                ),
            ])
            context.middleEastBoxes(clay.light, [[center - 1.2, 12.4, 2.4, 2.8]])
        }
    }
#endif
