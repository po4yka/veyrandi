#if os(iOS)
    import SwiftUI

    enum NativeLebanonScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            let ridge = Path.polygon([
                (56, 140), (72, 108), (84, 94), (96, 80), (108, 68), (118, 59), (126, 52), (134, 54), (142, 49),
                (150, 44),
                (158, 41), (168, 34), (176, 39), (183, 42), (191, 38), (200, 36), (208, 43), (216, 47), (226, 44),
                (244, 50), (244, 140),
            ])
            context.middleEastInside(ridge, ink.stone) { inner in
                inner.middleEastMold([
                    (
                        ink.pale,
                        [
                            (96, 74), (112, 58), (126, 46), (150, 40), (168, 34), (200, 36), (240, 42), (240, 58),
                            (222, 62), (212, 56), (202, 64), (190, 57), (180, 66), (168, 58), (156, 68), (146, 62),
                            (134, 68), (122, 62), (108, 72),
                        ]
                    ),
                    (ink.slope, [(168, 60), (180, 72), (176, 90), (188, 110), (160, 118), (164, 92)]),
                    (ink.slope, [(124, 66), (134, 78), (128, 96), (138, 118), (108, 118), (118, 90)]),
                    (ink.slope, [(212, 60), (222, 74), (218, 92), (230, 116), (204, 116), (210, 90)]),
                ])
            }
            cliff(context, ink)
        }

        static let rocks: NativeCountryDrawing = { context, ink in
            let sea = ink.middleEastSand
            let arch = Path.middleEastSmooth([
                (108, 126), (108, 112), (105, 98), (107, 82), (105, 66), (108, 54), (114, 47.6), (126, 45), (142, 44.6),
                (155, 47), (161, 54), (160, 66), (164, 80), (163, 96), (168, 110), (171, 126), (140, 130),
            ]).subtracting(
                Path.middleEastSmooth([
                    (121, 128), (121.6, 112), (120, 100), (123, 90), (129, 85.6), (135, 90), (137, 100), (136, 112),
                    (139, 128),
                ]))
            stack(context, arch, sea, shadow: 146)
            let needle = Path.middleEastSmooth([
                (182, 126), (184, 108), (183, 92), (186, 78), (189, 66), (194, 60), (199, 66), (201, 80), (200, 94),
                (205, 108), (207, 126), (194, 130),
            ])
            stack(context, needle, sea, shadow: 195)
            for (center, base, wide) in [
                (116.0, 50.0, 14.0), (134.0, 47.6, 18.0), (151.0, 49.6, 12.0), (194.0, 63.0, 7.0),
            ] {
                context.middleEastClump([center, base], width: wide, height: wide * 0.36, ink.middleEastGreen)
            }
        }

        static let sea: NativeCountryDrawing = { context, ink in
            context.middleEastSea(top: 117, from: 14, ink)
            context.middleEastMold([
                (
                    ink.pale,
                    [(98, 120), (104, 116.4), (112, 118), (118, 115.4), (124, 118.6), (116, 121), (106, 121.4)]
                ),
                (
                    ink.pale,
                    [
                        (131, 119), (138, 115.6), (146, 117.6), (156, 115), (166, 117.4), (176, 116.6), (178, 119.6),
                        (160, 121.6), (144, 121),
                    ]
                ),
                (
                    ink.pale,
                    [(178, 119), (184, 115.8), (192, 117.6), (202, 115.4), (212, 118.6), (200, 121), (188, 121)]
                ),
            ])
            context.middleEastSwell(
                ink.slope,
                [
                    [52, 121, 14], [84, 124.6, 18], [120, 126, 20], [152, 125, 16], [186, 126.6, 18], [208, 123.4, 14],
                ])
            context.middleEastSwell(ink.pale, [[64, 126.6, 9], [106, 128, 10], [170, 127.6, 11]], height: 1.1)
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bob = sin(travel * 14) * 0.6, left = 14 + 42 * travel
            context.middleEastWake([left + 2, 127.4], travel: travel, ink)
            var place = context.middleEastPlaced(left, 127.6 + bob, scale: 1)
            place.rotate(by: .degrees(sin(travel * 14 + 1) * 1.2))
            canopy(place, ink)
            let hull = Path.middleEastSmooth([
                (0, -9), (10, -7), (22, -7.4), (32, -10), (37.6, -13.6), (36, -7), (31, -0.6), (18, 0.6), (5, 0),
                (1.4, -4),
            ])
            place.middleEastInside(hull, ink.accent) { inner in
                inner.middleEastMold([
                    (ink.deep, [(-2, -3), (16, -1.6), (32, -4), (40, -7), (40, 4), (-2, 4)]),
                    (
                        ink.pale,
                        [(-2, -10), (10, -8), (24, -8.4), (38, -14.6), (38, -12), (26, -6.6), (10, -5.8), (-2, -7)]
                    ),
                ])
            }
            place.middleEastLine(ink.roof, 1, [(2, -4.2), (14, -2.9), (26, -4), (35, -7.4)])
            place.middleEastLine(ink.deep, 1.1, [(-1.4, -12), (-0.6, -6), (-1.6, -1)])
            place.middleEastSwell(ink.pale, [[27, 0.8, 12]], height: 2.2)
        }

        private static func canopy(_ place: GraphicsContext, _ ink: NativeCountryInk) {
            for post in [5.0, 12.0, 19.0, 26.0] { place.middleEastBoxes(ink.deep, [[post, -18, 0.9, 11]]) }
            place.middleEastBoxes(ink.stone, [[6, -10.4, 20, 1.2]])
            place.middleEastPaint([
                (ink.roof, [(3, -18), (5, -20.4), (27, -20.4), (29.6, -18)]),
                (ink.pale, [(3, -18), (29.6, -18), (29, -16.4), (3.4, -16.4)]),
            ])
            for flap in stride(from: 4.6, to: 28, by: 4.6) {
                place.middleEastPaint([
                    (ink.roof, [(flap, -18), (flap + 2.3, -18), (flap + 2.3, -16.4), (flap, -16.4)])
                ])
            }
        }

        private static func stack(
            _ context: GraphicsContext, _ rock: Path, _ tone: NativeMiddleEastTone, shadow: Double
        ) {
            context.middleEastInside(rock, tone.base) { inner in
                inner.middleEastMold([
                    (tone.light, [(98, 40), (118, 40), (113, 58), (116, 74), (112, 92), (118, 130), (98, 130)]),
                    (tone.light, [(178, 56), (192, 54), (189, 76), (191, 96), (187, 130), (176, 130)]),
                    (
                        tone.shade,
                        [
                            (shadow, 40), (shadow + 5, 60), (shadow - 1, 78), (shadow + 4, 96), (shadow + 1, 130),
                            (shadow + 36, 130), (shadow + 30, 40),
                        ]
                    ),
                    (
                        tone.dark,
                        [
                            (shadow + 10, 40), (shadow + 12, 62), (shadow + 8, 80), (shadow + 13, 100),
                            (shadow + 12, 130),
                            (shadow + 36, 130), (shadow + 30, 40),
                        ]
                    ),
                ])
                for (level, start, reach) in [
                    (55.0, 100.0, 34.0), (59.0, 128.0, 90.0), (66.0, 104.0, 60.0), (73.0, 142.0, 70.0),
                    (78.0, 100.0, 40.0),
                    (83.0, 134.0, 80.0), (91.0, 100.0, 24.0), (93.0, 138.0, 74.0), (102.0, 100.0, 24.0),
                    (104.0, 136.0, 60.0),
                ] {
                    inner.middleEastMold([
                        (
                            tone.shade,
                            [
                                (start, level + 0.6), (start + reach * 0.3, level - 0.9),
                                (start + reach * 0.7, level + 0.4),
                                (start + reach, level - 0.4), (start + reach * 0.7, level + 1.6),
                                (start + reach * 0.3, level + 0.8),
                            ]
                        )
                    ])
                }
            }
        }

        private static func cliff(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let shore = Path.middleEastSmooth([
                (66, 138), (84, 112), (96, 104), (118, 101), (150, 100), (176, 96), (206, 95), (236, 96), (240, 138),
            ])
            context.middleEastInside(shore, ink.slope) { inner in
                inner.middleEastMold([
                    (
                        ink.middleEastGreen.shade,
                        [
                            (60, 116), (84, 106), (118, 96), (180, 90), (240, 90), (240, 99), (206, 100), (176, 101),
                            (150, 105), (118, 106), (96, 110),
                        ]
                    )
                ])
            }
            for (spot, tall) in [(96.0, 14.0), (174.0, 17.0), (214.0, 20.0)] {
                context.middleEastBoxes(
                    ink.ridge, [[spot - 0.6, 98 - tall * 0.6, 1.2, tall * 0.6 + (spot < 100 ? 10 : 4)]])
                context.middleEastClump([spot, 98 - tall * 0.5], width: tall, height: tall * 0.52, ink.middleEastGreen)
            }
        }
    }
#endif
