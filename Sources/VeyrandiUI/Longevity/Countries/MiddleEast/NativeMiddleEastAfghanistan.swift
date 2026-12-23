#if os(iOS)
    import SwiftUI

    enum NativeAfghanistanScene {
        static let valley: NativeCountryDrawing = { context, ink in
            let far = Path.polygon([
                (52, 140), (70, 104), (82, 88), (92, 70), (103, 60), (112, 46), (122, 38), (132, 52), (142, 64),
                (154, 58),
                (166, 44), (178, 32), (190, 22), (200, 30), (212, 26), (224, 34), (224, 140),
            ])
            context.middleEastInside(far, ink.slope) { inner in
                inner.middleEastPaint([
                    (
                        ink.stone,
                        [
                            (122, 38), (112, 46), (103, 60), (92, 70), (70, 104), (50, 140), (92, 140), (104, 100),
                            (116, 76),
                        ]
                    ),
                    (
                        ink.stone,
                        [(190, 22), (178, 32), (166, 44), (154, 58), (140, 90), (160, 100), (176, 68), (186, 50)]
                    ),
                    (ink.mid, [(122, 38), (132, 52), (146, 70), (150, 96), (134, 110), (126, 78)]),
                    (ink.mid, [(212, 26), (226, 34), (226, 110), (204, 104), (210, 66)]),
                    (ink.pale, [(190, 22), (182, 29), (186, 36), (190, 32), (196, 38), (199, 30)]),
                    (ink.pale, [(122, 38), (115, 44), (119, 50), (122, 46), (127, 52), (128, 46)]),
                ])
            }
        }

        static let minaret: NativeCountryDrawing = { context, ink in
            let clay = ink.middleEastClay
            let near = Path.polygon([
                (70, 140), (88, 116), (104, 106), (122, 102), (140, 106), (156, 98), (172, 84), (184, 78), (196, 64),
                (210, 56),
                (224, 48), (224, 140),
            ])
            context.middleEastInside(near, ink.mid) { inner in
                inner.middleEastPaint([
                    (
                        ink.slope,
                        [
                            (224, 46), (210, 56), (196, 64), (184, 78), (172, 84), (156, 98), (168, 110), (186, 96),
                            (200, 78),
                        ]
                    ),
                    (ink.ridge, [(224, 74), (206, 90), (196, 108), (176, 120), (176, 140), (224, 140)]),
                    (ink.slope, [(70, 140), (88, 116), (104, 106), (122, 102), (112, 116), (98, 124), (90, 140)]),
                ])
            }
            shaft(context, ink, clay)
        }

        static let river: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            for (center, tall) in [(180.0, 34.0), (189.0, 44.0), (199.0, 38.0), (209.0, 50.0), (218.0, 42.0)] {
                context.middleEastFlame([center, 122], width: 10, height: tall, green)
            }
            context.middleEastPaint([
                (ink.stone, [(116, 119), (163, 119), (168, 126), (110, 126)]),
                (ink.pale, [(118, 117), (161, 117), (163, 119.4), (116, 119.4)]),
            ])
            for (left, top) in [(120.0, 121.0), (129.0, 123.6), (139.0, 121.0), (149.0, 123.6), (157.0, 121.0)] {
                context.middleEastBoxes(ink.slope, [[left, top, 5.6, 1.2]])
            }
            context.middleEastSea(top: 125, from: 18, ink)
            context.middleEastMold([
                (green.shade, [(166, 131), (178, 122), (196, 119), (226, 118), (232, 134)]),
                (green.base, [(186, 132), (200, 124), (226, 121.6), (232, 134)]),
                (ink.slope, [(68, 130), (72, 124.6), (80, 123.6), (86, 127), (88, 130)]),
                (ink.stone, [(72, 127), (75, 124.6), (80, 124.4), (80, 126.4)]),
                (ink.ridge, [(92, 131), (95, 126.6), (101, 127), (104, 131)]),
            ])
            context.middleEastSwell(
                ink.pale, [[56, 128, 10], [108, 128.4, 14], [134, 127.4, 12], [154, 129, 10]], height: 1.2)
            context.ground(ink)
        }

        static func kite(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sway = sin(travel * 9), center = SIMD2(62 + 26 * travel, 82 - 34 * travel + sway * 2)
            context.middleEastLine(
                ink.slope, 0.7,
                [
                    (6, 129), (24 + 8 * travel, 122 - 6 * travel), (center.x - 14, center.y + 22),
                    (center.x - 2, center.y + 2),
                ])
            for index in 0..<5 {
                let step = Double(index), drift = sin(travel * 18 - step * 1.1) * (1 + step * 0.7)
                let spot = SIMD2(center.x - 6 - step * 4.4, center.y + 13 + step * 3.4 + drift)
                context.middleEastPaint([
                    (
                        index.isMultiple(of: 2) ? ink.roof : ink.accent,
                        [
                            (spot.x, spot.y), (spot.x - 3, spot.y - 2.2), (spot.x - 2.6, spot.y + 1.6),
                            (spot.x, spot.y), (spot.x + 2.6, spot.y - 1.6), (spot.x + 3, spot.y + 2.2),
                        ]
                    )
                ])
            }
            var place = context
            place.translateBy(x: center.x, y: center.y)
            place.rotate(by: .degrees(24 + sway * 5))
            place.middleEastPaint([
                (ink.accent, [(0, -13), (0, 13), (-10.6, -1.6)]), (ink.roof, [(0, -13), (10.6, -1.6), (0, 13)]),
                (ink.pale, [(0, -13), (3.6, -9.2), (0, -5.4), (-3.6, -9.2)]),
                (ink.pale, [(0, 4.4), (3.8, 8.4), (0, 13), (-3.8, 8.4)]),
                (ink.leaf, [(-10.6, -1.6), (-6.6, -5.4), (-6, 2.6)]),
                (ink.leaf, [(10.6, -1.6), (6.6, -5.4), (6, 2.6)]),
            ])
            place.middleEastLine(ink.deep, 0.8, [(-10.6, -1.6), (0, -5), (10.6, -1.6)])
            place.middleEastBoxes(ink.deep, [[-0.4, -13, 0.8, 26]])
        }
    }

    extension NativeAfghanistanScene {
        private static func shaft(_ context: GraphicsContext, _ ink: NativeCountryInk, _ clay: NativeMiddleEastTone) {
            context.middleEastPaint([
                (clay.light, [(128, 118), (129.6, 107), (136.4, 107), (136.4, 118)]),
                (clay.base, [(136.4, 118), (136.4, 107), (145, 107), (145, 118)]),
                (clay.shade, [(145, 118), (145, 107), (150.4, 107), (152, 118)]),
                (clay.dark, [(128.8, 108.4), (128.8, 106.6), (151.2, 106.6), (151.2, 108.4)]),
            ])
            drum(context, [140, 58, 14.4, 49], taper: 1.8, clay)
            panels(context, ink, clay)
            let teal = ink.leaf.mix(with: ink.mid, by: 0.5)
            context.middleEastPaint([
                (teal, [(132.5, 66), (147.5, 66), (147.8, 70.4), (132.2, 70.4)]),
                (ink.pale, [(132.4, 67.4), (147.6, 67.4), (147.7, 68.6), (132.3, 68.6)]),
            ])
            gallery(context, [140, 55, 19], clay)
            drum(context, [140, 34, 9.6, 20], taper: 0.8, clay)
            context.middleEastPaint([
                (clay.dark, [(135, 40), (145, 40), (145.1, 41.6), (134.9, 41.6)]),
                (clay.light, [(134.8, 45.6), (145.2, 45.6), (145.3, 47), (134.7, 47)]),
            ])
            gallery(context, [140, 32.6, 12.4], clay)
            drum(context, [140, 21, 7, 11], taper: 0.4, clay)
            context.middleEastArches(ink.deep, [136.8, 22.6, 6.4, 8.4], count: 3, rise: 0.8)
            context.middleEastDome(CGPoint(x: 140, y: 21.4), width: 7.8, height: 6, clay.base, clay.shade)
            context.middleEastBoxes(ink.deep, [[138.2, 99, 3.6, 8]])
        }

        private static func panels(_ context: GraphicsContext, _ ink: NativeCountryInk, _ clay: NativeMiddleEastTone) {
            for row in 0..<4 {
                let top = 73 + Double(row) * 8
                for (left, width, color) in [
                    (132.2, 3.0, clay.base), (136.8, 6.0, clay.light), (144.2, 3.2, clay.dark),
                ] {
                    context.middleEastPaint([
                        (
                            color,
                            [
                                (left + width / 2, top), (left + width, top + 3.4), (left + width / 2, top + 6.8),
                                (left, top + 3.4),
                            ]
                        ),
                        (
                            clay.shade,
                            [
                                (left + width / 2, top + 2), (left + width * 0.72, top + 3.4),
                                (left + width / 2, top + 4.8), (left + width * 0.28, top + 3.4),
                            ]
                        ),
                    ])
                }
            }
        }

        private static func gallery(_ context: GraphicsContext, _ spot: SIMD3<Double>, _ clay: NativeMiddleEastTone) {
            let half = spot.z / 2
            context.middleEastPaint([
                (
                    clay.dark,
                    [
                        (spot.x - half * 0.76, spot.y + 5), (spot.x - half, spot.y), (spot.x + half, spot.y),
                        (spot.x + half * 0.76, spot.y + 5),
                    ]
                ),
                (
                    clay.light,
                    [
                        (spot.x - half, spot.y - 2), (spot.x + half * 0.2, spot.y - 2), (spot.x + half * 0.2, spot.y),
                        (spot.x - half, spot.y),
                    ]
                ),
                (
                    clay.shade,
                    [
                        (spot.x + half * 0.2, spot.y - 2), (spot.x + half, spot.y - 2), (spot.x + half, spot.y),
                        (spot.x + half * 0.2, spot.y),
                    ]
                ),
            ])
            for index in 0..<4 {
                let left = spot.x - half * 0.8 + half * 0.42 * Double(index)
                context.middleEastPaint([
                    (
                        clay.base,
                        [(left, spot.y + 0.4), (left + half * 0.24, spot.y + 0.4), (left + half * 0.12, spot.y + 3.6)]
                    )
                ])
            }
        }

        private static func drum(
            _ context: GraphicsContext, _ frame: SIMD4<Double>, taper: Double, _ clay: NativeMiddleEastTone
        ) {
            let half = frame.z / 2, bottom = frame.y + frame.w
            let body = Path.polygon([
                (frame.x - half, frame.y), (frame.x + half, frame.y), (frame.x + half + taper, bottom),
                (frame.x - half - taper, bottom),
            ])
            context.middleEastInside(body, clay.base) { inner in
                inner.middleEastBoxes(clay.light, [[frame.x - half - taper, frame.y, half * 0.6 + taper, frame.w]])
                inner.middleEastBoxes(clay.shade, [[frame.x + half * 0.4, frame.y, half + taper, frame.w]])
            }
        }
    }
#endif
