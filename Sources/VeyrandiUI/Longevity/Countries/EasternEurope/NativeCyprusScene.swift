#if os(iOS)
    import SwiftUI

    enum NativeCyprusScene {
        static let headland: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), chalk = brush.lit(brush.sand, 0.4)
            context.sun(CGPoint(x: 100, y: 48), radius: 12, ink)
            brush.shape(ink.slope, [(20, 130), (36, 100), (221, 100), (221, 130)])
            brush.shape(brush.lit(ink.slope, 0.3), [(35.6, 101), (36, 100), (221, 100), (221, 102)])
            brush.shape(
                chalk, [(168, 106), (178, 84), (188, 70), (200, 60), (221, 54), (221, 112), (168, 112)])
            for (left, top, wide) in [(180.0, 90.0, 9.0), (190, 78, 10), (202, 72, 8), (196, 92, 12), (210, 84, 10)] {
                brush.shape(
                    brush.dim(chalk, 0.2),
                    [(left, top), (left + wide, top - 5), (left + wide * 0.8, top + 14), (left + wide * 0.3, top + 18)])
            }
            brush.shape(ink.leaf, [(184, 73), (196, 59), (208, 53), (221, 49), (221, 60), (206, 62), (196, 68)])
            for (left, base) in [(194.0, 64.0), (204, 58), (212, 55)] { brush.shrub(left, base, 11, 5) }
        }

        private static func shade(_ chalk: Color, _ ink: NativeCountryInk, _ share: Double) -> Color {
            chalk.mix(with: ink.roof.mix(with: ink.deep, by: 0.56), by: share)
        }

        static let rock: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), chalk = brush.lit(brush.sand, 0.12)
            brush.shape(
                chalk,
                [
                    (112, 118), (113, 104), (118, 96), (119, 82), (127, 74), (131, 63), (143, 56), (150, 46), (162, 41),
                    (171, 43), (178, 51), (187, 56), (190, 70), (196, 80), (197, 94), (204, 104), (206, 118),
                ])
            brush.shape(
                brush.lit(chalk, 0.55),
                [
                    (119, 82), (127, 74), (131, 63), (143, 56), (150, 46), (162, 41), (157, 54), (149, 62), (144, 74),
                    (133, 80), (128, 92),
                ])
            brush.shape(
                shade(chalk, ink, 0.18),
                [(157, 54), (162, 41), (171, 43), (178, 51), (170, 62), (172, 76), (160, 84), (152, 78), (149, 62)])
            brush.shape(
                shade(chalk, ink, 0.36),
                [
                    (178, 51), (187, 56), (190, 70), (196, 80), (197, 94), (204, 104), (206, 118), (180, 118),
                    (184, 102),
                    (174, 90), (172, 76), (170, 62),
                ])
            brush.shape(
                shade(chalk, ink, 0.24),
                [(113, 104), (118, 96), (128, 92), (138, 98), (136, 110), (142, 118), (112, 118)])
            brush.shape(shade(chalk, ink, 0.5), [(148, 118), (150, 107), (157, 101), (164, 107), (167, 118)])
            facets(brush, chalk)
            for (left, base) in [(151.0, 47.4), (166, 42.4)] { brush.shrub(left, base, 8, 3) }
            sidekicks(brush, chalk)
        }

        private static func facets(_ brush: NativeEasternEuropeBrush, _ chalk: Color) {
            for (tone, corners) in [
                (0.1, [(152.0, 78.0), (160, 84), (157, 101), (150, 107), (146, 94)]),
                (0.06, [(138, 98), (146, 94), (150, 107), (148, 118), (142, 118), (136, 110)]),
                (0.26, [(174, 90), (184, 102), (180, 118), (167, 118), (164, 107), (169, 98)]),
                (0.46, [(186, 74), (190, 70), (196, 80), (197, 94), (191, 88)]),
                (0.44, [(133, 80), (139, 88), (136, 97), (135.6, 88.6)]),
            ] { brush.shape(shade(chalk, brush.ink, tone), corners) }
            brush.shape(brush.lit(chalk, 0.4), [(144, 74), (149, 62), (152, 78), (146, 94), (142.6, 84)])
            brush.line(shade(chalk, brush.ink, 0.46), 0.9, [(160, 84), (158.4, 92), (162, 98)])
        }

        private static func sidekicks(_ brush: NativeEasternEuropeBrush, _ chalk: Color) {
            brush.shape(chalk, [(78, 118), (80, 104), (85, 96), (87, 86), (95, 81), (102, 88), (104, 100), (108, 118)])
            brush.shape(brush.lit(chalk, 0.55), [(80, 104), (85, 96), (87, 86), (95, 81), (93, 92), (88, 102)])
            brush.shape(
                shade(chalk, brush.ink, 0.36),
                [(95, 81), (102, 88), (104, 100), (108, 118), (96, 118), (98, 104), (93, 92)])
            brush.line(shade(chalk, brush.ink, 0.46), 0.9, [(88, 102), (91, 110), (88, 116)])
        }

        static let beach: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.water(top: 115, from: 8, ink)
            for (left, wide) in [(76.0, 34.0), (110, 98)] {
                for index in 0..<Int(wide / 7) {
                    brush.oval(ink.pale, left + Double(index) * 7, 113.4 + Double(index % 3) * 0.5, 8.4, 3.2)
                }
            }
            brush.ripples([(34, 122, 14), (72, 121, 15), (104, 120.4, 16), (54, 126.4, 14)])
            let sand = brush.dim(brush.sand, 0.06)
            brush.land(ink.pale, [(92, 130.4), (120, 124.6), (156, 121.6), (190, 117), (221, 108)])
            brush.land(brush.dim(sand, 0.24), [(97, 131), (124, 126), (160, 123), (194, 118.6), (221, 110.4)])
            brush.land(sand, [(110, 131), (136, 127), (170, 124.6), (200, 120), (221, 113)])
            for (left, top, size) in [
                (134.0, 126.6, 3.0), (146, 125.4, 4), (158, 126.4, 3), (170, 123.4, 4.4), (181, 125.4, 3.4),
                (190, 120.8, 4), (152, 122.8, 2.6), (124, 126.8, 2.6),
            ] {
                brush.oval(brush.dim(ink.stone, 0.24), left, top, size * 1.5, size)
                brush.oval(ink.pale, left + size * 0.2, top + size * 0.1, size * 0.8, size * 0.42)
            }
            brush.shrub(192, 129.4, 16, 9)
            brush.shrub(203, 129.4, 19, 14, brush.dim(ink.leaf, 0.12))
            context.ground(ink)
        }

        static func flamingos(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink), lead = 42 + 21 * travel
            flamingo(brush.moved(lead - 25, 121.4, scale: 0.74), travel * 7.6 + 1.4, feeding: true)
            flamingo(brush.moved(lead, 127, scale: 0.94), travel * 7.6, feeding: false)
        }

        private static func flamingo(_ brush: NativeEasternEuropeBrush, _ phase: Double, feeding: Bool) {
            let ink = brush.ink, rose = ink.roof.mix(with: ink.pale, by: 0.4).mix(with: ink.accent, by: 0.16)
            for (index, tone) in [brush.dim(ink.roof, 0.24), ink.roof].enumerated() {
                let turn = phase + Double(index) * .pi, step = cos(turn) * 3, lift = max(0, sin(turn)) * 2.4
                brush.line(tone, 1.4, [(-0.6, -20), (step * 0.5 - 1.8, -10.6 - lift), (step, -lift)])
                brush.line(ink.pale, 0.8, [(step - 3, 0.2), (step + 3.4, 0.2)])
            }
            let nod = sin(phase * 2) * 0.7
            let neck: [(Double, Double)] =
                feeding
                ? [(5, -25), (10.6, -26), (14.4, -20), (13, -12), (14.6, -6.4 + nod)]
                : [(5, -24.6), (10.4, -27), (10, -33), (6.8 + nod, -38), (8.8 + nod, -43), (12.6 + nod, -44)]
            brush.shape(ink.deep, [(-13.6, -19), (-8, -23.4), (-3, -20.6)])
            brush.blob(rose, [(-10, -21.4), (-6, -26.6), (1, -28.4), (7.4, -26.2), (8, -22.4), (3, -19), (-4, -18.8)])
            brush.thread(rose, 2.8, neck)
            brush.blob(ink.roof, [(-11, -20.6), (-6, -25.6), (2, -26.6), (5, -23.4), (-1, -20.6)])
            if feeding {
                head(brush.moved(14.8, -5.4 + nod).turned(74, (0, 0)), rose)
            } else {
                head(brush.moved(13.4 + nod, -44), rose)
            }
        }

        private static func head(_ brush: NativeEasternEuropeBrush, _ rose: Color) {
            brush.oval(rose, -2.6, -2.3, 5.4, 4.6)
            brush.shape(brush.ink.pale, [(1.8, -1.8), (5.4, 0.2), (4.8, 2.4), (1.4, 1.8)])
            brush.shape(brush.ink.deep, [(5.2, 0), (6.4, 2.6), (4.6, 5.8), (3.4, 2.2)])
            brush.oval(brush.ink.deep, 0, -1.2, 1, 1)
        }
    }
#endif
