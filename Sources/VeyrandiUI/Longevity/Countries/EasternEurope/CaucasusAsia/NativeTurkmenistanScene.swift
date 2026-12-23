#if os(iOS)
    import SwiftUI

    enum NativeTurkmenistanScene {
        static let desert: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 92, y: 44), radius: 12, ink)
            brush.land(ink.haze, [(36, 131), (62, 112), (96, 104), (140, 106), (180, 98), (221, 94)])
            let far = brush.sand.mix(with: ink.haze, by: 0.4)
            brush.land(far, [(28, 131), (56, 116), (90, 110), (124, 113), (170, 108), (221, 106)])
        }

        static let minaret: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), brick = brush.clay
            func wide(_ top: Double) -> Double { 7 + 17 * (top - 10) / 106 }
            brush.shape(brush.dim(brick, 0.3), [(114, 119), (117, 113), (147, 113), (151, 119)])
            brush.drum(brick, (132, 116), 24, 106, top: 0.29)
            for index in 0..<16 {
                let top = 15 + Double(index) * 6.2 + pow(Double(index), 1.2) * 0.2
                brush.band(brush.dim(brick, 0.24), (132, top), wide(top), 1.3, sag: 0.8)
                if index % 2 == 1 {
                    let count = 3 + index / 4
                    for step in 0..<count {
                        let center = 132 + wide(top) * ((Double(step) + 0.5) / Double(count) - 0.5) * 0.9
                        brush.shape(
                            brush.lit(brick, 0.5),
                            [
                                (center - 1.2, top - 2.2), (center, top - 3.8), (center + 1.2, top - 2.2),
                                (center, top - 0.7),
                            ])
                    }
                }
            }
            for top in [38.0, 66, 94] { brush.band(ink.mid, (132, top), wide(top), 2.6, sag: 0.8) }
            brush.box(ink.deep, 131, 28, 1.6, 3.6)
            brush.box(brush.dim(ink.roof, 0.5), 127.6, 8.6, 8.8, 1.8)
            for left in [128.4, 131.4, 134.4] { brush.box(brush.dim(ink.roof, 0.5), left, 6, 1.1, 3) }
            mausoleum(brush, brick)
        }

        private static func mausoleum(_ brush: NativeEasternEuropeBrush, _ brick: Color) {
            let ink = brush.ink, tile = ink.mid.mix(with: ink.leaf, by: 0.22)
            brush.block(brick, 164, 86, 48, 32)
            brush.box(brush.lit(brick, 0.4), 162.6, 84.6, 50.8, 1.8)
            for center in [169.4, 206] {
                brush.pointed(brush.dim(brick, 0.24), center, 114, 7, 20)
                brush.pointed(brush.dim(brick, 0.4), center + 0.7, 114, 4.8, 16)
            }
            brush.block(brick, 175, 78, 25, 40)
            brush.box(tile, 176.6, 80, 21.8, 2.6)
            brush.pointed(brush.lit(brick, 0.4), 187.5, 118, 19, 33)
            brush.pointed(brush.dim(brick, 0.4), 187.5, 118, 16, 30)
            brush.pointed(ink.deep, 187.5, 118, 8, 16)
            brush.drum(brick, (187.5, 78), 36, 17)
            for index in 0..<7 {
                let center = 172.6 + Double(index) * 5
                brush.pointed(brush.dim(brick, index > 4 ? 0.44 : 0.3), center, 76.4, 3.6, 12)
            }
            brush.box(tile, 168.6, 60, 37.8, 2)
            brush.shape(tile, [(167, 61), (187.5, 24), (208, 61)])
            brush.shape(brush.lit(tile, 0.24), [(170, 61), (187.5, 24), (179, 61)])
            brush.shape(brush.shade(tile), [(194, 61), (187.5, 24), (208, 61)])
            for part in [0.2, 0.42, 0.64] {
                let half = 20.5 * part + 1, top = 24 + 37 * part
                let points: [(Double, Double)] = (0...8).map { step in
                    (187.5 - half + half * Double(step) / 4, top + (step % 2 == 0 ? 0 : 2))
                }
                brush.line(ink.pale, 0.9, points)
            }
            brush.line(ink.accent, 0.9, [(187.5, 25), (187.5, 20)])
        }

        static let dunes: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), sand = brush.sand
            brush.land(brush.dim(sand, 0.12), [(18, 131), (48, 120), (84, 116.4), (120, 118), (160, 116), (221, 114)])
            brush.shape(
                brush.dim(sand, 0.28),
                [(84, 116.6), (104, 117.6), (120, 118), (106, 121), (112, 126), (84, 128), (96, 121)])
            brush.shape(brush.dim(sand, 0.28), [(186, 115.4), (221, 114), (221, 124), (196, 124), (200, 119)])
            for (left, base) in [(156.0, 119.0), (210, 120)] {
                for (lean, rise) in [(-6.0, 8.0), (-2, 12), (3, 11), (7, 7)] {
                    brush.line(
                        brush.dim(ink.roof, 0.5), 0.9,
                        [(left, base), (left + lean * 0.5, base - rise * 0.6), (left + lean, base - rise)])
                }
                brush.shrub(left - 8, base - 5, 16, 6, ink.leaf.mix(with: sand, by: 0.24))
            }
            brush.land(sand, [(8, 131), (36, 126.6), (90, 125), (150, 126), (221, 123.6)])
            for (left, top) in [(92.0, 128.0), (130, 127.6), (172, 127.4), (196, 126.6)] {
                brush.line(brush.dim(sand, 0.24), 0.8, [(left, top), (left + 6, top - 0.6), (left + 13, top)])
            }
            context.ground(ink)
        }

        static func camels(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let phase = travel * 17
            for (left, scale, lag) in [(44.0, 0.86, 0.9), (0.0, 1.0, 0.0)] {
                camel(
                    NativeEasternEuropeBrush(context, ink)
                        .moved(14 + left + 19 * travel, 129 - abs(sin(phase + lag)) * 0.6, scale: scale), phase + lag)
            }
        }

        private static func camel(_ brush: NativeEasternEuropeBrush, _ phase: Double) {
            let ink = brush.ink, coat = brush.dim(ink.accent.mix(with: ink.pale, by: 0.24), 0.14)
            for (hip, lag, near) in [(4.0, 3.14, false), (20.0, 3.5, false), (5.0, 0.0, true), (21.4, 0.36, true)] {
                let swing = sin(phase + lag) * 4.6, lift = max(0, cos(phase + lag)) * 2.6
                brush.limb(
                    near ? coat : brush.shade(coat), 2.4,
                    [
                        (hip, -15), (hip + swing * 0.6 + (hip < 10 ? -1 : 0.8), -7.6 - lift * 0.4),
                        (hip + swing, -0.8 - lift),
                    ])
            }
            brush.line(brush.shade(coat), 1.1, [(0.6, -18), (-1.8, -14), (-1.4, -10)])
            brush.blob(
                coat,
                [
                    (0, -16), (2.4, -20.4), (6.4, -22), (11, -29), (15.4, -23), (21, -21), (26, -17), (30, -20),
                    (32, -28),
                    (34, -32.4), (38, -32), (41.6, -29.4), (40, -27.6), (36.4, -27.6), (34.6, -19), (30, -12.4),
                    (24, -12),
                    (14, -11.6), (5, -12), (0.6, -13),
                ])
            brush.blob(brush.shade(coat), [(3, -13.4), (12, -13.4), (23, -13.6), (28, -13.4), (22, -11.8), (8, -11.6)])
            brush.shape(
                ink.roof, [(5.4, -20), (8, -25), (11, -29.4), (14, -25), (17.4, -21.4), (17, -14.6), (6, -14.6)])
            brush.shape(ink.pale, [(5.8, -18.4), (17.2, -18.8), (17.2, -17.4), (5.8, -17)])
            for left in [6.4, 9.4, 12.4, 15.4] { brush.line(ink.pale, 0.8, [(left, -14.8), (left, -12.8)]) }
            brush.shape(coat, [(33.4, -31), (33, -34), (35.2, -32.4)])
            brush.oval(ink.deep, 36.6, -31, 1.1, 1.1)
            brush.line(ink.roof, 0.9, [(39, -31.6), (38, -28), (33, -24)])
        }
    }
#endif
