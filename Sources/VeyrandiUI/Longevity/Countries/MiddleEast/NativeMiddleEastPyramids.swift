#if os(iOS)
    import SwiftUI

    enum NativeEgyptScene {
        static let pyramids: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 78, y: 44), radius: 14, ink)
            for (apex, reach, base) in [
                (CGPoint(x: 178, y: 14), 68.0, 112.0), (CGPoint(x: 126, y: 32), 56, 112),
                (CGPoint(x: 80, y: 76), 25, 112),
            ] {
                let edge = apex.x + reach * 0.3, drop = base - apex.y
                context.middleEastPaint([
                    (ink.slope, [(apex.x, apex.y), (edge, base), (apex.x - reach, base)]),
                    (ink.mid, [(apex.x, apex.y), (apex.x + reach, base), (edge, base)]),
                ])
                for share in [0.42, 0.58, 0.74, 0.88] {
                    let level = apex.y + drop * share
                    context.middleEastPaint([
                        (
                            ink.stone,
                            [
                                (apex.x - reach * share * 0.9, level), (apex.x + reach * share * 0.16, level),
                                (apex.x + reach * share * 0.16, level + 0.9),
                                (apex.x - reach * share * 0.9, level + 0.9),
                            ]
                        )
                    ])
                }
            }
            context.middleEastPaint([
                (ink.pale, [(126, 32), (132, 60), (128, 56), (124, 61), (119, 55), (114, 59), (108.6, 55.8)]),
                (ink.stone, [(126, 32), (143.4, 55.8), (139, 60), (136, 56), (132, 60)]),
            ])
        }

        static let sphinx: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.haze, [(20, 136), (52, 112), (96, 104), (150, 107), (200, 103), (236, 105), (240, 136)])
            ])
            context.middleEastPaint([
                (ink.stone, [(166, 114), (166, 97), (174, 94), (194, 94), (202, 98), (206, 114)]),
                (ink.slope, [(166, 106), (190, 106), (196, 114), (166, 114)]),
                (ink.stone, [(136, 114), (136, 110), (139, 107.6), (164, 107), (172, 114)]),
                (ink.slope, [(136, 114), (136, 112), (168, 111), (170, 114)]),
                (ink.stone, [(154, 109), (155, 94), (172, 92), (174, 109)]),
                (
                    ink.pale,
                    [(152, 80), (151.4, 86), (149.4, 89), (151.4, 90), (151.6, 94), (155, 96.4), (162, 95), (162, 80)]
                ),
                (
                    ink.haze,
                    [(151.6, 81), (154, 76.6), (164, 75.6), (170, 80), (175, 100), (164, 101), (160, 92), (158, 83)]
                ),
                (ink.ridge, [(151.2, 82), (158, 83), (158.4, 84.6), (151.2, 83.6)]),
            ])
            context.middleEastMold([
                (ink.slope, [(188, 114), (188, 104), (195, 98), (203, 101), (208, 109), (208, 114), (198, 117)])
            ])
            context.middleEastBoxes(ink.ridge, [[152.4, 86, 3, 1.2], [151.8, 92, 3, 0.8]])
            for stripe in 0..<4 {
                let drop = Double(stripe) * 3.8
                context.middleEastPaint([
                    (
                        ink.ridge,
                        [
                            (160.4 + drop * 0.2, 86 + drop), (170 + drop * 0.24, 84.8 + drop),
                            (170.3 + drop * 0.24, 86 + drop),
                            (160.6 + drop * 0.2, 87.2 + drop),
                        ]
                    )
                ])
            }
        }

        static let nile: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.leaf, [(40, 124), (54, 113), (220, 113), (220, 124)]),
                (ink.leaf.mix(with: ink.deep, by: 0.4), [(34, 128), (48, 117), (220, 117), (220, 128)]),
            ])
            for (center, height, lean) in [(94.0, 31.0, -4.0), (104, 22, 4), (207, 42, 4), (217, 30, 3)] {
                context.palm(center, base: 116, height: height, lean: lean, ink)
            }
            context.water(top: 119, from: 26, ink)
            context.ground(ink)
        }

        static func felucca(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.middleEastPlaced(36 + 84 * travel, 127)
            boat.middleEastLine(ink.deep, 1.3, [(18, -5), (19.6, -28)])
            boat.middleEastSail(ink.pale, CGPoint(x: 33, y: -11), CGPoint(x: 14, y: -52), CGPoint(x: 5, y: -10))
            boat.middleEastSail(ink.stone, CGPoint(x: 33, y: -11), CGPoint(x: 23, y: -32.6), CGPoint(x: 23, y: -9.6))
            boat.middleEastLine(ink.deep, 1.1, [(34, -8.6), (13.4, -53.6)])
            boat.middleEastHull(ink.accent, [0, -7, 41, -9], dip: -3.6, keel: 0, inset: [5, 9])
            boat.middleEastHull(ink.roof, [3, -3, 34.4, -3], dip: -3, keel: 0, inset: [2, 2.2])
        }
    }

    enum NativeSudanScene {
        static let horizon: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 78, y: 52), radius: 17, ink)
            context.middleEastPaint([
                (ink.haze, [(34, 132), (58, 108), (96, 100), (220, 92), (220, 132)])
            ])
            pyramid(context, ink, [164, 62, 34, 46], ruined: true, far: true)
            pyramid(context, ink, [120, 70, 26, 36], ruined: false, far: true)
            pyramid(context, ink, [92, 82, 18, 24], ruined: true, far: true)
        }

        static let pyramids: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.stone, [(24, 140), (60, 116), (104, 106), (150, 110), (196, 105), (236, 108), (240, 140)])
            ])
            pyramid(context, ink, [102, 60, 42, 58], ruined: true, far: false)
            pyramid(context, ink, [160, 20, 62, 96], ruined: false, far: false)
        }

        static let dunes: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.slope, [(16, 138), (50, 123), (90, 116), (130, 119), (176, 114), (232, 117), (240, 140)]),
                (ink.mid, [(120, 140), (160, 127), (200, 121), (234, 122), (240, 140)]),
            ])
            context.ground(ink)
        }

        static func caravan(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, load) in [ink.roof, ink.ridge, ink.leaf].enumerated() {
                NativeMiddleEastAnimals.camel(
                    context.middleEastPlaced(18 + Double(index) * 30 + 48 * travel, 128.6, scale: 0.64), ink,
                    stride: travel * 24 + Double(index) * 0.8, load: load)
            }
        }

        private static func pyramid(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>, ruined: Bool, far: Bool
        ) {
            let light = far ? ink.stone : ink.roof.mix(with: ink.pale, by: 0.35)
            let shade = far ? ink.slope : ink.roof.mix(with: ink.deep, by: 0.15)
            let courses = far ? 7 : 14, step = frame.w / Double(courses), middle = frame.x + frame.z * 0.5
            for course in 0..<courses {
                let half = frame.z * (0.09 + 0.41 * Double(course + 1) / Double(courses))
                let top = frame.y + step * Double(course), lift = ruined && course == 0 ? step * 0.4 : 0
                context.middleEastBoxes(light, [[middle - half, top + lift, half * 1.36, step + 0.3 - lift]])
                context.middleEastBoxes(shade, [[middle + half * 0.36, top, half * 0.64, step + 0.3]])
            }
            guard !far else { return }
            let base = frame.y + frame.w, wide = frame.z * 0.42, left = middle - wide * 0.72, top = base - wide * 0.72
            context.middleEastPaint([
                (ink.pale, [(left, base), (left + 1.4, top), (left + wide * 0.4, top), (left + wide * 0.4, base)]),
                (
                    ink.stone,
                    [
                        (left + wide * 0.6, base), (left + wide * 0.6, top), (left + wide - 1.4, top),
                        (left + wide, base),
                    ]
                ),
                (
                    ink.pale,
                    [
                        (left + wide * 0.4, base), (left + wide * 0.4, top + 4), (left + wide * 0.6, top + 4),
                        (left + wide * 0.6, base),
                    ]
                ),
            ])
            context.middleEastBoxes(ink.deep, [[left + wide * 0.4, top + 7, wide * 0.2, base - top - 7]])
            context.middleEastBoxes(
                ink.ridge,
                [
                    [left + 0.8, top, wide * 0.4 - 0.8, 1.2], [left + wide * 0.6, top, wide * 0.4 - 0.8, 1.2],
                ])
        }
    }
#endif
