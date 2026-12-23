#if os(iOS)
    import SwiftUI

    enum NativeGambiaScene {
        static let savanna: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 116, y: 40), radius: 14, ink)
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(34, 134), (56, 118), (82, 108), (112, 103), (150, 100), (190, 97), (226, 95), (226, 134)])
            context.westAfricaFoliage(ink, [(82, 107, 4.6), (92, 104, 6.4), (102, 103, 5)])
            context.westAfricaShape(
                ink.westAfricaThatchShade,
                [
                    (186, 104), (190, 90), (190.6, 62), (188, 44), (194, 52), (200, 42), (197, 62), (197.6, 90),
                    (203, 104),
                ])
            context.westAfricaLine(ink.westAfricaThatchShade, 2, [(191, 62), (180, 52), (174, 46)])
            context.westAfricaFoliage(
                ink,
                [
                    (166, 47, 8), (177, 37, 10), (190, 29, 11), (204, 28, 10), (216, 36, 10), (184, 48, 7),
                    (205, 44, 9), (221, 48, 7),
                ])
            context.westAfricaFanPalm(146, base: 104, height: 70, ink)
            context.westAfricaFanPalm(166, base: 102, height: 44, ink)
        }

        static let circle: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSandShade,
                [(80, 128), (94, 114), (126, 104), (172, 101), (226, 102), (226, 128), (150, 131)])
            for (left, base, width, height) in [
                (121.0, 109.4, 8.0, 21.0), (137, 107, 8.4, 25), (155, 106, 8.4, 22), (172, 106, 9, 27),
                (189, 106.6, 8.6, 23), (205, 108.4, 9, 26),
            ] { pillar(context, ink, .westAfrica(left, base - height, width, height), dim: true) }
            pillar(context, ink, .westAfrica(106, 90, 10, 28), dim: false)
        }

        private static func pillar(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, dim: Bool) {
            let left = frame.minX, right = frame.maxX, top = frame.minY, base = frame.maxY, wide = frame.width
            let colors =
                dim
                ? (ink.westAfricaClayShade, ink.westAfricaHide, ink.roof)
                : (ink.roof, ink.westAfricaClayShade, ink.westAfricaClay)
            context.westAfricaOval(ink.westAfricaThatchShade, left - 2, base - 1.6, wide + 5, 3.4)
            context.westAfricaCurve(
                colors.0,
                [
                    (left, base), (left - 0.6, base - frame.height * 0.5), (left + 0.6, top + 2.4),
                    (left + wide * 0.3, top), (right - wide * 0.3, top),
                    (right - 0.6, top + 2.4), (right + 0.6, base - frame.height * 0.5), (right, base),
                    (left + wide / 2, base + 1),
                ])
            context.westAfricaCurve(
                colors.1,
                [
                    (left + wide * 0.62, top + 1.4), (right - wide * 0.25, top + 1), (right - 0.5, top + 2.6),
                    (right + 0.6, base - frame.height * 0.5),
                    (right, base), (left + wide * 0.6, base + 0.4), (left + wide * 0.7, base - frame.height * 0.5),
                ])
            context.westAfricaOval(colors.2, left + wide * 0.12, top + 0.4, wide * 0.6, wide * 0.24)
            for (side, drop, size) in [
                (0.16, 0.24, 1.1), (0.4, 0.4, 0.8), (0.2, 0.62, 0.9), (0.46, 0.76, 1.1), (0.8, 0.34, 0.8),
                (0.84, 0.66, 0.9),
            ] {
                let mark = size * wide / 11
                context.westAfricaOval(
                    side > 0.6 ? colors.0 : colors.2, left + wide * side, top + frame.height * drop, mark * 2.6,
                    mark * 1.6)
            }
        }

        static let front: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(26, 135), (56, 126), (92, 122), (140, 124), (190, 122.4), (226, 121), (226, 136)])
            for (left, top, width, height) in [
                (122.0, 99.0, 12.0, 25.0), (147, 95, 13.4, 32), (174, 97, 13.4, 30), (200, 99, 12.4, 26),
            ] {
                pillar(context, ink, .westAfrica(left, top, width, height), dim: false)
            }
            for (left, top) in [
                (148.4, 95.0), (152.6, 94.4), (156.6, 95), (150.6, 92), (154.8, 91.8), (152.8, 89.6), (175.8, 97),
                (180, 96.4), (183.6, 97), (178.6, 94.2), (182, 94.2),
            ] {
                context.westAfricaOval(ink.stone, left - 1.4, top - 2, 4.6, 3.4)
                context.westAfricaOval(ink.pale, left - 0.9, top - 1.8, 2.6, 1.6)
            }
            context.westAfricaGrass(
                ink.leaf, [(112, 129.6, 8), (121, 130, 6), (146, 130, 8), (171, 130, 7), (196, 130, 9), (219, 130, 7)])
            context.westAfricaGrass(ink.westAfricaForest, [(117, 130, 5), (166, 130, 5), (190, 130, 5), (213, 130, 6)])
            context.ground(ink)
        }

        static let beeEaters: NativeCountryTravel = { context, ink, travel in
            for (left, top, size, phase) in [(12.0, 98.0, 1.06, 0.0), (35, 113, 0.92, 1.9), (12, 122, 0.8, 3.4)] {
                let rise = 24 * travel + 1.8 * sin(travel * 4 * .pi + phase)
                beeEater(
                    context.westAfricaLocal(left + 42 * travel, top - rise, scale: size), ink,
                    sin(travel * 16 * .pi + 0.9 + phase))
            }
        }

        private static func beeEater(_ bird: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            let tip = -13 * beat - 3
            bird.westAfricaCurve(
                ink.westAfricaClayShade,
                [(9, -3), (5, tip * 0.5 - 1), (0, tip * 0.94), (6, tip * 0.72), (13, tip * 0.3 - 2), (14, -3)])
            bird.westAfricaShape(ink.westAfricaForest, [(5, -1), (-8, 1), (-13, 2.2), (-8, 2.8), (6, 2.2)])
            bird.westAfricaCurve(
                ink.roof, [(3, 0.4), (8, -2.6), (14, -4), (18.4, -4.6), (20.6, -2.2), (18, 0.4), (12, 2.2), (6, 2.2)])
            bird.westAfricaCurve(ink.accent, [(13, 1.4), (17, -1.4), (20.4, -1.6), (18.4, 0.6), (15, 2)])
            bird.westAfricaCurve(ink.leaf, [(14.4, -4), (17.6, -5.6), (20.8, -4.4), (21.4, -2.6), (17.6, -3)])
            bird.westAfricaLine(ink.ground, 1, [(16.6, -2.6), (19, -2.8), (21.2, -2.4)])
            bird.westAfricaCurve(ink.ground, [(20.6, -3.4), (24, -3), (27.6, -0.6), (23.6, -1.4), (20.8, -1.8)])
            bird.westAfricaCurve(
                ink.leaf,
                [(8, -1.6), (3.4, tip * 0.56), (-3.4, tip * 1.04), (4, tip * 0.8), (12, tip * 0.36), (14.6, -1.6)])
            bird.westAfricaCurve(
                ink.westAfricaClay, [(9, -1.6), (5.4, tip * 0.5), (3, tip * 0.72), (11, tip * 0.36), (13.6, -1.6)])
        }
    }
#endif
