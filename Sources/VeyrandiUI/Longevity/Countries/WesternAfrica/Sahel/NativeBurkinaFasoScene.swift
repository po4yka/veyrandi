#if os(iOS)
    import SwiftUI

    enum NativeBurkinaFasoScene {
        static let baobab: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(52, 132), (72, 112), (98, 102), (130, 97), (170, 92), (226, 86), (226, 132)])
            context.westAfricaCurve(
                ink.mid,
                [
                    (134, 104), (139, 88), (140, 72), (137, 58), (132, 48), (124, 41), (129, 40), (138, 46), (144, 54),
                    (146, 42), (143, 30), (147, 30), (151, 42), (153, 53), (160, 44), (168, 36), (171, 38), (163, 50),
                    (159, 62), (160, 80), (164, 104),
                ])
            context.westAfricaCurve(
                ink.ridge,
                [
                    (153, 53), (160, 44), (168, 36), (171, 38), (163, 50), (159, 62), (160, 80), (164, 104), (152, 100),
                    (154, 76),
                ])
            for branch in [
                [(133.0, 50.0), (122, 48), (113, 42)], [(160, 52), (172, 50), (181, 43)],
                [(146, 40), (152, 30), (156, 24)],
            ] {
                context.westAfricaLine(ink.mid, 1.7, branch)
            }
            context.westAfricaFoliage(
                ink,
                [
                    (110, 40, 6), (121, 33, 8), (134, 26, 8), (147, 21, 9), (160, 23, 8), (172, 31, 8), (184, 40, 6),
                    (128, 40, 5), (154, 34, 5),
                ])
            context.westAfricaFoliage(ink, [(78, 108, 4.6), (86, 104, 5)])
            painted(context, ink, .westAfrica(178, 62, 50, 44), corner: 214)
            context.westAfricaBox(ink.westAfricaClay, 192, 84, 9, 9)
            context.westAfricaBox(ink.deep, 193.6, 85.6, 5.8, 5.8)
        }

        static let houses: NativeCountryDrawing = { context, ink in
            painted(context, ink, .westAfrica(124, 77, 78, 47), corner: 184)
            for step in 0..<5 {
                let left = 104 + Double(step) * 4.6, top = 115 - Double(step) * 7.6
                context.westAfricaBox(ink.roof, left, top, 4.8, 125 - top)
                context.westAfricaBox(ink.westAfricaClay, left - 0.4, top, 5.4, 2)
            }
            granary(context, ink, center: 206, base: 127, scale: 1.2)
            context.westAfricaLancets(ink.westAfricaClay, [.westAfrica(144, 100, 18, 25)], pointed: false)
            context.westAfricaLancets(ink.ground, [.westAfrica(147.6, 105, 10.8, 20)], pointed: false)
            context.westAfricaBox(ink.westAfricaThatch, 147.6, 113, 10.8, 1.6)
            context.westAfricaBox(ink.westAfricaClay, 169, 100.6, 9.6, 9.6)
            context.westAfricaBox(ink.leaf, 170.6, 102.2, 6.4, 6.4)
            context.westAfricaBox(ink.westAfricaForest, 173.4, 102.2, 0.9, 6.4)
        }

        private static func painted(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ wall: CGRect, corner: Double
        ) {
            let left = wall.minX, right = wall.maxX, top = wall.minY, base = wall.maxY
            context.westAfricaShape(
                ink.roof, [(left - 1.4, base), (left + 0.6, top + 4), (left + 4, top), (corner, top), (corner, base)])
            context.westAfricaShape(
                ink.westAfricaClayShade,
                [(corner, base), (corner, top), (right - 4, top), (right - 0.6, top + 4), (right + 1.4, base)])
            for (row, height) in [(5.0, 8.0), (16, 6), (34, 7)] where top + row + height < base {
                pattern(context, .westAfrica(left + 1, top + row, corner - left - 1, height), (ink.pale, ink.deep), row)
                pattern(
                    context, .westAfrica(corner, top + row, right - corner - 0.4, height), (ink.stone, ink.ground), row)
            }
            context.westAfricaBoxes(ink.westAfricaClay, [.westAfrica(left + 2, top - 1, corner - left - 2, 2.2)])
            context.westAfricaBoxes(
                ink.westAfricaThatchShade, (0..<4).map { .westAfrica(left + 9 + Double($0) * 13, top + 1.6, 3, 2) })
        }

        private static func pattern(
            _ context: GraphicsContext, _ frame: CGRect, _ colors: (Color, Color), _ row: Double
        ) {
            var marks = Path()
            let count = max(1, Int(frame.width / (row == 16 ? 8.0 : 6.0))), top = frame.minY, base = frame.maxY
            let step = frame.width / Double(count)
            for index in 0..<count {
                let left = frame.minX + Double(index) * step
                if row == 5 {
                    marks.addPath(.polygon([(left, base), (left + step / 2, top), (left + step, base)]))
                } else if row == 16 {
                    let middle = (top + base) / 2
                    marks.addPath(
                        .polygon([
                            (left + 0.5, middle), (left + step / 2, top), (left + step - 0.5, middle),
                            (left + step / 2, base),
                        ]))
                } else {
                    marks.addPath(
                        .polygon([
                            (left, base), (left + step * 0.42, top), (left + step * 0.86, top),
                            (left + step * 0.42, base),
                        ]))
                }
            }
            context.fill(Path(frame), with: .color(colors.0))
            context.fill(marks, with: .color(colors.1))
        }

        private static func granary(
            _ context: GraphicsContext, _ ink: NativeCountryInk, center: Double, base: Double, scale: Double
        ) {
            let silo = context.westAfricaLocal(center, base, scale: scale)
            silo.westAfricaCurve(
                ink.westAfricaClayShade,
                [(-9, 0.6), (-8.6, -8), (-6.4, -20), (-4, -27), (4, -27), (6.4, -20), (8.6, -8), (9, 0.6)])
            silo.westAfricaCurve(
                ink.roof, [(-9, 0.6), (-8.6, -8), (-6.4, -20), (-4, -27), (1, -27), (2.6, -16), (2.6, 0.6)])
            silo.westAfricaCurve(
                ink.westAfricaClay, [(-7.4, -1), (-7, -9), (-5, -20), (-3.4, -20), (-4.4, -9), (-4.6, -1)])
            for ring in [-8.0, -15.4] {
                let half = 8.8 + ring * 0.14
                silo.westAfricaBox(ink.pale, -half, ring, half + 2.4, 1.6)
                silo.westAfricaBox(ink.stone, 2.4, ring, half - 2.4, 1.6)
            }
            silo.westAfricaShape(
                ink.westAfricaThatchShade, [(-9.4, -24), (0, -38), (9.4, -24), (6, -22.4), (-6, -22.4)])
            silo.westAfricaShape(ink.westAfricaThatch, [(-9.4, -24), (0, -38), (2.2, -22.6), (-6, -22.4)])
            silo.westAfricaLine(ink.westAfricaThatchShade, 0.9, [(-5.4, -28.6), (-2, -27.6), (1.2, -28)])
        }

        static let yard: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSandShade,
                [(28, 134), (56, 126), (92, 121.4), (140, 122.6), (190, 121.4), (226, 120), (226, 136)])
            context.westAfricaCurve(
                ink.westAfricaSand, [(60, 135), (100, 126.6), (150, 127.4), (200, 125.4), (226, 125), (226, 136)])
            for (left, size, color) in [(178.0, 0.8, ink.westAfricaClayShade), (188, 1.0, ink.roof)] {
                let pot = context.westAfricaLocal(left, 129, scale: size)
                pot.westAfricaOval(color, -6, -10.6, 12, 10.8)
                pot.westAfricaOval(ink.westAfricaClay, -4.4, -8.8, 3.4, 5.4)
                pot.westAfricaBox(color, -3, -12.8, 6, 3.4)
                pot.westAfricaBox(ink.deep, -3.8, -13.4, 7.6, 1.5)
            }
            context.westAfricaGrass(ink.leaf, [(168, 129.6, 5), (194, 130, 5), (224, 130, 7)])
            context.ground(ink)
        }

        static let cart: NativeCountryTravel = { context, ink, travel in
            let team = context.westAfricaLocal(5 + 33 * travel, 129)
            wagon(team, ink, travel)
            let hide = ink.mid, dark = ink.ridge
            team.westAfricaLine(dark, 1.2, [(31, -17), (29, -12), (29.4, -8)])
            team.westAfricaWalk(dark, hoof: ink.ground, [(35.4, -10.6, 2.4), (47.6, -11, -0.9)], width: 2.2, travel)
            team.westAfricaCurve(
                hide,
                [
                    (31, -14), (32, -18.6), (37, -19.6), (44, -19), (48.4, -21.4), (52, -26), (55.4, -27.6), (57, -25),
                    (55, -20), (52.4, -14.6), (48, -10.4), (40, -10), (34, -9.8),
                ])
            team.westAfricaCurve(ink.stone, [(35, -10.6), (40, -11.8), (47, -11.4), (43, -9.6), (37, -9.4)])
            team.westAfricaWalk(hide, hoof: ink.ground, [(33.6, -13, -0.8), (49.2, -12.6, 0.8)], width: 2.6, travel)
            team.westAfricaCurve(ink.deep, [(47.4, -21.4), (51.6, -27), (54, -28.4), (52, -23), (49.6, -19.6)])
            team.westAfricaCurve(dark, [(55, -27), (56, -33), (58.4, -36.4), (59, -32), (57.4, -27)])
            team.westAfricaCurve(hide, [(53, -26.6), (52.4, -33), (53.8, -37), (56, -32.4), (56.4, -27)])
            team.westAfricaCurve(ink.pale, [(54, -28), (53.7, -32.6), (54.2, -34.4), (55.2, -31.6), (55.3, -28)])
            team.westAfricaCurve(
                hide, [(53, -26.6), (57.4, -28.4), (60.4, -24.4), (63.6, -19.8), (62, -18), (57.4, -20), (54, -22)])
            team.westAfricaCurve(ink.pale, [(60.6, -22), (63.8, -19.8), (62.4, -17.6), (59.6, -19)])
            team.westAfricaDots(ink.ground, [(58, -24.6, 0.8), (62.8, -19.6, 0.5)])
            team.westAfricaLine(ink.roof, 0.9, [(56, -21), (59, -25.6), (57.4, -28)])
        }

        private static func wagon(_ team: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (left, width, color) in [(3.0, 11.0, ink.pale), (13, 11, ink.stone), (7.6, 11.6, ink.pale)] {
                team.westAfricaCurve(
                    color,
                    [
                        (left, -14), (left - 0.4, -19), (left + 2, left == 7.6 ? -26 : -22),
                        (left + width - 2, left == 7.6 ? -26 : -22), (left + width + 0.4, -19), (left + width, -14),
                    ])
            }
            team.westAfricaLine(ink.roof, 0.9, [(10, -24.6), (13, -23.4), (17, -24.6)])
            team.westAfricaLine(ink.westAfricaThatchShade, 1.5, [(24, -12.4), (36, -13.4), (47, -15)])
            team.westAfricaBox(ink.westAfricaThatch, 0, -16, 27, 3.4)
            team.westAfricaBox(ink.westAfricaThatchShade, 0, -13.4, 27, 1.8)
            team.westAfricaBoxes(
                ink.westAfricaThatchShade, [.westAfrica(8, -16, 0.9, 3), .westAfrica(17, -16, 0.9, 3)])
            let hub = CGPoint(x: 13, y: -8)
            team.westAfricaDots(ink.ground, [(hub.x, hub.y, 8)])
            team.westAfricaDots(ink.slope, [(hub.x, hub.y, 5.6)])
            for spoke in 0..<3 {
                let turn = travel * 33 / 8 + Double(spoke) * .pi / 3
                team.westAfricaLine(
                    ink.ground, 1,
                    [
                        (hub.x - cos(turn) * 6, hub.y - sin(turn) * 6), (hub.x, hub.y),
                        (hub.x + cos(turn) * 6, hub.y + sin(turn) * 6),
                    ])
            }
            team.westAfricaDots(ink.accent, [(hub.x, hub.y, 1.5)])
        }
    }
#endif
