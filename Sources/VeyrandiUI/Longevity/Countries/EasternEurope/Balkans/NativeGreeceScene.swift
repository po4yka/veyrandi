#if os(iOS)
    import SwiftUI

    enum NativeGreeceScene {
        static let hills: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(
                ink.haze, [(36, 131), (56, 108), (76, 84), (90, 72), (98, 74), (118, 92), (160, 104), (221, 100)])
            brush.shape(
                brush.dim(ink.haze, 0.14),
                [(90, 72), (98, 74), (118, 92), (140, 100), (118, 128), (100, 110), (96, 90)])
            brush.block(ink.pale, 88, 66, 8, 7)
            context.dome(92, base: 66, width: 6, height: 3.6, ink.mid)
            for (left, base) in [(72.0, 92.0), (78, 100), (64, 106), (96, 88)] {
                brush.shrub(left, base, 9, 3.6, ink.leaf.mix(with: ink.haze, by: 0.4))
            }
        }

        static let temple: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), marble = brush.lit(brush.sand, 0.36)
            rock(brush)
            for (left, top, wide) in [(107.0, 83.0, 106.0), (109, 80.4, 102), (111, 77.8, 98)] {
                brush.box(marble, left, top, wide, 1.7)
                brush.box(brush.dim(marble, 0.26), left, top + 1.7, wide, 0.9)
            }
            brush.box(brush.dim(marble, 0.5), 115, 46, 90, 32)
            for index in 0..<6 {
                brush.box(brush.dim(marble, 0.34), 123.4 + Double(index) * 13.4, 48, 4.6, 30)
            }
            brush.box(ink.deep, 154, 54, 12, 24)
            for index in 0..<8 { column(brush, 116.6 + Double(index) * 12.4, marble) }
            brush.box(marble, 111, 40.6, 98, 4)
            brush.box(brush.dim(marble, 0.26), 111, 44.4, 98, 1)
            brush.box(brush.dim(marble, 0.16), 111, 34.6, 98, 6)
            for index in 0..<15 {
                brush.box(marble, 111.4 + Double(index) * 6.8, 34.8, 3, 5.6)
                brush.box(brush.dim(marble, 0.36), 112.6 + Double(index) * 6.8, 35.6, 0.7, 4)
            }
            brush.box(marble, 108.6, 32, 102.8, 2.4)
            brush.box(brush.dim(marble, 0.3), 109.6, 34.2, 100.8, 0.9)
            pediment(brush, marble)
        }

        private static func column(_ brush: NativeEasternEuropeBrush, _ center: Double, _ marble: Color) {
            brush.drum(marble, (center, 78), 6.2, 29, top: 0.78)
            for side in [-1.0, 0.7] {
                brush.line(brush.dim(marble, 0.2), 0.7, [(center + side * 0.9, 50), (center + side, 77)])
            }
            brush.shape(
                marble, [(center - 2.4, 49.6), (center - 3.8, 47.4), (center + 3.8, 47.4), (center + 2.4, 49.6)])
            brush.box(marble, center - 4.2, 45.4, 8.4, 2.2)
            brush.box(brush.dim(marble, 0.26), center - 2.4, 49.4, 4.8, 0.8)
        }

        private static func pediment(_ brush: NativeEasternEuropeBrush, _ marble: Color) {
            brush.shape(marble, [(107, 32.4), (147, 19.6), (152, 21.4), (149, 24.6), (152.6, 27), (148, 32.4)])
            brush.shape(brush.dim(marble, 0.3), [(119, 31.6), (145.4, 23), (146, 26), (144, 31.6)])
            brush.shape(marble, [(213, 32.4), (183, 22.6), (178, 23.4), (180, 27), (174.6, 29.4), (176, 32.4)])
            brush.shape(brush.dim(marble, 0.3), [(202, 31.6), (184, 25.6), (184.6, 28.4), (181, 31.6)])
            brush.boulder(marble, 157, 32.4, 9, 3.4)
        }

        private static func rock(_ brush: NativeEasternEuropeBrush) {
            let stone = brush.dim(brush.sand, 0.16)
            brush.shape(
                stone, [(86, 131), (90, 116), (97, 108), (98, 96), (104, 86), (221, 85), (221, 131)])
            for (left, top, wide, tall) in [
                (100.0, 100.0, 15.0, 20.0), (122, 104, 18, 18), (150, 102, 14, 20), (176, 105, 18, 17),
                (200, 101, 16, 20),
            ].map({ ($0.0, $0.1, CGSize(width: $0.2, height: $0.3)) }).map({ ($0.0, $0.1, $0.2.width, $0.2.height) }) {
                brush.boulder(brush.dim(stone, 0.14), left, top + tall, wide * 1.3, tall)
            }
            let wall = brush.dim(brush.sand, 0.04)
            brush.shape(wall, [(100, 100), (103, 85.4), (221, 85.4), (221, 104), (160, 106)])
            brush.box(brush.lit(wall, 0.4), 102.4, 85.4, 119, 1.8)
            for index in 0..<6 {
                let left = 116 + Double(index) * 18
                brush.shape(brush.dim(wall, 0.2), [(left, 104), (left + 1.4, 88), (left + 5, 88), (left + 6.4, 104)])
            }
            for (left, top) in [(108.0, 92.0), (128, 95), (146, 91), (164, 97), (182, 92), (200, 96)] {
                brush.box(brush.dim(wall, 0.22), left, top, 5, 1)
            }
        }

        static let plaka: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), olive = ink.leaf.mix(with: ink.stone, by: 0.3)
            brush.land(brush.dim(olive, 0.3), [(60, 131), (78, 121), (110, 117), (160, 119), (221, 116)])
            for (center, tall) in [(102.0, 34.0), (148, 31), (155, 25), (213, 36)] {
                brush.spindle(center, 124, 7, tall)
            }
            for (left, top, wide) in [(106.0, 107.0, 25.0), (160, 104, 24), (189, 110, 21)] {
                brush.house(CGRect(x: left, y: top, width: wide, height: 130 - top), roof: 6, columns: 4, rows: 2)
                brush.box(ink.mid, left + wide * 0.3, 121, 4, 9)
                brush.box(ink.pale, left + wide * 0.26, 119.6, 5.8, 1.2)
            }
            brush.block(ink.pale, 132, 114, 17, 16)
            brush.box(ink.stone, 131, 112.8, 19, 1.6)
            brush.arch(ink.mid, 138, 130, 4.4, 9)
            brush.box(ink.deep, 143, 118, 2.4, 3.6)
            for (center, wide, tall) in [
                (84.0, 19.0, 21.0), (100, 15, 16), (152, 16, 18), (186, 15, 17), (215, 18, 19),
            ] {
                brush.tree(center, 130, wide, tall, olive)
            }
            context.ground(ink)
        }

        static func owl(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let climb = 1 - pow(1 - travel, 2), flap = sin(travel * 17 + 2.6) * 0.62 + 0.36
            let brush = NativeEasternEuropeBrush(context, ink)
                .moved(28 + 42 * travel, 108 - 72 * climb - flap * 1.6, scale: 0.94)
            let coat = ink.accent.mix(with: ink.deep, by: 0.22)
            wing(
                brush, NativeEasternEuropeWing(root: (6, -1), span: 14 * flap + 2, chord: 8, sweep: 9),
                brush.dim(coat, 0.3))
            brush.shape(brush.dim(coat, 0.2), [(-5, -2), (-14, -1), (-14.6, 2.6), (-5, 3.4)])
            for part in [-13.0, -10.4] { brush.line(ink.pale, 0.8, [(part, -0.6), (part - 0.2, 2.2)]) }
            brush.blob(coat, [(-8, 0), (-3, -4.4), (5, -4.6), (9, 0), (6, 5), (0, 6.4), (-6, 4.4)])
            brush.blob(ink.pale, [(0, 1), (5, 0), (7.4, 2.4), (4, 5.4), (0, 5.6), (-2.4, 3.6)])
            for (left, top) in [(0.6, 2.2), (3.4, 1.6), (2, 4), (5, 3.6)] { brush.oval(coat, left, top, 1.1, 1.5) }
            brush.blob(coat, [(3, -8), (6, -10.4), (12, -10.6), (15.4, -7), (15, -1), (11, 2), (5, 1), (2.4, -3)])
            brush.blob(brush.lit(coat, 0.5), [(5.4, -6), (9.4, -8), (13.6, -6.6), (13.4, -1), (9.6, 0.4), (5.8, -1)])
            brush.line(ink.pale, 1.2, [(5.4, -7.4), (9.6, -5.2), (13.8, -7.8)])
            for left in [5.6, 10.0] {
                brush.oval(ink.pale, left, -5.8, 4, 4)
                brush.oval(ink.deep, left + 1, -4.8, 2.1, 2.1)
            }
            brush.shape(ink.deep, [(9, -2.8), (10.4, -2.8), (9.7, -0.4)])
            wing(brush, NativeEasternEuropeWing(root: (1.6, -1.4), span: 17 * flap, chord: 9.4, sweep: -9), coat)
        }

        private static func wing(_ brush: NativeEasternEuropeBrush, _ wing: NativeEasternEuropeWing, _ color: Color) {
            brush.blob(
                brush.dim(color, 0.3),
                [
                    (-0.05, 0), (0.3, -0.2), (0.74, -0.24), (1.02, -0.02), (1.08, 0.3), (1, 0.56), (0.76, 0.82),
                    (0.4, 1), (-0.05, 1),
                ].map(wing.point))
            brush.blob(
                color,
                [
                    (-0.05, 0), (0.3, -0.2), (0.7, -0.22), (0.92, 0), (0.86, 0.34), (0.6, 0.56), (0.3, 0.66),
                    (-0.05, 0.7),
                ]
                .map(wing.point))
            for back in [0.18, 0.44] {
                brush.thread(
                    brush.ink.pale, 0.8, [(0.2, back), (0.5, back - 0.08), (0.8, back - 0.04)].map(wing.point))
            }
        }
    }
#endif
