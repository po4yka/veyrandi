#if os(iOS)
    import SwiftUI

    enum NativeNigeriaScene {
        static let rock: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope, [(44, 135), (64, 114), (84, 102), (104, 96), (124, 96), (150, 110), (150, 135)])
            var dome = context
            dome.clip(to: .westAfricaCurve(outline))
            face(dome, ink)
            context.westAfricaFoliage(ink, [(118, 43, 3), (133, 31, 3), (199, 26, 3)])
        }

        private static let outline: [(Double, Double)] = [
            (90, 124), (94, 98), (98, 78), (105, 58), (116, 42), (131, 30), (149, 22), (168, 18), (186, 19), (201, 25),
            (210, 37), (215, 56), (218, 80), (222, 124),
        ]

        private static func face(_ dome: GraphicsContext, _ ink: NativeCountryInk) {
            dome.westAfricaBox(ink.mid, 80, 10, 146, 116)
            dome.westAfricaCurve(
                ink.ridge,
                [(186, 8), (226, 8), (226, 130), (196, 130), (199, 92), (196, 60), (190, 36)])
            streaks(dome, ink.stone)
            var patch = dome
            patch.clip(
                to: .polygon([
                    (119, 72), (123, 62), (130, 58), (136, 54), (145, 56), (152, 54), (157, 64), (155, 76), (151, 84),
                    (145, 81), (141, 88), (135, 84), (130, 87), (125, 80),
                ]))
            patch.westAfricaBox(ink.westAfricaSandShade, 110, 48, 56, 50)
            streaks(patch, ink.westAfricaSand)
            for (left, top, foot) in [
                (121.0, 42.0, 98.0), (135, 40, 90), (147, 34, 102), (158, 30, 88), (170, 28, 100), (182, 32, 92),
                (204, 36, 92), (211, 52, 100),
            ] {
                dome.westAfricaCurve(
                    ink.deep,
                    [
                        (left, top), (left - 1.8, (top + foot) / 2), (left - 2.6, foot), (left - 0.6, foot - 6),
                        (left + 0.8, (top + foot) / 2),
                    ])
            }
        }

        private static func streaks(_ dome: GraphicsContext, _ color: Color) {
            for (left, top, foot, width) in [
                (113.0, 44.0, 108.0, 5.0), (126, 30, 120, 6), (139, 22, 134, 5), (151, 16, 147, 7), (163, 14, 161, 5),
                (174, 13, 175, 7), (185, 14, 188, 5),
            ] {
                dome.westAfricaCurve(
                    color,
                    [
                        (left, top), (left - (left - foot) * 0.5 - 1, top + 26), (foot, 84), (foot - 1, 112),
                        (foot + width, 100),
                        (foot + width + 1, 74), (left - (left - foot) * 0.3 + width * 0.8, top + 22), (left + 2.8, top),
                    ])
            }
        }

        static let bush: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(36, 134), (58, 121), (86, 113), (120, 109), (160, 108), (226, 105), (226, 134)])
            context.westAfricaFoliage(
                ink,
                [
                    (70, 115, 5), (80, 112, 6), (92, 109, 7), (105, 108, 6), (118, 107, 7), (131, 108, 6),
                    (144, 106, 7), (157, 107, 6),
                    (170, 105, 7), (183, 106, 6), (196, 103, 7), (222, 100, 8),
                ])
            context.westAfricaPalm(99, base: 118, height: 48, lean: -5, ink)
            context.westAfricaLine(ink.westAfricaThatchShade, 3, [(206, 120), (206.6, 102), (205, 88)])
            context.westAfricaLine(ink.westAfricaThatchShade, 1.6, [(206.4, 102), (213, 92)])
            context.westAfricaFoliage(ink, [(195, 86, 6), (204, 78, 8), (214, 82, 7.4), (203, 90, 5), (219, 90, 5)])
            context.westAfricaCurve(ink.leaf, [(60, 134), (100, 119), (150, 117), (226, 115), (226, 134)])
        }

        static let road: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.westAfricaSandShade, [(36, 131), (56, 122), (220, 119.6), (220, 131)])
            context.westAfricaShape(ink.ridge, [(28, 131), (48, 124.6), (220, 122.6), (220, 131)])
            context.westAfricaBoxes(ink.pale, (0..<6).map { .westAfrica(124 + Double($0) * 17, 125.6, 9, 1.1) })
            for (left, top) in [(152.0, 119.0), (180, 118.6)] {
                context.westAfricaShape(
                    ink.westAfricaThatchShade,
                    [(left - 8, top + 1), (left - 7, top - 10), (left - 6, top - 10), (left - 6, top + 1)])
                context.westAfricaBoxes(
                    ink.westAfricaThatchShade,
                    [.westAfrica(left + 6, top - 10, 1.4, 11), .westAfrica(left - 9, top - 5, 18, 1.6)])
                context.westAfricaDots(
                    ink.accent,
                    [
                        (left - 5, top - 6.6, 1.7), (left - 1.4, top - 6.6, 1.7), (left + 2.2, top - 6.6, 1.7),
                        (left + 5.6, top - 6.6, 1.7), (left - 3.2, top - 9.4, 1.7), (left + 0.4, top - 9.4, 1.7),
                    ])
                context.westAfricaShape(ink.roof, [(left - 11, top - 13), (left, top - 21), (left + 11, top - 13)])
                context.westAfricaShape(ink.pale, [(left - 3.6, top - 13), (left, top - 21), (left + 3.6, top - 13)])
                context.westAfricaTeeth(ink.roof, .westAfrica(left - 11, top - 13.2, 22, 2), count: 6, raised: false)
                context.westAfricaBox(ink.westAfricaThatchShade, left - 0.6, top - 13, 1.2, 14)
            }
            context.ground(ink)
        }

        static let danfo: NativeCountryTravel = { context, ink, travel in
            let bus = context.westAfricaLocal(6 + 58 * travel, 128.6 - abs(sin(travel * 8 * .pi)) * 0.5, scale: 1.06)
            bus.westAfricaShape(ink.roof, [(6, -29.6), (6, -33.6), (7, -34.6), (16, -34.6), (17, -33.6), (17, -29.6)])
            bus.westAfricaShape(ink.leaf, [(18.4, -29.6), (18.4, -32.4), (29, -32.4), (29, -29.6)])
            bus.westAfricaBoxes(
                ink.ground,
                [
                    .westAfrica(4.6, -29.8, 27, 1), .westAfrica(7, -29, 0.9, 1.6), .westAfrica(18, -29, 0.9, 1.6),
                    .westAfrica(29, -29, 0.9, 1.6),
                ])
            bus.westAfricaShape(
                ink.accent,
                [
                    (0.6, -4), (0.6, -25), (3, -28), (36, -28), (40, -26), (44.6, -16.4), (48, -14.4), (49, -11),
                    (49, -4),
                ])
            bus.westAfricaShape(ink.westAfricaThatchShade, [(0.6, -3.6), (0.6, -6), (49, -6), (49, -3.6)])
            bus.westAfricaBox(ink.westAfricaSand, 4, -27.4, 30, 1.2)
            coachwork(bus, ink)
            for wheel in [10.6, 39.4] {
                bus.westAfricaDots(ink.ground, [(wheel, -4.4, 4.7)])
                bus.westAfricaDots(ink.stone, [(wheel, -4.4, 2.4)])
                let turn = travel * 13
                bus.westAfricaLine(
                    ink.ground, 0.8,
                    [
                        (wheel - cos(turn) * 2.1, -4.4 - sin(turn) * 2.1), (wheel, -4.4),
                        (wheel + cos(turn) * 2.1, -4.4 + sin(turn) * 2.1),
                    ])
            }
        }

        private static func coachwork(_ bus: GraphicsContext, _ ink: NativeCountryInk) {
            bus.westAfricaBoxes(ink.ground, [.westAfrica(0.6, -14.2, 47, 1.7), .westAfrica(0.6, -10.4, 48.4, 1.7)])
            for left in [3.0, 11, 26.4] {
                bus.westAfricaShape(
                    ink.deep,
                    [(left, -16.4), (left, -23.6), (left + 1, -24.6), (left + 6.6, -24.6), (left + 6.6, -16.4)])
            }
            bus.westAfricaShape(ink.ridge, [(18.8, -4.6), (18.8, -24.6), (25.4, -24.6), (25.4, -4.6)])
            bus.westAfricaBoxes(
                ink.slope, [.westAfrica(19.8, -15, 4.6, 3), .westAfrica(4, -23.6, 2, 6), .westAfrica(12, -23.6, 2, 6)])
            bus.westAfricaShape(ink.deep, [(34.4, -16.4), (34.4, -24.6), (38.8, -24.6), (42.6, -16.4)])
            bus.westAfricaShape(ink.slope, [(36.6, -24.6), (38.8, -24.6), (42.6, -16.4), (40.4, -16.4)])
            bus.westAfricaBoxes(
                ink.pale,
                [.westAfrica(46.6, -9.8, 2.4, 3), .westAfrica(47, -5.4, 3.4, 1.6), .westAfrica(-0.8, -5.4, 3, 1.6)])
            bus.westAfricaBox(ink.roof, 0.2, -9.6, 1.4, 3.4)
        }
    }
#endif
