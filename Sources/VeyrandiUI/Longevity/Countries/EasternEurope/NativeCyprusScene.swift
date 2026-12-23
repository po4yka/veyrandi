#if os(iOS)
    import SwiftUI

    enum NativeCyprusScene {
        static let headland: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), chalk = brush.lit(brush.sand, 0.4)
            context.sun(CGPoint(x: 126, y: 60), radius: 12, ink)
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
                brush.dim(chalk, 0.18),
                [(157, 54), (162, 41), (171, 43), (178, 51), (170, 62), (172, 76), (160, 84), (152, 78), (149, 62)])
            brush.shape(
                brush.dim(chalk, 0.36),
                [
                    (178, 51), (187, 56), (190, 70), (196, 80), (197, 94), (204, 104), (206, 118), (180, 118),
                    (184, 102),
                    (174, 90), (172, 76), (170, 62),
                ])
            brush.shape(
                brush.dim(chalk, 0.24),
                [(113, 104), (118, 96), (128, 92), (138, 98), (136, 110), (142, 118), (112, 118)])
            brush.shape(brush.dim(chalk, 0.5), [(148, 118), (150, 107), (157, 101), (164, 107), (167, 118)])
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
            ] { brush.shape(brush.dim(chalk, tone), corners) }
            brush.shape(brush.lit(chalk, 0.4), [(144, 74), (149, 62), (152, 78), (146, 94), (142.6, 84)])
            brush.line(brush.dim(chalk, 0.46), 0.9, [(160, 84), (158.4, 92), (162, 98)])
        }

        private static func sidekicks(_ brush: NativeEasternEuropeBrush, _ chalk: Color) {
            brush.shape(chalk, [(78, 118), (80, 104), (85, 96), (87, 86), (95, 81), (102, 88), (104, 100), (108, 118)])
            brush.shape(brush.lit(chalk, 0.55), [(80, 104), (85, 96), (87, 86), (95, 81), (93, 92), (88, 102)])
            brush.shape(
                brush.dim(chalk, 0.36), [(95, 81), (102, 88), (104, 100), (108, 118), (96, 118), (98, 104), (93, 92)])
            brush.line(brush.dim(chalk, 0.46), 0.9, [(88, 102), (91, 110), (88, 116)])
            let dark = brush.dim(brush.ink.mid, 0.4)
            brush.boulder(dark, 48, 119, 21, 11)
        }

        static let beach: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.water(top: 115, from: 8, ink)
            for (left, wide) in [(46.0, 25.0), (76, 34), (110, 98)] {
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
            let climb = 1 - pow(1 - travel, 2)
            for (index, spot) in [(0.0, 0.0, 1.22), (-17, 24, 1)].enumerated() {
                let flap = sin(travel * 17 + Double(index) * 0.5 + 2.5) * 0.62 + 0.4
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(41 + spot.0 + 42 * travel, 98 + spot.1 - 74 * climb, scale: spot.2)
                    .turned(-10 * (1 - travel), (0, 0))
                flamingo(brush, flap)
            }
        }

        private static func flamingo(_ brush: NativeEasternEuropeBrush, _ flap: Double) {
            let ink = brush.ink, rose = ink.roof.mix(with: ink.pale, by: 0.34)
            brush.wing(
                NativeEasternEuropeWing(root: (3, -1), span: 13 * flap + 2, chord: 6.4, sweep: -1),
                cover: brush.shade(ink.roof), flight: ink.ridge)
            brush.line(brush.shade(ink.roof), 1.3, [(-6, 0.4), (-14, 1.4), (-21, 1), (-23.4, -0.4)])
            brush.line(ink.roof, 1.3, [(-6, 1.4), (-14, 2.8), (-20, 3), (-22.6, 2)])
            brush.blob(
                rose, [(-10, 0.4), (-5, -3), (1, -3.8), (7, -2.8), (8.6, 0), (3.6, 2.8), (-3, 3.4), (-7.6, 2.4)])
            brush.blob(brush.dim(rose, 0.18), [(-8, 1.6), (-2, 1.4), (6, 1), (3.4, 2.8), (-3, 3.4)])
            brush.thread(rose, 2.4, [(5, -0.8), (9.4, 0.8), (13.6, -0.4), (16.6, -3), (20, -4)])
            brush.oval(rose, 18.4, -6, 4.6, 3.9)
            brush.shape(ink.pale, [(22.2, -5.6), (25.6, -4.4), (25.4, -2.2), (22, -2.6)])
            brush.shape(ink.deep, [(25.2, -4.6), (27, -2.8), (25.4, 0.8), (23.8, -1.6), (25, -2.4)])
            brush.oval(ink.deep, 20.6, -5, 0.9, 0.9)
            brush.wing(
                NativeEasternEuropeWing(root: (4, -0.6), span: 15 * flap, chord: 8.4, sweep: -3.4), cover: ink.roof,
                flight: ink.deep)
        }
    }
#endif
