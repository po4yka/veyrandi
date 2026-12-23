#if os(iOS)
    import SwiftUI

    enum NativeKyrgyzstanScene {
        static let range: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (22, 132), (54, 88), (68, 78), (82, 54), (92, 60), (110, 28), (122, 40), (134, 30), (146, 44),
                    (166, 12), (180, 28), (190, 22), (206, 44), (220, 36), (220, 132),
                ])
            brush.shape(
                ink.pale,
                [
                    (54, 88), (68, 78), (82, 54), (92, 60), (110, 28), (122, 40), (134, 30), (146, 44), (166, 12),
                    (180, 28), (190, 22), (206, 44), (220, 36), (220, 58), (208, 60), (198, 50), (188, 62), (176, 46),
                    (166, 64), (154, 52), (144, 66), (134, 50), (122, 62), (110, 50), (98, 72), (88, 68), (76, 84),
                    (68, 82),
                ])
            brush.shape(
                ink.pale.mix(with: ink.mid, by: 0.25),
                [
                    (166, 12), (180, 28), (190, 22), (206, 44), (220, 36), (220, 58), (208, 60), (198, 50), (188, 62),
                    (176, 46), (170, 57), (162, 40),
                ])
            brush.shape(
                ink.pale.mix(with: ink.mid, by: 0.25),
                [(110, 28), (122, 40), (134, 50), (122, 62), (114, 53), (108, 42)])
        }

        static let pasture: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.ridge, [(26, 131), (60, 106), (98, 92), (130, 98), (176, 86), (220, 78)])
            for index in 0..<9 {
                context.conifer(
                    138 + Double(index) * 10, base: 102 - Double(index) * 1.4, height: 20 + Double(index % 3) * 6, ink)
            }
            brush.shape(ink.mid, [(40, 122), (58, 107), (220, 107), (220, 122)])
            for (left, top) in [(74.0, 110.0), (104.0, 112.0), (92.0, 109.0)] {
                brush.box(ink.pale, left, top, 14, 0.9)
            }
            brush.land(ink.leaf, [(14, 131), (50, 119), (100, 116), (150, 111), (220, 108)])
        }

        static let yurts: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            yurt(brush.moved(136, 118, scale: 0.72))
            yurt(brush.moved(184, 126, scale: 1.14))
            context.ground(ink)
        }

        private static func yurt(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink
            brush.shape(ink.pale, [(-25, 0), (-26, -18), (-9, -35), (9, -35), (26, -18), (25, 0)])
            brush.shape(ink.stone, [(8, 0), (9, -18), (4, -35), (9, -35), (26, -18), (25, 0)])
            brush.blob(ink.ridge, [(-9, -34), (-7, -39), (0, -41), (7, -39), (9, -34), (0, -33.4)])
            for side in [-17.0, -9.0, 9.0, 17.0] {
                brush.line(ink.roof, 1.1, [(side * 0.46, -34), (side, -18)])
            }
            brush.box(ink.roof, -26, -19, 52, 5)
            for index in 0..<9 {
                let left = -24.4 + Double(index) * 5.6
                brush.shape(ink.pale, [(left, -16.5), (left + 2, -18.4), (left + 4, -16.5), (left + 2, -14.6)])
            }
            for top in [-9.6, -4.4] { brush.box(ink.mid, -25, top, 50, 0.9) }
            brush.box(ink.roof, -7, -18, 14, 18)
            brush.box(ink.accent, -5.2, -16.4, 10.4, 16.4)
            for top in [-13.6, -8.2, -2.8] {
                brush.shape(ink.pale, [(-3, top), (0, top - 2.2), (3, top), (0, top + 2.2)])
            }
        }

        static func horses(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink)
            for (index, place) in [(-14.0, -4.0, 0.7), (35.0, -6.0, 0.7), (9.0, 0.0, 0.92)].enumerated() {
                let phase = travel * 34 + Double(index) * 1.7
                let coat = [ink.ridge, ink.pale, ink.accent][index]
                brush.moved(32 + 34 * travel + place.0, 128.4 + place.1 - abs(sin(phase * 0.5)) * 1.6, scale: place.2)
                    .horse(coat, index == 1 ? ink.stone : ink.deep, phase: phase, reach: 5)
            }
        }
    }

    enum NativeKazakhstanScene {
        static let range: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (36, 132), (70, 84), (84, 74), (98, 54), (108, 60), (122, 40), (136, 52), (152, 34), (170, 48),
                    (186, 38), (204, 52), (220, 46), (220, 132),
                ])
            brush.shape(
                ink.pale,
                [
                    (90, 65), (98, 54), (108, 60), (122, 40), (136, 52), (152, 34), (170, 48), (186, 38), (204, 52),
                    (220, 46), (220, 56), (206, 62), (194, 52), (182, 60), (170, 56), (154, 48), (142, 62), (132, 56),
                    (122, 56), (110, 68), (100, 62),
                ])
            brush.shape(
                ink.roof.mix(with: ink.pale, by: 0.45),
                [(28, 132), (44, 116), (62, 104), (90, 96), (220, 92), (220, 132)])
        }

        static let canyon: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            tower(brush, left: 96, top: 72, width: 22)
            tower(brush, left: 126, top: 58, width: 22)
            tower(brush, left: 76, top: 90, width: 17)
            tower(brush, left: 146, top: 40, width: 26)
            tower(brush, left: 186, top: 24, width: 38)
            tower(brush, left: 168, top: 52, width: 24)
            brush.shape(
                ink.roof,
                [
                    (34, 132), (52, 118), (72, 113), (90, 116), (112, 112), (140, 116), (166, 110), (196, 112),
                    (220, 106),
                    (220, 132),
                ])
            brush.shape(brush.shade(ink.roof), [(112, 112), (140, 116), (132, 126), (118, 122), (104, 132), (96, 124)])
            brush.shape(brush.shade(ink.roof), [(196, 112), (220, 106), (220, 128), (190, 130), (180, 122)])
        }

        private static func tower(_ brush: NativeEasternEuropeBrush, left: Double, top: Double, width: Double) {
            let red = brush.ink.roof, light = red.mix(with: brush.ink.pale, by: 0.4), base = 124.0
            let outline: [(Double, Double)] = [
                (0.0, 0.5), (0.05, 0.42), (0.0, 0.34), (0.12, 0.26), (0.06, 0.18), (0.16, 0.1), (0.14, 0.03),
                (0.3, 0.0),
                (0.46, 0.04), (0.62, 0.01), (0.8, 0.05), (0.84, 0.14), (0.96, 0.2), (0.9, 0.28), (1.02, 0.36),
                (0.98, 0.46), (1.1, 0.6), (1.14, 1.0), (-0.14, 1.0), (-0.08, 0.62),
            ]
            let points = outline.map { (left + $0.0 * width, top + $0.1 * (base - top)) }
            brush.shape(red, points)
            brush.shape(
                brush.shade(red),
                [
                    (0.62, 0.01), (0.8, 0.05), (0.84, 0.14), (0.96, 0.2), (0.9, 0.28), (1.02, 0.36), (0.98, 0.46),
                    (1.1, 0.6),
                    (1.14, 1.0), (0.6, 1.0), (0.66, 0.7), (0.54, 0.5), (0.64, 0.3), (0.56, 0.14),
                ].map { (left + $0.0 * width, top + $0.1 * (base - top)) })
            for (part, start, reach) in [
                (0.12, 0.17, 0.46), (0.24, 0.12, 0.54), (0.36, 0.05, 0.56), (0.5, 0.0, 0.5), (0.64, -0.06, 0.62),
                (0.78, -0.08, 0.66),
            ] {
                let height = top + part * (base - top)
                brush.shape(
                    light,
                    [
                        (left + start * width, height), (left + reach * width, height + 1),
                        (left + reach * width, height + 2.6),
                        (left + start * width, height + 2.2),
                    ])
            }
        }

        static let river: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.blob(
                ink.mid,
                [
                    (50, 131), (74, 122), (110, 124), (140, 119), (180, 122), (230, 117), (230, 126), (180, 129),
                    (130, 131), (90, 131),
                ])
            for (left, top) in [(92.0, 125.0), (136.0, 124.0), (182.0, 124.0)] {
                brush.box(ink.pale, left, top, 14, 0.9)
            }
            for (center, base, height) in [
                (60.0, 128.0, 16.0), (70.0, 126.0, 21.0), (122.0, 121.0, 18.0), (132.0, 121.0, 24.0),
                (168.0, 122.0, 20.0),
                (208.0, 121.0, 28.0), (217.0, 121.0, 22.0),
            ] { context.tree(center, base: base, height: height, ink) }
            context.ground(ink)
        }

        static func eagle(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink)
                .moved(56 + 44 * travel, 70 - 44 * travel + 2 * sin(travel * 9))
            let lift = 2.4 * sin(travel * 14)
            for side in [-1.0, 1.0] {
                brush.shape(
                    side < 0 ? ink.ridge : ink.deep,
                    [
                        (0, -3), (side * 8, -7 - lift), (side * 18, -7 - lift * 1.6), (side * 27, -10 - lift * 2),
                        (side * 25, -6 - lift * 2), (side * 27, -5 - lift * 2), (side * 23, -2.6 - lift * 1.6),
                        (side * 24, -0.6 - lift * 1.6), (side * 17, 0 - lift), (side * 8, 3), (0, 5),
                    ])
                brush.shape(
                    ink.stone,
                    [(side * 7, -1), (side * 17, -3.4 - lift * 1.4), (side * 15, -1 - lift), (side * 8, 1.4)])
            }
            brush.shape(ink.ridge, [(-2, 5), (2, 5), (5.4, 13), (0, 11.6), (-5.4, 13)])
            brush.blob(ink.deep, [(-3.4, -6), (3.4, -6), (3, 6), (0, 9), (-3, 6)])
            brush.oval(ink.accent, -2.4, -10, 4.8, 6.4)
            brush.shape(ink.pale, [(-0.8, -9.6), (0.8, -9.6), (0, -12.4)])
        }
    }
#endif
