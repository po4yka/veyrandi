#if os(iOS)
    import SwiftUI

    enum NativeCentralAfricanRepublicScene {
        static let forest: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaForest,
                [
                    (56, 136), (74, 104), (88, 86), (102, 74), (118, 70), (134, 62), (152, 58), (170, 54), (190, 50),
                    (208, 44), (226, 42), (226, 136),
                ])
            for (center, base, top) in [(104.0, 100.0, 46.0), (136, 100, 32), (172, 100, 20), (212, 100, 30)] {
                context.westAfricaShape(
                    ink.stone,
                    [
                        (center - 5, base), (center - 1.9, base - 12), (center - 1.4, top), (center + 1.4, top),
                        (center + 1.9, base - 12), (center + 5, base),
                    ])
                context.westAfricaShape(
                    ink.slope,
                    [
                        (center + 0.5, base), (center + 0.4, top), (center + 1.4, top), (center + 1.9, base - 12),
                        (center + 5, base),
                    ])
                context.westAfricaLine(ink.stone, 1.4, [(center, top + 16), (center - 7, top + 5)])
                context.westAfricaLine(ink.stone, 1.4, [(center, top + 12), (center + 7, top + 4)])
                context.westAfricaFoliage(
                    ink,
                    [
                        (center - 10, top + 3, 6.4), (center + 11, top + 2, 6.4), (center - 3, top - 4, 8),
                        (center + 6, top - 5, 7), (center - 1, top + 3, 5),
                    ])
            }
            context.westAfricaFoliage(
                ink,
                [
                    (80, 98, 7), (92, 90, 8), (118, 84, 8), (126, 92, 7), (152, 78, 9), (160, 88, 8), (190, 74, 9),
                    (198, 86, 8), (222, 72, 8), (182, 92, 7), (108, 96, 7), (142, 94, 7), (214, 92, 8),
                ])
        }

        static let clearing: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(34, 134), (54, 118), (78, 107), (110, 101), (160, 100), (226, 98), (226, 134)])
            context.westAfricaCurve(
                ink.westAfricaSand,
                [(60, 133), (82, 116), (110, 109.4), (150, 107), (190, 105.4), (226, 105), (226, 134)])
            context.westAfricaCurve(
                ink.mid,
                [
                    (120, 125), (124, 117), (142, 112), (170, 110), (200, 109.4), (226, 109), (226, 127), (180, 128),
                    (140, 128),
                ])
            context.westAfricaBoxes(
                ink.slope,
                [
                    .westAfrica(130, 118, 12, 1), .westAfrica(160, 114, 10, 1), .westAfrica(204, 113, 12, 1),
                    .westAfrica(150, 123.4, 14, 1),
                ])
            sitatunga(context.westAfricaLocal(113, 113, scale: 0.8), ink)
            elephant(context.westAfricaLocal(214, 120, scale: 0.92), ink, 0.04, mirrored: true)
            elephant(context.westAfricaLocal(166, 119, scale: 0.5), ink, 0.09, mirrored: true)
            context.westAfricaBoxes(ink.slope, [.westAfrica(172, 119.4, 42, 1.2), .westAfrica(142, 118.4, 24, 1.1)])
        }

        static let sedge: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(44, 135), (80, 127), (120, 126.4), (160, 127.4), (190, 124.4), (226, 121), (226, 136)])
            context.westAfricaGrass(ink.leaf, [(134, 129.6, 9), (146, 130, 7), (186, 129, 11), (212, 129, 13)])
            context.westAfricaGrass(
                ink.westAfricaForest, [(140, 130, 6), (198, 130, 10), (220, 130, 9), (176, 130, 7)])
            context.ground(ink)
        }

        static let elephant: NativeCountryTravel = { context, ink, travel in
            elephant(context.westAfricaLocal(4 + 50 * travel, 129, scale: 1.08), ink, travel, mirrored: false)
        }

        private static func sitatunga(_ deer: GraphicsContext, _ ink: NativeCountryInk) {
            deer.westAfricaWalk(
                ink.westAfricaClayShade, hoof: ink.ground,
                [(4, -8, 0.5), (13, -8, -0.4), (6, -8, -0.6), (14.6, -8, 0.6)], width: 1.4, 0)
            deer.westAfricaCurve(
                ink.roof,
                [
                    (1, -12), (4, -15), (10, -14.4), (14, -16.4), (17, -21), (20, -23), (24, -19.6), (22, -18.4),
                    (19, -18), (17, -11), (12, -7.4), (4, -7),
                ])
            deer.westAfricaLine(ink.westAfricaThatchShade, 1, [(19, -22), (17.6, -26), (19, -30)])
            deer.westAfricaLine(ink.pale, 0.9, [(6, -14), (6.4, -9)])
            deer.westAfricaLine(ink.pale, 0.9, [(9.4, -13.6), (9.8, -8.4)])
        }

        private static func elephant(
            _ place: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double, mirrored: Bool
        ) {
            var body = place
            if mirrored { body.scaleBy(x: -1, y: 1) }
            let hide = ink.mid, dark = ink.ridge
            body.westAfricaLine(dark, 1.3, [(3.4, -24), (0.8, -18), (1.2, -10)])
            body.westAfricaWalk(dark, hoof: ink.deep, [(12.6, -13, 2.4), (30.4, -13, -0.8)], width: 6, travel)
            body.westAfricaCurve(
                hide,
                [
                    (3, -20), (4.4, -27), (10, -31.4), (18, -31.6), (25, -31), (31, -34.6), (37, -35.6), (41.6, -32),
                    (43.6, -26), (43, -20), (37, -16), (32, -13), (22, -10), (10, -10.6), (4, -13),
                ])
            body.westAfricaCurve(dark, [(6, -13), (14, -13.6), (26, -13.4), (31, -14), (24, -9.8), (10, -10.4)])
            body.westAfricaWalk(hide, hoof: ink.stone, [(7.6, -16, -0.7), (27, -16, 0.7)], width: 6.6, travel)
            let sway = sin(travel * 5 * .pi) * 1.4
            body.westAfricaCurve(
                hide,
                [
                    (38, -30), (43, -28), (45.4, -21), (45.6 + sway * 0.4, -13), (45 + sway, -5), (43.4 + sway, -1.4),
                    (40.6 + sway, -2),
                    (41.4 + sway * 0.6, -8), (40.4, -15), (37, -19),
                ])
            body.westAfricaBoxes(dark, (0..<3).map { .westAfrica(42 + sway * 0.4, -18 + Double($0) * 3.4, 3, 0.9) })
            body.westAfricaCurve(ink.pale, [(37, -20), (39, -20), (39.6, -13), (39, -6.4), (37.8, -6.4), (37.4, -13)])
            body.westAfricaCurve(
                dark, [(23, -30), (28, -33), (33.4, -30.6), (34.6, -24), (31, -17), (26, -15.6), (22, -21)])
            body.westAfricaCurve(
                ink.slope, [(23.6, -29.4), (28, -31.8), (32.4, -29.6), (33.2, -24), (30, -18), (26.4, -17), (23, -22)])
            body.westAfricaDots(ink.ground, [(38.4, -27, 0.95)])
        }
    }
#endif
