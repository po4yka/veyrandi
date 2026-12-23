#if os(iOS)
    import SwiftUI

    enum NativeMongoliaScene {
        static let rock: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .polygon([
                    (34, 132), (58, 108), (70, 92), (80, 88), (90, 76), (98, 78), (110, 66), (122, 70), (150, 60),
                    (182, 62), (198, 52), (208, 56), (220, 48), (220, 132),
                ]))
            context.eastAsiaFill(
                ink.slope,
                .polygon([(90, 76), (98, 78), (104, 92), (96, 108), (84, 108), (88, 92)]),
                .polygon([(198, 52), (208, 56), (220, 48), (220, 100), (196, 100), (204, 76)]))
            shell(&context, ink)
            trunk(&context, ink)
            slab(&context, ink)
        }

        private static func shell(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (80, 104), (83, 90), (90, 80), (98, 66), (107, 54), (116, 44), (124, 38), (131, 36.6), (136, 41),
                    (137, 56), (133, 74), (128, 90), (126, 104),
                ]))
            for (top, side, foot) in [
                ((126.0, 41.0), (104.0, 66.0), (86.0, 98.0)), ((129.0, 45.0), (112.0, 68.0), (97.0, 99.0)),
                ((131.0, 51.0), (119.0, 74.0), (108.0, 100.0)),
            ] {
                var groove = Path()
                groove.move(to: CGPoint(x: top.0, y: top.1))
                groove.addQuadCurve(
                    to: CGPoint(x: foot.0, y: foot.1), control: CGPoint(x: side.0, y: side.1))
                context.stroke(
                    groove, with: .color(ink.stone), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            }
            context.eastAsiaFill(
                ink.eastAsiaDusk,
                .polygon([
                    (131, 36.6), (136, 41), (137, 56), (133, 74), (128, 90), (126, 104), (118, 104), (123, 84),
                    (131, 62), (133, 48),
                ]))
        }

        private static func trunk(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(
                ink.haze,
                .polygon([
                    (124, 104), (128, 84), (132, 60), (135, 44), (150, 40), (186, 40), (192, 50), (200, 60), (207, 74),
                    (212, 88), (214, 104),
                ]))
            context.eastAsiaFill(
                ink.stone,
                .polygon([
                    (176, 41.4), (186, 40), (192, 50), (200, 60), (207, 74), (212, 88), (214, 104), (184, 104),
                    (188, 86), (180, 66),
                ]))
            context.eastAsiaFill(ink.stone, .polygon([(135, 46), (186, 40), (189, 45), (160, 53), (136, 54)]))
            context.eastAsiaLine(ink.eastAsiaDusk, [(152, 56), (148, 72), (151, 90)], width: 1.2)
            context.eastAsiaLine(ink.eastAsiaDusk, [(168, 53), (170, 68), (164, 84)], width: 1.2)
            context.eastAsiaLine(ink.eastAsiaDusk, [(196, 62), (194, 76), (199, 90)], width: 1.2)
        }

        private static func slab(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(
                ink.pale,
                .eastAsiaSoft([
                    (139, 46), (140, 33), (149, 21), (164, 13), (178, 9), (188, 12), (193, 24), (192, 37), (180, 42),
                    (158, 47),
                ]))
            context.eastAsiaFill(
                ink.stone,
                .eastAsiaSoft([
                    (182, 11), (190, 14), (193, 25), (191, 37), (180, 41.4), (158, 46.4), (142, 46), (146, 40),
                    (166, 36), (181, 30),
                ]))
            context.eastAsiaLine(ink.eastAsiaDusk, [(147, 33), (160, 27), (176, 24)], width: 1.1)
            context.eastAsiaLine(ink.eastAsiaDusk, [(156, 21), (166, 18), (175, 17)], width: 1)
            context.eastAsiaLine(ink.mid, [(140, 47.4), (160, 47.6), (181, 42), (190, 38.6)], width: 1.6)
        }

        static let steppe: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.eastAsiaGrove,
                .eastAsiaLand([(26, 132), (50, 114), (78, 100), (118, 95), (170, 92), (220, 88)]))
            for (center, base, height) in [(204.0, 94.0, 15.0), (213.0, 97.0, 19.0), (196.0, 96.0, 11.0)] {
                context.conifer(center, base: base, height: height, ink)
            }
            ger(&context, ink, CGPoint(x: 80, y: 115), width: 19)
            ger(&context, ink, CGPoint(x: 165, y: 99), width: 17)
            context.eastAsiaFill(
                ink.leaf, .eastAsiaLand([(18, 132), (54, 124), (104, 116), (160, 110), (220, 106)]))
        }

        static let camp: NativeCountryDrawing = { context, ink in
            ger(&context, ink, CGPoint(x: 184, y: 130), width: 62)
            for (left, height) in [(66.0, 5.0), (96.0, 4.0), (141.0, 5.0), (218.0, 6.0)] {
                for blade in 0..<3 {
                    context.eastAsiaLine(
                        ink.eastAsiaGrove, [(left, 130), (left - 2.4 + Double(blade) * 2.4, 130 - height)], width: 1)
                }
            }
            context.eastAsiaFill(
                ink.stone, .eastAsiaPad(124, 130, 9, 4), .eastAsiaPad(131, 130, 6, 2.6), .eastAsiaPad(80, 130, 7, 2.8))
            context.ground(ink)
        }

        private static func ger(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, width: Double
        ) {
            let half = width / 2, wall = width * 0.27, top = foot.y - wall, peak = top - width * 0.19
            context.eastAsiaFill(ink.pale, .box(foot.x - half, top, width, wall))
            context.eastAsiaFill(ink.stone, .box(foot.x + half * 0.42, top, half * 0.58, wall))
            context.eastAsiaFill(
                ink.haze,
                .eastAsiaSoft([
                    (foot.x - half * 1.2, top + 1), (foot.x - half * 0.62, top - width * 0.08),
                    (foot.x - half * 0.16, peak), (foot.x + half * 0.16, peak),
                    (foot.x + half * 0.62, top - width * 0.08), (foot.x + half * 1.2, top + 1), (foot.x, top + 1),
                ]))
            context.eastAsiaFill(
                ink.eastAsiaDusk,
                .polygon([
                    (foot.x + half * 0.14, peak + width * 0.02), (foot.x + half * 0.6, top - width * 0.07),
                    (foot.x + half * 1.02, top + 0.6), (foot.x + half * 0.46, top + 0.6),
                ]))
            gerTrim(&context, ink, foot, width: width)
        }

        private static func gerTrim(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, width: Double
        ) {
            let half = width / 2, wall = width * 0.27, top = foot.y - wall, peak = top - width * 0.17
            let belt = max(width * 0.022, 0.8)
            context.eastAsiaLine(
                ink.deep, [(foot.x + half * 0.12, peak), (foot.x + half * 0.12, peak - wall * 0.46)],
                width: max(width * 0.03, 0.9))
            context.eastAsiaFill(ink.roof, .eastAsiaOval(foot.x, peak, half * 0.46, width * 0.055))
            context.eastAsiaFill(
                ink.roof, .box(foot.x - half, top + wall * 0.62, width, belt),
                .box(foot.x - half * 1.04, top + 0.2, width * 1.04, belt * 1.3))
            if width > 40 {
                for mark in 0..<13 where abs(mark - 6) > 1 {
                    let left = foot.x - half + Double(mark) * width / 13 + 0.8
                    context.eastAsiaFill(
                        ink.accent,
                        .polygon([
                            (left, top + belt * 1.5), (left + 3.2, top + belt * 1.5),
                            (left + 1.6, top + belt * 1.5 + 2.6),
                        ]))
                }
                for side in [-1.0, 1.0] {
                    context.eastAsiaLine(
                        ink.stone,
                        [(foot.x + side * half * 0.18, peak + 2), (foot.x + side * half * 0.5, top - 0.6)], width: 0.9)
                }
            }
            context.eastAsiaFill(ink.roof, .box(foot.x - half * 0.25, top + wall * 0.06, half * 0.5, wall * 0.94))
            context.eastAsiaFill(
                ink.accent, .box(foot.x - half * 0.18, top + wall * 0.18, half * 0.16, wall * 0.82),
                .box(foot.x + half * 0.02, top + wall * 0.18, half * 0.16, wall * 0.82))
        }
    }

    extension NativeMongoliaScene {
        static func camel(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let distance = 62 * travel, wool = ink.accent.mix(with: ink.deep, by: 0.34)
            var local = context
            local.translateBy(x: 52 + distance, y: 130)
            for (shift, offset, color) in [
                (-8.0, 0.5, wool), (7.4, 0.56, wool), (-10.4, 0.0, ink.accent), (9.0, 0.06, ink.accent),
            ] {
                let step = NativeEastAsiaAnimals.step(distance, offset, stride: 15)
                NativeEastAsiaAnimals.leg(
                    &local, color, hip: CGPoint(x: shift, y: -14),
                    foot: CGPoint(x: shift + step.x, y: -1.2 - step.y * 2.4),
                    build: CGSize(width: 2.3, height: shift < 0 ? -1.1 : 0.9))
                local.eastAsiaFill(color, .eastAsiaOval(shift + step.x + 0.6, -0.9 - step.y * 2.4, 4, 1.8))
            }
            local.eastAsiaLine(wool, [(-13, -20), (-15.4, -14)], width: 1.1)
            local.eastAsiaFill(wool, .eastAsiaOval(-15.6, -13, 2, 3.4))
            local.eastAsiaFill(
                ink.accent,
                .eastAsiaSoft([
                    (-13.6, -15), (-15, -21.6), (-11, -25), (-10, -34), (-5.4, -36), (-2.4, -25.6), (1, -25.4),
                    (3, -36), (8, -35), (9.6, -25), (14, -21), (12.6, -13), (4, -11.6), (-6, -11.6),
                ]))
            local.eastAsiaFill(
                ink.accent,
                .eastAsiaSoft([
                    (8, -23), (14, -19), (17, -21), (17.4, -29), (18.4, -37), (23, -36), (22.6, -26), (21, -17),
                    (15, -11.6), (9, -13),
                ]))
            camelHead(&local, ink, wool)
        }

        private static func camelHead(_ local: inout GraphicsContext, _ ink: NativeCountryInk, _ wool: Color) {
            local.eastAsiaFill(
                wool,
                .eastAsiaSoft([(10, -14), (15, -12), (20.6, -16), (22.8, -27), (20, -25), (16, -17)]),
                .eastAsiaSoft([(-10.4, -29), (-9, -34.6), (-5.4, -35.4), (-3.6, -29), (-7, -30.6)]),
                .eastAsiaSoft([(2, -29), (3.6, -35), (7.6, -34.6), (9, -28.6), (5.6, -30.6)]))
            local.eastAsiaFill(
                ink.accent,
                .eastAsiaSoft([
                    (17.6, -33), (18.6, -39), (24, -38.6), (28.6, -35.6), (31, -32), (28.6, -30), (23, -30.6),
                ]))
            local.eastAsiaFill(
                wool, .eastAsiaSoft([(17.4, -36), (19, -40.6), (23, -39.6), (21, -37)]),
                .polygon([(18.6, -38), (17, -41), (20.4, -39.4)]))
            local.eastAsiaLine(wool, [(26, -31.4), (29.6, -31.8)], width: 0.8)
            local.disc(CGPoint(x: 23.6, y: -35.8), 0.8, ink.deep)
            local.eastAsiaFill(ink.roof, .polygon([(-3.6, -26.4), (2.4, -26.4), (3.6, -14.4), (-5, -14.4)]))
            local.eastAsiaFill(
                ink.pale, .polygon([(-4.4, -20), (3, -20), (3.2, -18.4), (-4.6, -18.4)]),
                .polygon([(-4.9, -15.8), (3.5, -15.8), (3.6, -14.4), (-5, -14.4)]))
            local.eastAsiaLine(ink.roof, [(23, -31), (22, -37.6)], width: 0.9)
        }
    }
#endif
