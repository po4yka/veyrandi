#if os(iOS)
    import SwiftUI

    enum NativeTurkeyScene {
        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), far = brush.sand.mix(with: ink.haze, by: 0.34)
            brush.shape(
                ink.haze, [(38, 131), (62, 104), (76, 96), (112, 95), (124, 102), (150, 104), (221, 96), (221, 131)])
            brush.shape(brush.lit(ink.haze, 0.3), [(62, 104), (76, 96), (112, 95), (124, 102), (104, 100), (80, 101)])
            brush.shape(
                far,
                [
                    (120, 124), (132, 104), (140, 96), (146, 80), (154, 70), (158, 54), (166, 46), (170, 34), (180, 28),
                    (188, 34), (192, 48), (202, 56), (206, 72), (214, 80), (221, 84), (221, 124),
                ])
            brush.shape(
                brush.dim(far, 0.2),
                [
                    (180, 28), (188, 34), (192, 48), (202, 56), (206, 72), (214, 80), (221, 84), (221, 124), (186, 124),
                    (190, 96), (182, 78), (186, 58), (178, 44),
                ])
            brush.shape(
                brush.lit(far, 0.4),
                [
                    (146, 80), (154, 70), (158, 54), (166, 46), (170, 34), (176, 30), (174, 46), (166, 60), (160, 76),
                    (150, 92),
                ])
            for (left, top) in [
                (173.0, 40.0), (180, 46), (168, 56), (177, 58), (186, 62), (162, 70), (172, 72), (182, 74), (194, 72),
                (156, 84), (167, 86), (178, 88), (190, 86), (201, 84), (150, 96), (162, 99),
            ] { brush.arch(brush.dim(far, 0.56), left, top + 4, 2.6, 4) }
        }

        private struct Cone {
            let center: Double, base: Double, width: Double, height: Double
        }

        private static func chimney(_ brush: NativeEasternEuropeBrush, _ cone: Cone) {
            let rock = brush.sand, wide = cone.width, top = cone.base - cone.height
            func edge(_ side: Double) -> [(Double, Double)] {
                [(0.56, 0.0), (0.41, 0.1), (0.3, 0.26), (0.22, 0.46), (0.165, 0.68), (0.14, 0.86)].map { out, rise in
                    (cone.center + side * out * wide, cone.base - cone.height * rise)
                }
            }
            func inner(_ part: Double) -> [(Double, Double)] {
                edge(1).map { (cone.center + ($0.0 - cone.center) * part, $0.1) }
            }
            brush.shape(rock, edge(-1) + edge(1).reversed())
            brush.shape(
                brush.lit(rock, 0.44),
                edge(-1) + edge(-1).map { (cone.center + ($0.0 - cone.center) * 0.46, $0.1) }.reversed())
            brush.shape(brush.dim(rock, 0.24), inner(0.24) + edge(1).reversed())
            for (foot, neck) in [(-0.2, -0.05), (0.16, 0.05)] {
                brush.thread(
                    brush.dim(rock, 0.36), 0.8,
                    [
                        (cone.center + wide * neck, cone.base - cone.height * 0.74),
                        (cone.center + wide * neck * 1.6, cone.base - cone.height * 0.4),
                        (cone.center + wide * foot, cone.base - cone.height * 0.08),
                    ])
            }
            let cap = brush.dim(rock.mix(with: brush.ink.roof, by: 0.24), 0.56), lip = cone.base - cone.height * 0.82
            let lean = wide * (Int(cone.center) % 2 == 0 ? 0.05 : -0.06), half = wide * (cone.height > 60 ? 0.24 : 0.3)
            let outline = [
                (-half * 0.8, lip + 0.6), (-half, lip - 2.4), (-half * 0.5, top + 3), (lean, top),
                (half * 0.56, top + 3.6),
                (half, lip - 1.6), (half * 0.74, lip + 0.6),
            ].map { (cone.center + $0.0, $0.1) }
            brush.shape(cap, outline)
            brush.shape(
                brush.lit(cap, 0.26), [outline[1], outline[2], outline[3], (cone.center - half * 0.1, lip - 3)])
            brush.shape(
                brush.dim(cap, 0.34),
                [outline[3], outline[4], outline[5], outline[6], (cone.center + half * 0.3, lip - 2)])
        }

        private static func door(_ brush: NativeEasternEuropeBrush, _ center: Double, _ base: Double, _ width: Double) {
            brush.arch(brush.lit(brush.sand, 0.6), center, base, width * 1.5, width * 2.1)
            brush.arch(brush.ink.deep, center, base, width, width * 1.8)
        }

        static let chimneys: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(brush.dim(brush.sand, 0.16), [(40, 131), (66, 118), (100, 110), (150, 108), (221, 106)])
            for cone in [
                Cone(center: 88, base: 122, width: 24, height: 38), Cone(center: 129, base: 120, width: 26, height: 58),
                Cone(center: 191, base: 120, width: 30, height: 60),
                Cone(center: 110, base: 124, width: 32, height: 74),
                Cone(center: 214, base: 124, width: 34, height: 76),
                Cone(center: 151, base: 125, width: 34, height: 66),
                Cone(center: 171, base: 125, width: 30, height: 48),
            ] { chimney(brush, cone) }
            for (center, base, wide) in [
                (110.0, 123.0, 5.0), (108.6, 99.0, 3.0), (151, 124, 5.6), (149, 104, 3), (155, 96, 2.6),
                (170, 124, 4.4),
                (213, 122, 5), (211, 96, 3), (88, 121, 4), (190, 104, 3),
            ] { door(brush, center, base, wide) }
        }

        static let valley: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(brush.lit(brush.sand, 0.1), [(16, 131), (50, 122.6), (100, 122), (160, 123), (221, 121)])
            for (center, tall) in [(66.0, 22.0), (73, 28), (132, 24), (187, 22), (194, 28)] {
                brush.spindle(center, 126, 6.4, tall)
            }
            for (left, base, wide) in [
                (80.0, 127.0, 15.0), (118, 127, 13), (138, 128, 15), (160, 128, 12), (200, 127, 19),
            ] {
                brush.shrub(left, base, wide, wide * 0.44)
            }
            brush.shape(
                brush.lit(brush.sand, 0.56),
                [(94, 130), (104, 125), (111, 122.6), (114, 122.6), (112, 126), (112, 130)])
            for (left, base) in [(52.0, 127.4), (175, 128)] {
                brush.boulder(brush.dim(brush.sand, 0.2), left, base, 11, 5)
            }
            context.ground(ink)
        }

        static func balloons(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let climb = 1 - pow(1 - travel, 2)
            let base = NativeEasternEuropeBrush(context, ink)
            balloon(base.moved(92 + 54 * travel, 46 - 8 * climb, scale: 0.5), [ink.mid, ink.pale], travel)
            balloon(base.moved(64 + 56 * travel, 72 - 42 * climb, scale: 0.66), [ink.roof, ink.pale], travel + 0.4)
            balloon(base.moved(28 + 60 * travel, 119 - 69 * climb), [ink.accent, ink.pale], travel)
        }

        private static func balloon(_ brush: NativeEasternEuropeBrush, _ tints: [Color], _ travel: Double) {
            let ink = brush.ink
            func rim(_ part: Double) -> [(Double, Double)] {
                (0...10).map { step in
                    let turn = Double(step) / 10
                    let wide = turn < 0.62 ? sin(turn / 0.62 * .pi / 2) : 1 - 0.78 * pow((turn - 0.62) / 0.38, 1.5)
                    return (part * 13 * wide, -34 + 29 * turn)
                }
            }
            for (index, part) in [1.0, 0.72, 0.4, 0.13].enumerated() {
                brush.shape(tints[index % 2], rim(-part) + rim(part).reversed())
            }
            brush.shape(ink.deep.mix(with: tints[0], by: 0.7), rim(0.72) + rim(1).reversed())
            brush.shape(brush.dim(tints[1], 0.2), rim(0.4) + rim(0.72).reversed())
            brush.box(tints[0], -3.2, -5.6, 6.4, 1.4)
            for side in [-1.0, 1] { brush.line(ink.deep, 0.8, [(side * 2.6, -4.4), (side * 2.2, 1)]) }
            let flame = 1.6 + abs(sin(travel * 31)) * 1.8
            brush.shape(ink.accent, [(-1, -0.4), (0, -0.4 - flame), (1, -0.4)])
            brush.box(brush.dim(ink.roof, 0.4), -3, 0.6, 6, 4.4)
            brush.box(brush.lit(ink.roof, 0.3), -3.4, 0.4, 6.8, 1.1)
        }
    }
#endif
