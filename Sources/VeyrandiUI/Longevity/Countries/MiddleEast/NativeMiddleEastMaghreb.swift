#if os(iOS)
    import SwiftUI

    enum NativeMoroccoScene {
        static let atlas: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.slope,
                    [
                        (36, 132), (62, 92), (78, 70), (88, 76), (108, 40), (118, 48), (134, 20), (146, 34), (162, 26),
                        (184, 50), (200, 42), (220, 58), (220, 132),
                    ]
                ),
                (
                    ink.pale,
                    [
                        (78, 70), (88, 76), (108, 40), (118, 48), (134, 20), (146, 34), (162, 26), (184, 50), (200, 42),
                        (220, 58), (220, 66), (204, 56), (190, 66), (176, 54), (164, 58), (152, 48), (140, 58),
                        (130, 46),
                        (118, 66), (108, 58), (94, 82), (84, 80), (74, 86), (70, 80),
                    ]
                ),
                (ink.mid, [(134, 20), (146, 34), (152, 48), (140, 58), (150, 80), (138, 110), (124, 84), (134, 52)]),
                (ink.stone, [(134, 20), (146, 34), (152, 48), (140, 58), (134, 50)]),
                (ink.stone, [(108, 40), (118, 48), (118, 66), (110, 60)]),
            ])
        }

        static let ksar: NativeCountryDrawing = { context, ink in
            let hill = ink.roof.mix(with: ink.deep, by: 0.25)
            context.middleEastMold([
                (hill, [(82, 140), (104, 108), (128, 84), (156, 62), (184, 56), (214, 66), (240, 84), (240, 140)])
            ])
            tower(context, ink, [168, 40, 15, 24])
            tower(context, ink, [146, 60, 14, 32])
            tower(context, ink, [186, 58, 18, 34])
            tower(context, ink, [122, 82, 16, 34])
            context.middleEastBoxes(ink.roof.mix(with: ink.pale, by: 0.3), [[136, 90, 34, 32], [196, 92, 24, 30]])
            context.middleEastBoxes(ink.roof, [[136, 90, 34, 1.6], [196, 92, 24, 1.6]])
            context.middleEastBoxes(ink.deep, [[142, 97, 1.8, 4], [150, 97, 1.8, 4]])
            tower(context, ink, [158, 74, 18, 48])
            tower(context, ink, [178, 84, 16, 38])
            tower(context, ink, [203, 68, 20, 54])
            tower(context, ink, [104, 98, 15, 24])
            context.fill(.middleEastArch([143, 107, 9, 15], rise: 5), with: .color(ink.deep))
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.leaf, [(74, 126), (88, 118), (220, 117), (220, 126)]),
                (ink.stone, [(34, 132), (52, 124), (120, 121), (220, 122), (220, 132)]),
                (ink.mid, [(150, 132), (166, 126), (220, 124), (220, 132)]),
            ])
            for (center, height, lean) in [(96.0, 26.0, -4.0), (200, 34, -4), (212, 24, 4)] {
                context.palm(center, base: 122, height: height, lean: lean, ink)
            }
            for (center, width) in [(134.0, 16.0), (154.0, 12.0), (186.0, 16.0)] {
                context.middleEastShrub(center, base: 122, width: width, ink.leaf)
            }
            context.ground(ink)
        }

        static func donkey(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAnimals.donkey(
                context.middleEastPlaced(32 + 64 * travel, 128.4), ink, stride: travel * 30)
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            let left = frame.x, top = frame.y, wide = frame.z, base = frame.y + frame.w, edge = left + wide * 0.62
            let light = ink.roof.mix(with: ink.pale, by: 0.35), shade = ink.roof.mix(with: ink.deep, by: 0.12)
            context.middleEastPaint([
                (light, [(left + 1, top), (edge, top), (edge, base), (left - 0.6, base)]),
                (shade, [(edge, top), (left + wide - 1, top), (left + wide + 0.6, base), (edge, base)]),
                (light, [(left + 0.6, top + 1), (left + 1.2, top - 4), (left + 3.4, top - 4), (left + 4, top + 1)]),
                (light, [(edge - 3, top + 1), (edge - 2.4, top - 4), (edge - 0.2, top - 4), (edge, top + 1)]),
                (
                    shade,
                    [
                        (left + wide - 3.6, top + 1), (left + wide - 3, top - 4), (left + wide - 1.2, top - 4),
                        (left + wide - 0.8, top + 1),
                    ]
                ),
            ])
            for index in 0..<3 {
                let place = left + 1.8 + Double(index) * (wide * 0.62 - 2.4) / 3
                context.middleEastPaint([
                    (
                        shade,
                        [(place, top + 5), (place + 1.4, top + 2.4), (place + 2.8, top + 5), (place + 1.4, top + 7.6)]
                    )
                ])
            }
            context.middleEastBoxes(shade, [[left + 0.6, top + 9.4, wide * 0.62 - 0.6, 1]])
            context.middleEastBoxes(
                ink.deep,
                [
                    [left + wide * 0.26, top + 13, 1.7, 4.4], [left + wide * 0.76, top + 13, 1.5, 4.4],
                ])
        }
    }

    enum NativeTunisiaScene {
        static let gulf: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 116, y: 40), radius: 16, ink)
            context.middleEastPaint([
                (
                    ink.slope,
                    [
                        (44, 116), (58, 98), (66, 90), (74, 84), (80, 89), (86, 91), (94, 82), (102, 88), (114, 98),
                        (130, 116),
                    ]
                ),
                (ink.stone, [(74, 84), (66, 90), (58, 98), (44, 116), (62, 116), (70, 100)]),
                (ink.stone, [(94, 82), (86, 91), (82, 116), (94, 116), (91, 96)]),
            ])
        }

        static let village: NativeCountryDrawing = { context, ink in
            let dark = ink.leaf.mix(with: ink.deep, by: 0.4)
            context.middleEastMold([
                (dark, [(104, 140), (116, 108), (132, 88), (156, 70), (186, 58), (236, 52), (240, 140)])
            ])
            context.cypress(217, base: 60, height: 32, ink)
            context.cypress(160, base: 74, height: 28, ink)
            for frame in [
                [178, 36, 26, 36], [202, 52, 24, 32], [160, 60, 24, 30], [138, 82, 24, 26], [184, 76, 30, 28],
            ] as [SIMD4<Double>] { house(context, ink, frame) }
            for (center, base, width) in [(191.0, 37.0, 17.0), (150, 83, 13)] {
                context.middleEastDome(
                    CGPoint(x: center, y: base), width: width, height: width * 0.66, ink.pale, ink.stone)
            }
            for (center, base) in [(163.0, 100.0), (206, 104), (186, 112), (131, 108)] {
                context.middleEastShrub(center, base: base, width: 15, ink.roof)
            }
            for (center, base, width) in [(174.0, 106.0, 26.0), (212, 112, 30), (138, 114, 28), (192, 118, 26)] {
                context.middleEastShrub(center, base: base, width: width, ink.leaf)
            }
        }

        static let bay: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([(ink.stone, [(96, 120), (104, 112), (220, 112), (220, 120)])])
            context.water(top: 115, from: 28, ink)
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.sail(&context, ink, CGPoint(x: 40 + 70 * travel, y: 127))
        }

        private static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            let left = frame.x, top = frame.y, edge = frame.z * 0.66
            context.middleEastBoxes(ink.pale, [[left, top, edge, frame.w]])
            context.middleEastBoxes(ink.stone, [[left + edge, top, frame.z - edge, frame.w]])
            context.middleEastBoxes(ink.haze, [[left - 0.6, top, edge + 0.6, 1.6]])
            context.fill(.middleEastArch([left + 2, top + frame.w - 14, 6, 14], rise: 4), with: .color(ink.slope))
            context.fill(.middleEastArch([left + 3, top + frame.w - 12.6, 4, 13], rise: 2.8), with: .color(ink.ridge))
            context.middleEastBoxes(
                ink.mid,
                [
                    [left + edge - 7.4, top + 6, 6, 8], [left + edge + frame.z * 0.1, top + 6, 3.4, 5],
                ])
            context.middleEastBoxes(
                ink.ridge,
                [
                    [left + edge - 8, top + 5, 7.2, 1.4], [left + edge - 8, top + 13.4, 7.2, 1.4],
                    [left + edge - 4.9, top + 6.4, 0.9, 7], [left + 3, top + 5, 2.6, 4],
                ])
        }
    }
#endif
