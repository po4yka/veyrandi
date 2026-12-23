#if os(iOS)
    import SwiftUI

    enum NativeCroatiaScene {
        static let town: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.slope, [(58, 131), (90, 86), (126, 54), (166, 26), (200, 20), (220, 26)])
            brush.block(ink.pale, 118, 44, 9, 50)
            brush.box(ink.stone, 116.4, 52, 12.2, 1.8)
            context.dome(122.5, base: 44, width: 9, height: 8, ink.mid)
            brush.block(ink.pale, 143, 58, 18, 30)
            context.windows(CGRect(x: 143, y: 60, width: 18, height: 9), columns: 4, rows: 1, ink.deep)
            context.dome(152, base: 58, width: 19, height: 15, ink.mid)
            brush.box(ink.pale, 150.4, 38, 3.2, 6)
            for (left, top, width) in [
                (94.0, 76.0, 18.0), (127.0, 71.0, 17.0), (160.0, 68.0, 20.0), (204.0, 58.0, 20.0), (86.0, 88.0, 17.0),
                (106.0, 84.0, 19.0), (139.0, 83.0, 21.0), (166.0, 84.0, 18.0), (202.0, 76.0, 20.0),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 110 - top)
                context.wall(frame, ink)
                context.gable(frame, height: 8.5, ink.roof)
                context.windows(
                    CGRect(x: left + 2, y: top + 2, width: width - 4, height: 7), columns: 3, rows: 1, ink.deep)
            }
        }

        static let walls: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.box(ink.pale, 92, 97, 128, 26)
            brush.merlons(ink.pale, 104, 97, 116, count: 16)
            brush.box(ink.stone, 92, 104, 128, 1.6)
            brush.shape(ink.stone, [(92, 112), (220, 112), (220, 124), (92, 124)])
            for left in [124.0, 146.0, 166.0] {
                brush.shape(ink.pale, [(left, 97), (left + 9, 97), (left + 11, 124), (left - 2, 124)])
                brush.box(ink.deep, left + 3.6, 102, 1.8, 5)
            }
            brush.shape(ink.pale, [(182, 70), (208, 70), (212, 124), (178, 124)])
            brush.shape(ink.stone, [(198, 70), (208, 70), (212, 124), (199, 124)])
            brush.block(ink.pale, 187, 52, 16, 12)
            brush.merlons(ink.pale, 187, 52, 16, count: 4)
            brush.block(ink.pale, 178, 63, 34, 8)
            brush.merlons(ink.pale, 178, 63, 34, count: 7)
            for left in [180.6, 186.4, 192.2, 198.0, 203.8] { brush.box(ink.ridge, left, 68.6, 3, 2.4) }
            for left in [187.0, 201.0] { brush.box(ink.deep, left, 82, 2, 5.4) }
            brush.shape(ink.pale, [(76, 92), (104, 92), (107, 124), (71, 124)])
            brush.shape(ink.stone, [(93, 92), (104, 92), (107, 124), (94, 124)])
            brush.merlons(ink.pale, 76, 92, 28, count: 6)
            for left in [81.0, 88.0, 98.0] { brush.box(ink.deep, left, 99, 2.2, 5) }
            brush.shape(
                ink.ridge,
                [
                    (48, 132), (60, 122), (70, 119), (84, 122), (100, 117), (122, 121), (148, 117), (170, 121),
                    (196, 116),
                    (220, 120), (220, 132),
                ])
        }

        static let sea: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.water(top: 121, from: 20, ink)
            for left in [112.0, 158.0, 196.0] {
                brush.shape(ink.ridge, [(left, 126), (left + 3, 121), (left + 9, 120), (left + 14, 126)])
            }
            for (center, height) in [(214.0, 30.0), (206.0, 22.0)] {
                context.cypress(center, base: 119, height: height, ink)
            }
            context.ground(ink)
        }

        static func falkusha(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(34 + 84 * travel, 127.6)
            brush.blob(
                ink.deep, [(-3, -8), (0, -6), (14, -5), (27, -6), (32, -9), (28, 0), (22, 0), (6, 0), (0, -1)])
            brush.box(ink.pale, 2, -5.6, 26, 1.1)
            brush.box(ink.deep, 13.2, -29, 1.2, 24)
            brush.blob(ink.accent, [(29, -39), (29, -38), (27, -20), (25, -7.6), (10, -7.6), (3, -7.6), (3, -8)])
            brush.line(ink.deep, 1.1, [(1.6, -7), (29.4, -40)])
        }
    }

    enum NativeMontenegroScene {
        static let range: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (62, 132), (76, 74), (98, 42), (110, 48), (134, 14), (150, 32), (170, 12), (194, 40), (206, 34),
                    (220, 46), (220, 132),
                ])
            brush.shape(
                ink.pale,
                [
                    (119, 35), (134, 14), (150, 32), (170, 12), (186, 31), (177, 30), (170, 36), (163, 28), (152, 42),
                    (142, 34), (134, 40), (128, 32),
                ])
            brush.shape(
                ink.stone,
                [(170, 12), (186, 31), (177, 30), (170, 36), (168, 26)])
            brush.shape(
                ink.mid, [(70, 132), (86, 88), (110, 78), (132, 84), (160, 76), (190, 82), (220, 74), (220, 132)])
            brush.shape(ink.pale.mix(with: ink.mid, by: 0.3), [(104, 132), (124, 108), (136, 108), (156, 132)])
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            let crown = CGPoint(x: 122, y: 106)
            brush.shape(
                ink.pale,
                NativeEasternEuropeBrush.arc(crown, CGSize(width: 34, height: 38), from: 0, to: 180)
                    + NativeEasternEuropeBrush.arc(crown, CGSize(width: 28.6, height: 34), from: 180, to: 0))
            for index in 0..<9 {
                let offset = -30 + Double(index) * 7.5, share = offset / 34
                let top = 106 - 38 * (1 - share * share).squareRoot()
                brush.box(ink.stone, 121 + offset, 64, 2, top - 62)
            }
            for (left, base) in [(154.0, 126.0), (176.0, 116.0), (198.0, 100.0)] {
                brush.shape(ink.pale, [(left, 64), (left + 5, 64), (left + 6, base), (left - 1, base)])
                brush.shape(ink.stone, [(left + 3, 64), (left + 5, 64), (left + 6, base), (left + 3.4, base)])
                let center = CGPoint(x: left + 13.6, y: 84)
                brush.shape(
                    ink.pale,
                    [(left + 4, 84), (left + 4, 64), (left + 24, 64), (left + 24, 84)]
                        + NativeEasternEuropeBrush.arc(center, CGSize(width: 8.8, height: 15), from: 0, to: 180))
            }
            brush.box(ink.pale, 54, 61, 166, 4)
            brush.box(ink.stone, 54, 65, 166, 1.8)
            for index in 0..<30 { brush.box(ink.stone, 55 + Double(index) * 5.6, 58.6, 0.9, 2.4) }
            brush.box(ink.stone, 54, 57.8, 166, 0.9)
        }

        static let canyon: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.ridge,
                [
                    (16, 132), (30, 112), (42, 100), (50, 80), (56, 64), (78, 65), (84, 80), (92, 92), (96, 110),
                    (112, 132),
                ])
            brush.shape(ink.mid, [(56, 64), (78, 65), (84, 80), (74, 88), (66, 80), (58, 86), (50, 80)])
            brush.shape(
                ink.ridge,
                [(146, 132), (154, 118), (170, 110), (184, 98), (200, 88), (212, 72), (220, 66), (220, 132)])
            brush.shape(ink.mid, [(200, 88), (212, 72), (220, 66), (220, 88), (206, 100), (184, 98)])
            for (center, base, height) in [
                (46.0, 118.0, 24.0), (58.0, 112.0, 30.0), (70.0, 122.0, 34.0), (84.0, 128.0, 30.0),
                (170.0, 126.0, 26.0),
                (184.0, 122.0, 34.0), (199.0, 118.0, 30.0), (213.0, 124.0, 40.0),
            ] { context.conifer(center, base: base, height: height, ink) }
            context.ground(ink)
        }

        static func bus(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.bus(&context, ink, CGPoint(x: 58 + 78 * travel, y: 61))
        }
    }
#endif
