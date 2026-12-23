#if os(iOS)
    import SwiftUI

    enum NativeMyanmarScene {
        static let plain: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze, .eastAsiaLand([(46, 132), (88, 96), (130, 84), (170, 86), (220, 76)]))
            context.eastAsiaFill(
                ink.eastAsiaGrove, .eastAsiaLand([(28, 132), (66, 112), (104, 103), (160, 100), (220, 98)]))
            for (center, base, height) in [(72.0, 113.0, 28.0), (94.0, 108.0, 20.0), (212.0, 104.0, 46.0)] {
                brick(&context, ink, CGPoint(x: center, y: base), height)
            }
            for (center, base, width) in [(58.0, 116.0, 16.0), (84.0, 114.0, 14.0), (106.0, 112.0, 20.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
        }

        private static func brick(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ height: Double
        ) {
            let profile = foot.eastAsiaProfile(
                [
                    (0.02, 1.0), (0.05, 0.8), (0.1, 0.68), (0.2, 0.6), (0.26, 0.48), (0.31, 0.37), (0.4, 0.36),
                    (0.4, 0.26), (0.49, 0.25), (0.49, 0.14), (0.58, 0.13), (0.58, 0.0),
                ], width: height, height: height)
            let shade = ink.roof.mix(with: ink.deep, by: 0.28)
            context.eastAsiaFill(ink.roof, .eastAsiaTurned(foot.x, profile))
            context.eastAsiaFill(shade, .eastAsiaShade(foot.x, profile, from: 0.3))
            for (share, half) in [(0.36, 0.41), (0.25, 0.5), (0.13, 0.59), (0.69, 0.11)] {
                context.eastAsiaFill(
                    ink.roof.mix(with: ink.pale, by: 0.4),
                    .box(foot.x - height * half, foot.y - height * share - 0.5, height * half * 2, 1))
            }
            context.eastAsiaFill(
                ink.deep, .eastAsiaArch(foot.x - height * 0.06, foot.y - height * 0.2, height * 0.12, height * 0.2))
        }

        static let temple: NativeCountryDrawing = { context, ink in
            for side in [-1.0, 1.0] { wing(&context, ink, side) }
            context.eastAsiaFill(ink.pale, .box(118, 82, 80, 34))
            context.eastAsiaFill(ink.stone, .box(177, 82, 21, 34))
            context.eastAsiaFill(ink.eastAsiaDusk, .box(116, 112, 84, 4), .box(117, 96.6, 82, 1))
            for column in [120.0, 128.4, 136.8, 171.0, 179.4, 187.8] {
                context.eastAsiaFill(ink.haze, .box(column - 1.4, 84, 1.3, 28))
                for top in [86.0, 100.0] {
                    context.eastAsiaFill(
                        ink.haze,
                        .polygon([(column + 0.4, top + 2.4), (column + 4, top - 2.6), (column + 7.6, top + 2.4)]))
                    context.eastAsiaFill(ink.ridge, .eastAsiaArch(column + 1.8, top, 4.4, 9))
                }
            }
            for (level, half) in [40.0, 34.0, 28.6, 24.0, 19.6].enumerated() {
                let top = 78 - Double(level) * 4.6
                context.eastAsiaFill(ink.pale, .box(158 - half, top, half * 2, 5))
                context.eastAsiaFill(ink.stone, .box(158 + half * 0.4, top, half * 0.6, 5))
                context.eastAsiaFill(ink.mid, .box(157 - half, top + 3.8, half * 2 + 2, 0.9))
                for merlon in stride(from: 158 - half + 6, to: 158 + half - 5, by: 4) {
                    context.eastAsiaFill(
                        merlon > 158 + half * 0.4 ? ink.stone : ink.pale, .box(merlon, top - 1.2, 2, 1.6))
                }
                for side in [-1.0, 1.0] {
                    let place = 158 + side * (half - 2.2)
                    let spire = [(0.4, top - 9), (0.9, top - 5.4), (2, top - 3.4), (2.2, top + 0.4)]
                    context.eastAsiaFill(side < 0 ? ink.pale : ink.stone, .eastAsiaTurned(place, spire))
                    context.eastAsiaFill(ink.accent, .eastAsiaTurned(place, [(0.4, top - 10.4), (0.9, top - 5.4)]))
                }
            }
            tower(&context, ink)
            porch(&context, ink)
        }
    }

    extension NativeMyanmarScene {
        private static func wing(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ side: Double) {
            let color = side < 0 ? ink.pale : ink.stone
            context.eastAsiaFill(
                color,
                .polygon([
                    (158 + side * 38, 90), (158 + side * 47, 93), (158 + side * 47, 97), (158 + side * 55, 100),
                    (158 + side * 55, 116), (158 + side * 38, 116),
                ]))
            context.eastAsiaLine(
                ink.mid,
                [
                    (158 + side * 40, 91.6), (158 + side * 47.6, 94), (158 + side * 47.6, 97.4),
                    (158 + side * 55.6, 100.4),
                ],
                width: 1.1)
            for place in [43.4, 51.0] {
                context.eastAsiaFill(ink.ridge, .eastAsiaArch(158 + side * place - 2, 102, 4, 10))
            }
            context.eastAsiaFill(
                ink.accent, .eastAsiaTurned(158 + side * 48, [(0.4, 84), (1, 88), (1.8, 90.4), (1.8, 94)]))
        }

        private static func tower(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let shade = ink.accent.mix(with: ink.deep, by: 0.2)
            let shaft = [
                (0.6, 25.0), (1.2, 30.0), (2.4, 34.0), (4.4, 36.6), (5.0, 38.4), (7.2, 41.0), (9.4, 46.0), (10.8, 52.0),
                (11.6, 59.6),
            ]
            context.eastAsiaFill(ink.accent, .eastAsiaTurned(158, shaft))
            context.eastAsiaFill(shade, .eastAsiaShade(158, shaft, from: 0.3))
            for (down, half) in [(41.0, 7.4), (44.6, 9.0), (48.2, 10.2), (51.8, 11.0), (55.4, 11.4)] {
                context.eastAsiaFill(shade, .box(158 - half, down, half * 2, 0.9))
            }
            for rib in [-0.56, -0.12, 0.3] {
                context.eastAsiaLine(
                    shade, [(158 + rib * 7, 41), (158 + rib * 10, 48), (158 + rib * 11.4, 59)], width: 0.9)
            }
            context.eastAsiaFill(
                ink.accent, .polygon([(152.6, 60), (152.6, 54), (158, 48.6), (163.4, 54), (163.4, 60)]))
            context.eastAsiaFill(ink.deep, .eastAsiaArch(156, 54, 4, 6))
            context.eastAsiaParasol(158, top: 15, height: 11, ink.accent)
        }

        private static func porch(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for (half, top) in [(15.0, 88.0), (12.0, 94.0)] {
                context.eastAsiaFill(ink.pale, .box(158 - half, top, half * 2, 116 - top))
                context.eastAsiaFill(ink.stone, .box(158 + half * 0.46, top, half * 0.54, 116 - top))
                context.eastAsiaFill(
                    ink.haze,
                    .polygon([
                        (158 - half - 2, top + 2), (158 - half * 0.6, top - 3), (158 - half * 0.3, top - 7),
                        (158, top - 13),
                        (158 + half * 0.3, top - 7), (158 + half * 0.6, top - 3), (158 + half + 2, top + 2),
                    ]))
                context.eastAsiaLine(
                    ink.mid, [(158 - half * 0.7, top + 0.6), (158, top - 7), (158 + half * 0.7, top + 0.6)], width: 1)
            }
            context.eastAsiaFill(ink.haze, .eastAsiaArch(152.4, 98, 11.2, 18))
            context.eastAsiaFill(ink.deep, .eastAsiaArch(154.2, 100, 7.6, 16))
            context.eastAsiaFill(ink.accent, .box(157.2, 106, 1.6, 6))
        }

        static let trees: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.62),
                .eastAsiaLand([(24, 132), (70, 121), (120, 115.4), (170, 115), (220, 114.6)]))
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.4),
                .polygon([(154, 116), (162, 116), (174, 130), (138, 130)]))
            for (center, base, height) in [(70.0, 128.0, 22.0), (204.0, 128.0, 27.0), (102.0, 127.0, 19.0)] {
                context.eastAsiaCrown(center, base: base, height: height, ink)
            }
            for (center, base, width) in [
                (86.0, 129.0, 13.0), (122.0, 126.0, 12.0), (188.0, 129.0, 13.0), (54.0, 130.0, 12.0),
            ] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
            context.ground(ink)
        }

        static func balloons(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (across, down, size) in [(200.0, 46.0, 0.44), (52.0, 98.0, 0.48)] {
                var far = context
                far.translateBy(x: across + 16 * travel * size, y: down - 34 * travel * size)
                far.scaleBy(x: size, y: size)
                balloon(&far, ink, 0)
            }
            var near = context
            near.translateBy(x: 66 + 44 * travel, y: 62 - 36 * travel)
            balloon(&near, ink, 0.6 + 0.4 * sin(travel * 60))
        }

        private static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ flame: Double) {
            for (half, color) in [(14.0, ink.roof), (9.6, ink.accent), (4.0, ink.roof)] {
                var gore = Path()
                gore.move(to: CGPoint(x: 0, y: -15))
                for side in [1.0, -1.0] {
                    let start = side > 0 ? -15.0 : 13.0, end = side > 0 ? 13.0 : -15.0
                    gore.addCurve(
                        to: CGPoint(x: side > 0 ? half * 0.24 : 0, y: end),
                        control1: CGPoint(x: side * half * 1.34, y: start + (side > 0 ? 0 : -7)),
                        control2: CGPoint(x: side * half * 1.34, y: end - (side > 0 ? 7 : 0)))
                    if side > 0 { gore.addLine(to: CGPoint(x: -half * 0.24, y: 13)) }
                }
                context.fill(gore, with: .color(color))
            }
            context.eastAsiaFill(ink.pale, .eastAsiaOval(0, -13.4, 9, 2.4))
            context.eastAsiaFill(ink.deep, .box(-3.6, 12.4, 7.2, 1.3))
            for side in [-1.0, 1.0] {
                context.eastAsiaLine(ink.deep, [(side * 3.2, 13), (side * 2.6, 20)], width: 0.8)
            }
            if flame > 0 { context.eastAsiaFill(ink.accent, .eastAsiaOval(0, 16.4, 1.8, 2 + 2 * flame)) }
            context.eastAsiaFill(ink.roof.mix(with: ink.deep, by: 0.4), .box(-3.6, 19.6, 7.2, 5.2))
            context.eastAsiaFill(ink.accent, .box(-4, 19.2, 8, 1.2))
        }
    }
#endif
