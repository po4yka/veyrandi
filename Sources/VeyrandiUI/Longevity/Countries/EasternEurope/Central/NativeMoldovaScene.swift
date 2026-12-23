#if os(iOS)
    import SwiftUI

    enum NativeMoldovaScene {
        static let valley: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.fluff(60, 44, 27)
            brush.land(ink.haze, [(26, 131), (50, 112), (80, 96), (120, 88), (170, 86), (221, 84)])
            brush.land(
                ink.leaf.mix(with: ink.haze, by: 0.4), [(34, 131), (64, 114), (100, 106), (150, 102), (221, 100)])
            church(brush)
        }

        private static func church(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, copper = ink.accent
            brush.block(ink.pale, 170, 46, 36, 26)
            brush.panes(CGRect(x: 175, y: 52, width: 27, height: 11), columns: 5, rows: 1, arched: true)
            brush.box(ink.stone, 169, 66, 38, 1.4)
            brush.tiles(ink.ridge, CGRect(x: 170, y: 37, width: 36, height: 9), inset: 7)
            brush.block(ink.pale, 182, 27, 12, 11)
            brush.panes(CGRect(x: 184, y: 29, width: 8, height: 7), columns: 3, rows: 1, arched: true)
            brush.box(ink.stone, 180.8, 26, 14.4, 1.6)
            brush.onion(copper, 188, 26.4, 13, 12)
            brush.cross(188, 15, 6)
            brush.block(ink.pale, 153, 34, 14, 38)
            brush.arch(ink.deep, 160, 52, 5.4, 11)
            brush.arch(ink.ridge, 160, 71, 5, 9)
            for top in [32.6, 55] { brush.box(ink.stone, 151.8, top, 16.4, 1.7) }
            brush.shape(ink.ridge, [(152, 33), (160, 23), (168, 33)])
            brush.shape(brush.shade(ink.ridge), [(162, 33), (160, 23), (168, 33)])
            brush.onion(copper, 160, 24.6, 7, 7)
            brush.cross(160, 18.4, 5)
        }

        static let ridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), chalk = brush.lit(brush.sand, 0.24)
            brush.shape(
                chalk,
                [
                    (70, 116), (76, 106), (82, 98), (92, 90), (96, 82), (112, 80), (130, 76), (146, 71), (170, 70),
                    (221, 68),
                    (221, 116),
                ])
            brush.land(
                ink.leaf, [(148, 73), (160, 69.6), (190, 68.6), (221, 66), (221, 66)].map { ($0.0, $0.1) }.dropLast())
            brush.shape(chalk, [(142, 75), (148, 73), (221, 70.6), (221, 116), (142, 116)])
            for (left, top, wide, rise) in [
                (88.0, 90.0, 133.0, 13.0), (82, 98, 139, 12), (76, 106, 145, 10),
            ].map({ ($0.0, $0.1, ($0.2, $0.3)) }).map({ ($0.0, $0.1, $0.2.0, $0.2.1) }) {
                brush.shape(
                    brush.dim(chalk, 0.17),
                    [(left, top), (left + wide, top - rise), (left + wide, top - rise + 3), (left + 1, top + 2.6)])
                brush.line(brush.lit(chalk, 0.6), 0.9, [(left, top - 0.4), (left + wide, top - rise - 0.4)])
            }
            for (left, top, tall) in [(104.0, 82.0, 30.0), (131, 78, 34), (158, 74, 38), (186, 72, 40), (209, 72, 38)] {
                brush.shape(
                    brush.dim(chalk, 0.3),
                    [
                        (left, top), (left + 5, top - 0.6), (left + 3.4, top + tall * 0.4), (left + 7, top + tall),
                        (left - 2, top + tall),
                    ])
            }
            caves(brush, chalk)
            belfry(brush)
            for (left, base, wide) in [
                (112.0, 116.0, 18.0), (140, 115, 15), (168, 116, 20), (194, 114, 18), (84, 116, 14),
            ] {
                brush.shrub(left, base, wide, wide * 0.4)
            }
        }

        private static func caves(_ brush: NativeEasternEuropeBrush, _ chalk: Color) {
            for (left, base, count) in [
                (114.0, 95.0, 2), (138, 92.4, 3), (166, 90, 2), (194, 87.6, 2), (120, 107, 1), (145, 104.6, 2),
                (173, 102, 2),
            ] {
                for index in 0..<count {
                    let center = left + Double(index) * 6.4
                    brush.arch(brush.lit(chalk, 0.6), center, base, 5, 7)
                    brush.arch(brush.ink.deep, center, base, 3.4, 5.8)
                }
            }
        }

        private static func belfry(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink
            brush.block(ink.pale, 98, 61, 13, 21)
            brush.arch(ink.stone, 104, 79, 7.4, 14)
            brush.arch(ink.deep, 104, 79, 5.2, 12)
            brush.oval(ink.accent, 102.4, 70, 3.2, 3)
            brush.box(ink.stone, 96.8, 60, 15.4, 1.7)
            brush.shape(ink.ridge, [(96.8, 60.4), (104.5, 50), (112.2, 60.4)])
            brush.shape(brush.shade(ink.ridge), [(106, 60.4), (104.5, 50), (112.2, 60.4)])
            brush.cross(104.5, 50.6, 6)
        }

        static let vineyard: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.mid,
                [
                    (12, 131), (40, 119), (80, 115.6), (140, 115), (221, 111.6), (221, 116), (150, 119), (100, 121),
                    (70, 131),
                ])
            brush.ripples([(62, 118.4, 14), (110, 117.4, 15), (168, 115.6, 16)])
            brush.land(brush.dim(ink.leaf, 0.36), [(44, 131), (74, 123.6), (120, 120), (170, 118), (221, 115)])
            for (row, size) in [8.4, 10.6].enumerated() {
                let first = [92.0, 78][row], base = [122.4, 126.4][row]
                for index in 0..<Int((221 - first) / size) + 1 {
                    let left = first + Double(index) * size, lift = (left - 80) * [0.036, 0.016][row]
                    brush.line(
                        ink.deep, 0.8,
                        [(left + size * 0.4, base - lift), (left + size * 0.4, base - lift - size * 0.7)])
                    brush.shrub(left, base - lift - 0.6, size * 0.96, size * 0.56)
                    brush.oval(ink.roof, left + size * 0.5, base - lift - size * 0.32, size * 0.17, size * 0.24)
                }
            }
            brush.shape(brush.sand, [(18, 130), (34, 126.4), (221, 125.4), (221, 130)])
            brush.shape(brush.dim(brush.sand, 0.2), [(26, 128.2), (221, 127.4), (221, 128.2), (26, 129)])
            context.ground(ink)
        }

        static func cart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let phase = travel * 22
            let brush = NativeEasternEuropeBrush(context, ink).moved(20 + 48 * travel, 128.6),
                wood = brush.dim(ink.roof, 0.24)
            brush.moved(33, 0, scale: 0.84).horse(ink.stone, ink.ridge, phase: phase, reach: 2.6)
            brush.line(brush.shade(wood), 1.2, [(24, -8), (52, -11)])
            brush.line(ink.deep, 0.9, [(47, -17.4), (52.6, -11)])
            for (center, middle) in [(13.2, -23.2), (6.6, -15.6), (19.8, -15.6)] { brush.cask(center, middle, 5.6) }
            brush.shape(wood, [(-1, -12), (27, -12), (25, -7), (1, -7)])
            brush.line(brush.lit(wood, 0.3), 0.8, [(0.4, -10), (25.8, -10)])
            for post in [-0.4, 8, 17, 26] { brush.line(brush.shade(wood), 1, [(post, -8), (post, -14)]) }
            brush.wheel(4.6, 0, radius: 4.4, spokes: 3, turn: travel * 11)
            brush.wheel(22, 0, radius: 4.4, spokes: 3, turn: travel * 11)
        }
    }
#endif
