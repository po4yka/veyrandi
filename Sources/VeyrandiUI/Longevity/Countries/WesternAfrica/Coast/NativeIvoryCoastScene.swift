#if os(iOS)
    import SwiftUI

    enum NativeIvoryCoastScene {
        static let tooth: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope, [(60, 124), (82, 100), (104, 82), (126, 72), (144, 74), (190, 70), (226, 58), (226, 124)])
            context.westAfricaCurve(
                ink.stone,
                [
                    (140, 92), (145, 74), (148, 56), (150, 40), (155, 27), (162, 20), (168, 22), (172, 31), (176, 24),
                    (183, 15),
                    (191, 16), (197, 27), (200, 44), (203, 62), (212, 92),
                ])
            context.westAfricaCurve(
                ink.mid,
                [
                    (172, 31), (176, 24), (183, 15), (191, 16), (197, 27), (200, 44), (203, 62), (212, 92), (188, 92),
                    (186, 66), (182, 48), (175, 42),
                ])
            context.westAfricaCurve(
                ink.slope,
                [(162, 20), (168, 22), (172, 31), (174, 46), (172, 66), (174, 92), (164, 92), (164, 60), (165, 38)])
            context.westAfricaCurve(
                ink.ridge, [(191, 16), (197, 27), (200, 44), (203, 62), (212, 92), (202, 92), (196, 66), (193, 40)])
            for crack in [
                [(172.0, 31.0), (173, 46), (171, 60), (173, 76)], [(156, 40), (155, 54), (157, 66)],
                [(181, 34), (183, 48), (181, 58)],
                [(150, 60), (149, 72), (151, 80)],
            ] { context.westAfricaLine(ink.deep, 1.1, crack) }
            context.westAfricaFoliage(
                ink, [(148, 76, 5), (158, 82, 6), (176, 80, 5), (190, 78, 6), (204, 76, 6), (166, 88, 6)])
            context.westAfricaCurve(
                ink.westAfricaForest,
                [(48, 132), (66, 112), (84, 100), (108, 92), (136, 88), (166, 88), (196, 82), (226, 78), (226, 132)])
            context.westAfricaFoliage(
                ink, [(94, 96, 6), (106, 92, 7), (120, 89, 7), (134, 87, 7), (150, 88, 6), (212, 80, 8), (222, 76, 7)])
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.mid, [(96, 134), (110, 122), (128, 116), (152, 114), (176, 116), (192, 122), (204, 134)])
            context.westAfricaCurve(
                ink.slope, [(118, 126), (132, 120), (152, 118), (170, 120), (150, 121.6), (132, 124)])
            context.westAfricaBoxes(
                ink.pale, [.westAfrica(138, 123, 14, 1), .westAfrica(160, 125, 10, 1), .westAfrica(124, 127, 10, 1)])
            for (center, top, base) in [(100.0, 48.0, 122.0), (213, 44, 122)] {
                context.westAfricaCurve(
                    ink.westAfricaThatchShade,
                    [
                        (center - 8, base), (center - 3.6, base - 12), (center - 2.8, top + 20), (center - 6, top),
                        (center - 1, top + 9),
                        (center + 3, top - 4), (center + 3.4, top + 18), (center + 4, base - 14), (center + 9, base),
                    ])
                context.westAfricaLine(ink.westAfricaThatch, 1.4, [(center - 1, base - 6), (center - 0.8, top + 24)])
                context.westAfricaFoliage(
                    ink,
                    [
                        (center - 14, top + 3, 7), (center - 6, top - 7, 8.4), (center + 6, top - 10, 9),
                        (center + 15, top, 7.4), (center + 1, top + 3, 6),
                    ])
            }
            liana(context, ink)
        }

        private static func liana(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            func rope(_ side: Double, _ drop: Double) -> CGPoint {
                let bow = 1 - (2 * side - 1) * (2 * side - 1)
                return CGPoint(x: 101 + 111 * side, y: 90 - 6 * side + drop + (13 - drop * 0.5) * bow)
            }
            var net = Path()
            for index in 0..<20 {
                let side = Double(index) / 20
                net.move(to: rope(side, -19))
                net.addLine(to: rope(side + 0.05, 0))
                net.move(to: rope(side + 0.05, -19))
                net.addLine(to: rope(side, 0))
            }
            context.stroke(net, with: .color(ink.westAfricaSandShade), lineWidth: 0.8)
            for (drop, width, color) in [(-19.0, 1.9, ink.westAfricaSand), (0, 3.4, ink.westAfricaThatch)] {
                var line = Path()
                line.move(to: rope(0, drop))
                for index in 1...24 { line.addLine(to: rope(Double(index) / 24, drop)) }
                context.stroke(
                    line, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            var planks = Path()
            for index in 0..<34 {
                let spot = rope((Double(index) + 0.5) / 34, 0)
                planks.addRect(.westAfrica(spot.x - 0.5, spot.y - 1.8, 1, 3.6))
            }
            context.fill(planks, with: .color(ink.westAfricaThatchShade))
            for step in 0..<7 {
                context.westAfricaBox(ink.westAfricaThatch, 103 + Double(step) * 0.9, 93 + Double(step) * 4.2, 9, 1.4)
            }
            context.westAfricaLine(ink.westAfricaSand, 1.3, [(104, 90), (106, 104), (109.4, 120)])
            context.westAfricaLine(ink.westAfricaSand, 1.3, [(111, 90), (113.4, 104), (117.4, 120)])
            for (side, high, top) in [(0.09, 105.0, 52.0), (0.2, 111, 50), (0.8, 204, 47), (0.91, 209, 48)] {
                let low = rope(side, -19)
                context.westAfricaLine(ink.westAfricaSandShade, 0.8, [(low.x, low.y), (high, top)])
            }
        }

        static let trees: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(28, 135), (54, 126), (82, 120), (104, 121), (118, 127), (124, 135)])
            context.westAfricaCurve(ink.westAfricaMeadow, [(178, 135), (186, 126), (202, 119), (226, 117), (226, 135)])
            context.westAfricaFoliage(ink, [(212, 124, 6), (221, 121, 7), (194, 126, 4.6)])
            context.westAfricaBanana(216, base: 128, height: 34, ink)
            context.westAfricaGrass(ink.leaf, [(110, 130, 7), (184, 130, 6), (200, 130, 6)])
            context.westAfricaCurve(ink.ridge, [(144, 132), (147, 126), (154, 125), (159, 132)])
            context.westAfricaCurve(ink.slope, [(146.4, 128), (149, 125.6), (154, 125.4), (151, 128)])
            context.ground(ink)
        }

        static let monkey: NativeCountryTravel = { context, ink, travel in
            let ape = context.westAfricaLocal(19 + 38 * travel, 129, scale: 1.16)
            let coat = ink.ridge, dark = ink.deep, wave = sin(travel * 6 * .pi) * 1.2
            ape.westAfricaLine(
                dark, 1.9,
                [(4, -13.6), (-3, -14.6), (-9, -19), (-12 - wave, -26), (-9.6 - wave, -32.4), (-4 - wave, -33)])
            ape.westAfricaWalk(dark, hoof: ink.ground, [(8, -9, 2.4), (20.6, -9.6, -0.8)], width: 2, travel)
            ape.westAfricaCurve(
                coat,
                [
                    (2.6, -12), (5, -16), (11, -17), (17, -17.6), (22, -19.6), (24.6, -17), (24, -12.4), (20, -9.4),
                    (13, -8.6), (6, -7.8),
                ])
            ape.westAfricaCurve(
                ink.westAfricaClayShade, [(3, -13.4), (6, -16.2), (12, -17), (17, -17.2), (15, -13.8), (8, -12.6)])
            ape.westAfricaCurve(ink.pale, [(22.6, -17), (25.4, -16), (25, -11.4), (22.4, -9.6), (21.6, -13)])
            ape.westAfricaWalk(coat, hoof: ink.ground, [(5.8, -11.4, -0.8), (22, -11.6, 0.8)], width: 2.6, travel)
            ape.westAfricaLine(ink.pale, 1.1, [(3.6, -11.4), (6.4, -9.4), (8.6, -9.6)])
            ape.westAfricaCurve(ink.pale, [(22.4, -18), (26, -15.4), (30, -15), (31.6, -11.6), (29, -10.4), (26, -13)])
            ape.westAfricaCurve(ink.pale, [(21.6, -22), (24, -26.6), (29, -26.4), (31, -22), (30, -17), (25, -16.4)])
            ape.westAfricaCurve(
                ink.ground, [(24.4, -23.4), (28, -25), (31.6, -21.6), (32, -18.6), (29.4, -17), (26, -18.6)])
            ape.westAfricaCurve(coat, [(21.4, -21), (22, -25.4), (25.6, -27.8), (29.4, -26.8), (27, -25), (24, -23.4)])
            ape.westAfricaDots(ink.accent, [(28.8, -22, 0.8)])
            ape.westAfricaDots(ink.westAfricaClay, [(23.6, -21.8, 1)])
        }
    }
#endif
