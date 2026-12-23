#if os(iOS)
    import SwiftUI

    enum NativeCzechiaScene {
        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.stone, 150, 34, 50, 18)
            brush.shape(ink.ridge, [(156, 34), (161, 25), (196, 25), (201, 34)])
            for center in [152.6, 161.4] {
                brush.block(ink.pale, center - 3.4, 26, 6.8, 26)
                brush.cone(ink.ridge, center, 27, 8, 20)
                brush.box(ink.deep, center - 1, 30, 1.8, 7)
            }
            brush.block(ink.pale, 171, 22, 11, 30)
            context.arches(CGRect(x: 171, y: 28, width: 11, height: 12), count: 2, ink.deep)
            context.dome(176.5, base: 22.4, width: 12, height: 8, ink.leaf)
            brush.box(ink.pale, 175, 12, 3, 4)
            brush.cone(ink.leaf, 176.5, 12.6, 5, 7)
            for index in 0..<4 {
                let left = 184 + Double(index) * 5
                brush.shape(ink.pale, [(left, 30), (left + 1.6, 27), (left + 1.6, 52), (left, 52)])
            }
            brush.box(ink.pale, 112, 50, 108, 14)
            brush.shape(ink.roof, [(110, 50.6), (114, 45), (146, 45), (149, 50.6)])
            brush.shape(ink.roof, [(200, 50.6), (203, 45), (220, 45), (220, 50.6)])
            context.windows(CGRect(x: 113, y: 52, width: 106, height: 10), columns: 20, rows: 2, ink.ridge)
            brush.land(ink.slope, [(54, 131), (80, 96), (108, 66), (150, 61), (220, 62)])
            brush.land(ink.leaf, [(70, 131), (92, 92), (114, 72), (150, 68), (190, 70), (220, 68)])
        }

        static let town: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.pale, 150, 72, 20, 34)
            context.arches(CGRect(x: 150, y: 75, width: 20, height: 9), count: 5, ink.deep)
            context.dome(160, base: 72, width: 21, height: 15, ink.leaf)
            brush.box(ink.pale, 158, 53, 4, 5)
            brush.cone(ink.leaf, 160, 53.6, 6, 6)
            brush.block(ink.pale, 173, 66, 7, 40)
            brush.cone(ink.leaf, 176.5, 67, 9, 14)
            for (left, top, width) in [
                (88.0, 88.0, 18.0), (102.0, 80.0, 17.0), (116.0, 86.0, 20.0), (132.0, 80.0, 18.0), (182.0, 78.0, 20.0),
                (202.0, 82.0, 20.0), (166.0, 90.0, 20.0), (146.0, 92.0, 18.0),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 114 - top)
                context.wall(frame, ink)
                context.gable(frame, height: 9, ink.roof)
                context.windows(
                    CGRect(x: left + 2, y: top + 2, width: width - 4, height: 7), columns: 3, rows: 1, ink.deep)
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.water(top: 110, from: 20, ink)
            let brick = ink.ridge
            brush.block(brick, 60, 58, 24, 60)
            brush.shape(ink.deep, [(59, 59), (66, 38), (78, 38), (85, 59)])
            for center in [61.0, 83.0] {
                brush.box(brick, center - 2.6, 50, 5.2, 10)
                brush.cone(ink.deep, center, 51, 6.6, 13)
            }
            brush.box(ink.stone, 60, 74, 24, 1.6)
            context.arches(CGRect(x: 61, y: 61, width: 22, height: 11), count: 3, ink.stone)
            context.arches(CGRect(x: 60, y: 78, width: 24, height: 22), count: 1, ink.pale)
            brush.shape(ink.stone, [(40, 118), (52, 98), (220, 98), (220, 118)])
            for index in 0..<6 {
                let center = 72 + Double(index) * 28
                brush.shape(
                    ink.mid,
                    [(center - 10, 119)]
                        + NativeEasternEuropeBrush.arc(
                            CGPoint(x: center, y: 114), CGSize(width: 10, height: 10), from: 180, to: 0)
                        + [(center + 10, 119)])
                brush.shape(ink.pale, [(center + 11, 119), (center + 14, 101), (center + 17, 119)])
                let post = center + 14
                brush.box(ink.pale, post - 2.4, 91, 4.8, 4)
                brush.shape(ink.deep, [(post - 1.8, 91), (post - 0.8, 84), (post + 0.8, 84), (post + 1.8, 91)])
            }
            brush.box(ink.pale, 50, 95, 170, 3.4)
            context.ground(ink)
        }

        static func swans(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (lag, drop, size) in [(0.0, 0.0, 0.74), (-20.0, -0.8, 0.62)] {
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(52 + 74 * travel + lag, 128 + drop + 0.5 * sin(travel * 22 + lag), scale: size)
                brush.blob(
                    ink.pale, [(-3, -9), (4, -8), (12, -6), (18, -5), (17, 0), (8, 0.6), (0, 0), (-1, -4)])
                brush.blob(ink.stone, [(-2, -8), (5, -9), (12, -4), (6, -2), (1, -3)])
                brush.thread(ink.pale, 2.4, [(15, -3), (18.6, -7), (15.6, -12), (17.4, -15.4), (20, -15)])
                brush.oval(ink.pale, 16.6, -17.6, 5, 4)
                brush.shape(ink.accent, [(21, -16.8), (25, -14.4), (20.8, -14.2)])
            }
        }
    }

    enum NativeSlovakiaScene {
        static let tatras: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (36, 132), (62, 98), (82, 70), (94, 72), (112, 48), (124, 34), (140, 10), (149, 13), (157, 30),
                    (170, 44), (180, 36), (196, 52), (206, 44), (220, 58), (220, 132),
                ])
            brush.shape(
                ink.mid,
                [
                    (140, 10), (149, 13), (157, 30), (170, 44), (180, 36), (196, 52), (206, 44), (220, 58), (220, 110),
                    (150, 110), (138, 80), (146, 56), (138, 34),
                ])
            brush.shape(
                ink.pale,
                [
                    (117, 42), (124, 34), (140, 10), (149, 13), (157, 30), (165, 39), (157, 38), (150, 46), (144, 32),
                    (134, 44), (126, 40), (118, 50), (108, 53),
                ])
            brush.shape(
                ink.pale.mix(with: ink.mid, by: 0.25),
                [(140, 10), (149, 13), (157, 30), (165, 39), (157, 38), (150, 46), (144, 32), (138, 30)])
            brush.land(ink.ridge, [(24, 131), (56, 106), (96, 94), (150, 92), (220, 84)])
            for index in 0..<11 {
                context.conifer(
                    52 + Double(index) * 16, base: 108 - Double(index) * 0.9, height: 22 + Double(index % 3) * 6, ink)
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.leaf, [(16, 131), (50, 116), (110, 108), (220, 106)])
            cottage(brush.moved(98, 118, scale: 0.92))
            cottage(brush.moved(158, 118, scale: 1.12))
        }

        static let track: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, height) in [(82.0, 24.0), (90.0, 18.0), (148.0, 26.0), (214.0, 34.0)] {
                context.conifer(center, base: 119, height: height, ink)
            }
            brush.shape(ink.stone, [(24, 132), (36, 126.4), (220, 126.4), (220, 132)])
            brush.box(ink.deep, 34, 125.6, 186, 1.2)
            context.ground(ink)
        }

        private static func cottage(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink
            brush.shape(ink.deep, [(0, 0), (0, -24), (22, -52), (44, -24), (44, 0)])
            brush.shape(ink.stone, [(-6, -20), (22, -57), (50, -20), (44, -20), (22, -48.6), (0, -20)])
            brush.box(ink.pale, 0, -25, 44, 1.4)
            brush.box(ink.pale, 0, -4, 44, 4)
            for index in 0..<7 {
                let left = 1.4 + Double(index) * 6
                brush.line(ink.pale, 1, [(left, -6.6), (left + 2.6, -10.4), (left + 5.2, -6.6)])
            }
            for left in [5.0, 18.6, 32.2] {
                brush.box(ink.pale, left, -21, 7, 8.4)
                brush.box(ink.mid, left + 1.2, -19.8, 4.6, 6)
            }
            for left in [15.2, 28.8] {
                brush.shape(ink.pale, [(left, -20), (left + 1.6, -17), (left, -14), (left - 1.6, -17)])
            }
            for index in 0..<4 {
                let left = 10 + Double(index) * 6
                brush.line(ink.pale, 1, [(left, -31), (left + 3, -27.6), (left + 6, -31)])
            }
            brush.box(ink.pale, 19, -39.6, 6, 6)
            brush.box(ink.mid, 20.2, -38.4, 3.6, 3.6)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.train(&context, ink, CGPoint(x: 36 + 58 * travel, y: 125.8))
        }
    }
#endif
