#if os(iOS)
    import SwiftUI

    enum NativeGhanaScene {
        static let town: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSandShade,
                [(46, 133), (64, 118), (84, 108), (108, 102), (150, 98), (226, 94), (226, 133)])
            for (left, top, width, height) in [(84.0, 84.0, 24.0, 28.0), (106, 74, 24, 36), (196, 62, 26, 44)] {
                context.westAfricaBox(ink.westAfricaSand, left, top, width, height)
                context.westAfricaBox(ink.westAfricaSandShade, left + width * 0.72, top, width * 0.28, height)
                for row in 0..<Int(height / 13) {
                    context.westAfricaBoxes(
                        ink.ridge,
                        (0..<3).map {
                            .westAfrica(left + 2.6 + Double($0) * width * 0.31, top + 5 + Double(row) * 11, 3.4, 5.4)
                        })
                }
                context.westAfricaShape(
                    ink.roof,
                    [
                        (left - 2, top + 0.6), (left + 4, top - 7), (left + width - 4, top - 7),
                        (left + width + 2, top + 0.6),
                    ])
                context.westAfricaShape(
                    ink.westAfricaClayShade,
                    [
                        (left + width * 0.7, top + 0.6), (left + width * 0.66, top - 7), (left + width - 4, top - 7),
                        (left + width + 2, top + 0.6),
                    ])
            }
            context.westAfricaPalm(78, base: 114, height: 50, lean: -5, ink)
            context.westAfricaPalm(196, base: 100, height: 66, lean: 5, ink)
        }

        static let lighthouse: NativeCountryDrawing = { context, ink in
            tower(context, ink)
            context.westAfricaBox(ink.pale, 160, 76, 50, 36)
            context.westAfricaBox(ink.stone, 200, 76, 20, 36)
            for top in [80.4, 96] {
                context.westAfricaBoxes(ink.deep, (0..<5).map { .westAfrica(164 + Double($0) * 7.4, top, 4, 8.4) })
                context.westAfricaBoxes(ink.leaf, (0..<5).map { .westAfrica(164 + Double($0) * 7.4, top, 1.2, 8.4) })
                context.westAfricaBoxes(ink.ground, [.westAfrica(203, top, 4, 8.4), .westAfrica(211, top, 4, 8.4)])
            }
            context.westAfricaBox(ink.slope, 158.6, 91, 61.4, 1.7)
            context.westAfricaBox(ink.roof, 160, 108, 60, 7)
            context.westAfricaShape(ink.roof, [(155, 77), (166, 64), (206, 64), (220, 74), (220, 77)])
            context.westAfricaShape(ink.westAfricaClayShade, [(199, 77), (193, 64), (206, 64), (220, 74), (220, 77)])
            context.westAfricaBoxes(
                ink.westAfricaClay, [.westAfrica(166, 63.4, 40, 1.6), .westAfrica(160.6, 70.4, 36, 0.8)])
            context.westAfricaBox(ink.pale, 104, 99, 30, 16)
            context.westAfricaBox(ink.roof, 104, 111, 30, 4)
            context.westAfricaBoxes(
                ink.deep, [.westAfrica(108, 102, 4, 6), .westAfrica(116, 102, 5, 13), .westAfrica(125, 102, 4, 6)])
            context.westAfricaShape(ink.roof, [(100, 100), (106, 91), (132, 91), (138, 100)])
            context.westAfricaShape(ink.westAfricaClay, [(106, 91), (132, 91), (133, 92.6), (105, 92.6)])
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            func half(_ top: Double) -> Double { 7.6 + (top - 34) * 0.052 }
            func section(_ top: Double, _ base: Double, _ light: Color, _ shade: Color) {
                context.westAfricaShape(
                    light,
                    [
                        (148 - half(top), top), (148 + half(top), top), (148 + half(base), base),
                        (148 - half(base), base),
                    ])
                context.westAfricaShape(
                    shade,
                    [
                        (148 + half(top) * 0.3, top), (148 + half(top), top), (148 + half(base), base),
                        (148 + half(base) * 0.3, base),
                    ])
            }
            section(34, 56, ink.pale, ink.stone)
            section(56, 80, ink.roof, ink.westAfricaClayShade)
            section(80, 106, ink.pale, ink.stone)
            section(106, 116, ink.roof, ink.westAfricaClayShade)
            context.westAfricaBoxes(
                ink.slope,
                [
                    .westAfrica(148 - half(55), 55, half(55) * 2, 1.2),
                    .westAfrica(148 - half(80), 79.6, half(80) * 2, 1.2),
                ])
            for (top, color) in [(41.0, ink.deep), (64, ink.ground), (86, ink.deep)] {
                context.westAfricaBoxes(color, [.westAfrica(142.6, top, 3, 6.4), .westAfrica(151.4, top + 4, 2.6, 6)])
            }
            context.westAfricaLancets(ink.westAfricaThatchShade, [.westAfrica(143.4, 101, 7.4, 15)], pointed: false)
            context.westAfricaShape(ink.roof, [(136.6, 31), (159.4, 31), (156, 36.6), (140, 36.6)])
            context.westAfricaBoxes(
                ink.roof,
                (0..<8).map { .westAfrica(136.8 + Double($0) * 3.1, 25.4, 0.9, 6) } + [.westAfrica(136, 25, 24, 1.2)])
            context.westAfricaBox(ink.haze, 142.4, 18, 11.2, 13)
            context.westAfricaBox(ink.accent, 145.6, 20.4, 4.8, 8)
            context.westAfricaBoxes(
                ink.deep, [.westAfrica(142, 18, 1, 13), .westAfrica(147.6, 18, 0.9, 13), .westAfrica(153, 18, 1, 13)])
            context.westAfricaCurve(ink.roof, [(140, 19), (142, 14), (148, 10.6), (154, 14), (156, 19), (148, 19.6)])
            context.westAfricaCurve(ink.westAfricaClayShade, [(149, 19), (150, 11.6), (154, 14), (156, 19)])
            context.westAfricaBox(ink.roof, 147.3, 6, 1.4, 6)
            context.westAfricaDots(ink.roof, [(148, 8.6, 1.5)])
        }

        static let beach: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.ridge, [(56, 133), (70, 120), (90, 114.6), (120, 113.6), (160, 114.4), (226, 113), (226, 133)])
            for (left, top, width) in [
                (82.0, 115.0, 9.0), (100, 114.6, 10), (124, 115, 12), (150, 115.4, 10), (176, 115, 12),
                (204, 114.4, 10),
            ] {
                context.westAfricaCurve(
                    ink.mid,
                    [(left, top + 4), (left + 2, top + 0.6), (left + width, top + 0.4), (left + width + 1, top + 3.4)])
            }
            context.westAfricaCurve(
                ink.mid, [(22, 135), (44, 126), (76, 121.4), (110, 120.4), (150, 121), (226, 119.4), (226, 136)])
            context.westAfricaCurve(
                ink.pale,
                [
                    (60, 123.6), (80, 120.8), (112, 119.8), (150, 120.4), (226, 118.8), (226, 120.8), (150, 122.6),
                    (112, 121.8), (82, 122.6),
                ])
            context.westAfricaBoxes(
                ink.slope, [.westAfrica(128, 125, 18, 1), .westAfrica(168, 124, 24, 1), .westAfrica(150, 127.4, 16, 1)])
            let moored = context.westAfricaLocal(176, 127, scale: 0.8)
            hull(moored, ink, (ink.leaf, ink.westAfricaForest))
            context.ground(ink)
        }

        private static func hull(_ boat: GraphicsContext, _ ink: NativeCountryInk, _ paint: (Color, Color)) {
            boat.westAfricaCurve(
                ink.westAfricaThatchShade,
                [(-1, -11), (10, -7), (28, -6.4), (44, -8), (55, -14), (48, -5), (28, -3), (8, -4)])
            boat.westAfricaShape(
                paint.0,
                [
                    (-1.6, -10.4), (8, -6.6), (28, -5.4), (46, -7.4), (56, -14.4), (51, -4), (44, 0.6), (10, 0.6),
                    (3, -3),
                ])
            boat.westAfricaShape(paint.1, [(3, -3), (28, -1.6), (51, -4), (44, 0.6), (10, 0.6)])
            for index in 0..<6 {
                let left = 8 + Double(index) * 6.2, drop = abs(Double(index) - 2.6) * 0.3
                boat.westAfricaShape(
                    index.isMultiple(of: 2) ? ink.pale : ink.accent,
                    [
                        (left, -3.2 - drop), (left + 2.4, -5.2 - drop), (left + 4.8, -3.2 - drop),
                        (left + 2.4, -1.8 - drop),
                    ])
            }
        }

        static let canoe: NativeCountryTravel = { context, ink, travel in
            let bob = sin(travel * 6 * .pi)
            var boat = context.westAfricaLocal(9 + 57 * travel, 127.6 + bob * 0.7)
            boat.rotate(by: .degrees(bob * 1.4))
            boat.westAfricaLine(ink.westAfricaThatchShade, 1.3, [(17, -5), (17, -27)])
            boat.westAfricaLine(ink.westAfricaThatchShade, 1.3, [(39, -7), (39, -25)])
            boat.westAfricaLine(ink.westAfricaThatch, 1.1, [(14, -24.6), (42, -23)])
            boat.westAfricaCurve(
                ink.stone,
                [
                    (17, -24.6), (22, -23.6), (26, -24), (30, -23), (34, -23.6), (37, -23), (35, -13), (30, -10.6),
                    (25, -12.6), (20, -11),
                ])
            for index in 0..<4 {
                let left = 19 + Double(index) * 4.2
                boat.westAfricaLine(ink.ridge, 0.8, [(left, -23), (left + 2, -17), (left + 1, -12)])
            }
            boat.westAfricaDots(
                ink.accent, [(19.6, -11, 1.5), (24.4, -12, 1.5), (29.6, -10.4, 1.5), (34.6, -12.6, 1.5)])
            hull(boat, ink, (ink.roof, ink.westAfricaClayShade))
            boat.westAfricaBox(ink.ground, -4.6, -12.6, 4, 5)
            boat.westAfricaBox(ink.ground, -3.4, -8, 1.5, 8)
            let foam = context.westAfricaLocal(9 + 57 * travel, 128)
            foam.westAfricaCurve(ink.pale, [(43, 0.6), (50, -4.6), (56, -3), (60, 0.6)])
            foam.westAfricaCurve(ink.pale, [(-9 - bob, 0.6), (-4, -2.4), (6, -1), (12, 0.6)])
            foam.westAfricaBox(ink.pale, 8, -0.4, 36, 1)
        }
    }
#endif
