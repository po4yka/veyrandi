#if os(iOS)
    import SwiftUI

    enum NativeTajikistanScene {
        static let pamir: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (36, 132), (58, 90), (72, 68), (84, 72), (100, 40), (112, 46), (132, 14), (148, 30), (160, 22),
                    (180, 46), (196, 30), (220, 56), (220, 132),
                ])
            brush.shape(
                ink.mid,
                [
                    (132, 14), (148, 30), (160, 22), (180, 46), (196, 30), (220, 56), (220, 132), (140, 132), (150, 90),
                    (134, 62), (140, 40),
                ])
            brush.shape(
                ink.pale,
                [
                    (66, 77), (72, 68), (84, 72), (100, 40), (112, 46), (132, 14), (148, 30), (160, 22), (180, 46),
                    (196, 30),
                    (211, 46), (202, 46), (194, 58), (182, 54), (172, 64), (160, 44), (150, 60), (138, 40), (126, 58),
                    (114, 56), (104, 70), (96, 58), (84, 80), (76, 76),
                ])
            brush.shape(
                ink.pale.mix(with: ink.mid, by: 0.25),
                [
                    (132, 14), (148, 30), (160, 22), (180, 46), (196, 30), (211, 46), (202, 46), (194, 58), (182, 54),
                    (172, 64), (160, 44), (150, 60), (140, 43), (138, 30),
                ])
        }

        static let gate: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            let brick = ink.pale.mix(with: ink.accent, by: 0.24), dark = ink.stone.mix(with: ink.roof, by: 0.4)
            brush.land(ink.ridge, [(26, 131), (62, 116), (92, 106), (150, 100), (220, 94)])
            brush.rampart(dark, (74, 100), (108, 92), height: 26)
            brush.rampart(dark, (178, 88), (220, 86), height: 40)
            brush.shape(brick, [(124, 62), (162, 62), (162, 122), (124, 122)])
            brush.box(dark, 124, 62, 38, 3)
            brush.ogee(dark, 143, 122, 30, 54)
            brush.ogee(ink.ridge, 143, 122, 24, 47)
            brush.ogee(brick, 143, 122, 19, 36)
            brush.ogee(ink.deep, 143, 122, 13, 28)
            for left in [102.0, 157.0] {
                brush.shape(brick, [(left + 2, 52), (left + 24, 52), (left + 28, 122), (left - 2, 122)])
                brush.shape(dark, [(left + 16, 52), (left + 24, 52), (left + 28, 122), (left + 17, 122)])
                brush.shape(brick, [(left + 0.6, 46), (left + 25.4, 46), (left + 24, 54), (left + 2, 54)])
                brush.shape(dark, [(left + 16, 46), (left + 25.4, 46), (left + 24, 54), (left + 16, 54)])
                brush.merlons(brick, left + 0.6, 46, 24.8, count: 6)
                brush.box(ink.ridge, left + 1.6, 57, 22.8, 1.6)
                for index in 0..<3 {
                    brush.ogee(ink.deep, left + 6 + Double(index) * 6.6, 70, 3.4, 7)
                    brush.box(dark, left + 3 + Double(index) * 5, 80 + Double(index) * 9, 5, 1.4)
                }
            }
        }

        static let road: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.leaf, [(18, 131), (56, 122), (110, 119), (220, 116)])
            for (center, height) in [(78.0, 34.0), (92.0, 26.0), (200.0, 52.0), (214.0, 40.0)] {
                context.tree(center, base: 123, height: height, ink)
            }
            brush.shape(ink.stone, [(12, 132), (30, 124), (220, 121), (220, 132)])
            for index in 0..<9 { brush.box(ink.pale, 36 + Double(index) * 21, 126.4, 11, 1) }
            context.ground(ink)
        }

        static func truck(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(28 + 66 * travel, 128)
            brush.box(ink.pale, 0, -22, 31, 18)
            brush.box(ink.roof, -1, -23.4, 33, 3)
            for index in 0..<4 {
                let left = 2 + Double(index) * 7.2
                brush.shape(ink.accent, [(left, -13), (left + 3, -18), (left + 6, -13), (left + 3, -8)])
                brush.shape(ink.mid, [(left + 1.6, -13), (left + 3, -15.4), (left + 4.4, -13), (left + 3, -10.6)])
            }
            brush.box(ink.roof, 0, -6.4, 31, 2.4)
            brush.blob(
                ink.accent, [(33, -19), (34, -19.6), (42, -19.6), (44, -12), (53, -11), (54, -4), (33, -4), (33, -4)])
            brush.shape(ink.deep, [(36, -17.4), (41, -17.4), (42.4, -11.6), (36, -11.6)])
            brush.box(ink.deep, 0, -4.6, 54, 1.8)
            brush.box(ink.pale, 51.4, -8.6, 2.2, 2.4)
            for left in [3.0, 11.6, 42.0] {
                brush.oval(ink.deep, left, -7.4, 7.6, 7.6)
                brush.oval(ink.pale, left + 2.4, -5, 2.8, 2.8)
            }
        }
    }

    enum NativeTurkmenistanScene {
        static let desert: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 88, y: 58), radius: 20, ink)
            brush.land(ink.slope, [(30, 131), (58, 102), (84, 92), (116, 100), (150, 88), (186, 94), (220, 84)])
        }

        static let minaret: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(ink.roof, [(119, 8), (127, 8), (132, 120), (114, 120)])
            brush.shape(brush.shade(ink.roof), [(124, 8), (127, 8), (132, 120), (125.4, 120)])
            for index in 0..<10 {
                let top = 14 + Double(index) * 10.4, half = 4.2 + (top - 8) * 0.0446
                brush.box(ink.pale, 123 - half, top, half * 2, index.isMultiple(of: 3) ? 3.4 : 1.4)
            }
            brush.box(ink.deep, 121.6, 100, 3, 6)
            context.wall(CGRect(x: 150, y: 80, width: 60, height: 42), ink)
            brush.box(ink.pale, 164, 74, 32, 48)
            brush.box(ink.stone, 166.4, 76.4, 27.2, 45.6)
            brush.ogee(ink.pale, 180, 122, 22, 41)
            brush.ogee(ink.deep, 180, 122, 17, 36)
            brush.ogee(ink.ridge, 180, 122, 9, 18)
            for left in [157.0, 203.0] { brush.ogee(ink.ridge, left, 112, 8, 22) }
            brush.block(ink.pale, 156, 56, 48, 20)
            for index in 0..<8 { brush.ogee(ink.ridge, 159.4 + Double(index) * 5.9, 73, 3.8, 13) }
            brush.box(ink.mid, 154, 54, 52, 3)
            brush.shape(ink.mid, [(157, 54), (178, 14), (182, 14), (203, 54)])
            brush.shape(ink.ridge, [(186, 54), (181, 14), (182, 14), (203, 54)])
            for row in 0..<5 {
                let top = 47 - Double(row) * 6.8, half = (top - 10) * 0.52
                for index in 0..<(6 - row) {
                    let left = 180 - half + (Double(index) + 0.5) * half * 2 / Double(6 - row)
                    brush.shape(ink.pale, [(left - 1.6, top), (left, top - 2.4), (left + 1.6, top), (left, top + 2.4)])
                }
            }
            brush.box(ink.accent, 179.4, 8, 1.2, 6.4)
        }

        static let dunes: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            let sand = ink.pale.mix(with: ink.accent, by: 0.32), dark = ink.stone.mix(with: ink.roof, by: 0.45)
            brush.land(dark, [(34, 131), (66, 112), (92, 118), (140, 116), (186, 110), (220, 114)])
            brush.land(sand, [(14, 131), (48, 121), (92, 122), (140, 121), (184, 118), (220, 121)])
            for left in [140.0, 196.0, 206.0] {
                for (side, height) in [(-5.0, 8.0), (-2.0, 11.0), (1.6, 12.0), (5.0, 8.6)] {
                    brush.line(ink.leaf, 1.6, [(left, 122), (left + side, 122 - height)])
                }
            }
            context.ground(ink)
        }

        static func camels(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for index in 0..<3 {
                let phase = travel * 22 + Double(index) * 1.3
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(26 + 44 * travel + Double(index) * 25, 128.6, scale: 0.68)
                if index < 2 { brush.thread(ink.deep, 0.9, [(34, -24), (38, -17), (41, -16)]) }
                camel(brush, phase: phase, rug: index == 1 ? ink.accent : ink.roof)
            }
        }

        private static func camel(_ brush: NativeEasternEuropeBrush, phase: Double, rug: Color) {
            let ink = brush.ink, coat = ink.ridge
            for (hip, lag, near) in [(4.4, 1.6, false), (21.0, 0.2, false), (6.0, 0.0, true), (22.6, 1.8, true)] {
                let swing = sin(phase + lag) * 2.4
                brush.line(
                    near ? coat : ink.deep, 2.2, [(hip, -13), (hip + swing * 0.4 + 0.6, -7), (hip + swing, -0.8)])
            }
            brush.line(coat, 1.2, [(0.6, -17), (-1.4, -10)])
            brush.blob(
                coat,
                [
                    (-1, -14), (0, -20), (6, -20.6), (10, -28), (15.6, -28.6), (19, -21), (24, -20), (28.6, -16),
                    (31, -21), (32.6, -30), (35, -33.6), (41.4, -31), (41, -28), (36.6, -28), (35, -19), (30.6, -10.6),
                    (24, -11.4), (14, -11), (4, -11.6),
                ])
            brush.shape(rug, [(6.4, -23), (10, -28.6), (16, -28.6), (19.6, -22.4), (20, -13.6), (6, -13.6)])
            brush.box(ink.pale, 6, -16.4, 14, 1.4)
            brush.box(ink.deep, 36, -31.4, 1.2, 1.2)
        }
    }
#endif
