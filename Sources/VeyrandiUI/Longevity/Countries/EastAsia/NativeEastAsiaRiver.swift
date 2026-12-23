#if os(iOS)
    import SwiftUI

    enum NativeThailandScene {
        static let skyline: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.eastAsiaGrove,
                .eastAsiaLand(
                    [(46, 118), (62, 104), (82, 98), (110, 94), (150, 92), (190, 92), (220, 88)], floor: 118))
            for (center, width) in [(92.0, 20.0), (122.0, 18.0), (196.0, 20.0)] {
                context.eastAsiaShrub(center, base: 102, width: width, ink)
            }
            context.palm(60, base: 110, height: 25, lean: -4, ink)

        }

        static let temple: NativeCountryDrawing = { context, ink in
            for center in [101.0, 215.0] { corner(&context, ink, center) }
            for center in [118.0, 198.0] { shrine(&context, ink, center) }
            let terraces = [(35.0, 97.0, 9.0), (28.6, 88.0, 9.0), (23.0, 79.6, 8.4), (18.0, 72.0, 7.6)]
            for (index, terrace) in terraces.enumerated() {
                let half = terrace.0, top = terrace.1, floor = top + terrace.2
                context.eastAsiaFill(
                    ink.pale,
                    .polygon([(158 - half, top), (158 + half, top), (161 + half, floor), (155 - half, floor)]))
                context.eastAsiaFill(
                    ink.stone,
                    .polygon([
                        (158 + half * 0.36, top), (158 + half, top), (161 + half, floor), (158 + half * 0.36, floor),
                    ]))
                context.eastAsiaFill(
                    ink.mid, .box(156.6 - half, top - 0.4, half * 2 + 2.8, 1.4),
                    .box(155.4 - half, floor - 1.2, half * 2 + 5.2, 0.9))
                for mark in 0..<(9 - index) {
                    let across = 158 - half + 2.6 + Double(mark) * (half * 2 - 5.2) / Double(8 - index)
                    if abs(across - 158) > 9.6 {
                        context.disc(
                            CGPoint(x: across, y: top + 4.4), 1.2, mark % 2 == index % 2 ? ink.roof : ink.accent)
                    }
                }
            }
            tower(&context, ink)
            stairs(&context, ink)
        }

        private static func tower(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let body = [
                (0.8, 14.6), (3.4, 16.0), (5.4, 20.0), (6.8, 27.0), (7.8, 36.0), (8.6, 46.0), (10.6, 47.0),
                (11.0, 52.0),
                (13.0, 53.0), (14.0, 72.0),
            ]
            context.eastAsiaFill(ink.pale, .eastAsiaTurned(158, body))
            context.eastAsiaFill(ink.stone, .eastAsiaShade(158, body, from: 0.3))
            for (down, half) in [(20.0, 5.6), (24.6, 6.6), (29.2, 7.3), (33.8, 7.8), (38.4, 8.2), (43.0, 8.7)] {
                context.eastAsiaFill(ink.mid, .box(158 - half, down, half * 2, 0.9))
            }
            context.eastAsiaFill(ink.mid, .box(146.8, 47, 22.4, 1.4), .box(144.4, 53, 27.2, 1.4))
            for rib in [-3.4, 0.0, 3.4] {
                context.eastAsiaLine(ink.eastAsiaDusk, [(158 + rib * 0.7, 21), (158 + rib, 44)], width: 0.8)
            }
            for side in [-1.0, 1.0] {
                context.eastAsiaFill(
                    ink.deep, .eastAsiaArch(158 + side * 9.8 - 1.4, 58, 2.8, 9))
            }
            context.eastAsiaFill(
                ink.haze, .polygon([(151, 60), (158, 50.6), (165, 60), (164, 72), (152, 72)]))
            context.eastAsiaFill(ink.deep, .eastAsiaArch(155, 59, 6, 13))
            finial(&context, ink, CGPoint(x: 158, y: 16), 10)
        }

        private static func stairs(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(ink.haze, .polygon([(153.6, 72), (162.4, 72), (165, 106), (151, 106)]))
            context.eastAsiaFill(
                ink.pale, .polygon([(152.4, 72), (153.8, 72), (151.4, 106), (149.6, 106)]),
                .polygon([(162.2, 72), (163.6, 72), (166.4, 106), (164.6, 106)]))
            for step in 0..<16 {
                let place = Double(step)
                context.eastAsiaFill(
                    ink.eastAsiaDusk, .box(153.8 - place * 0.14, 73.4 + place * 2.05, 8.4 + place * 0.28, 0.8))
            }
        }

        private static func corner(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: Double) {
            let body = [
                (0.6, 58.0), (2.2, 59.4), (3.6, 63.0), (4.4, 70.0), (4.8, 80.0), (6.2, 81.0), (6.2, 90.0), (7.4, 91.0),
                (7.4, 98.0), (8.8, 99.0), (9.2, 106.0),
            ]
            context.eastAsiaFill(ink.pale, .eastAsiaTurned(center, body))
            context.eastAsiaFill(ink.stone, .eastAsiaShade(center, body, from: 0.26))
            for (down, half) in [
                (63.0, 3.6), (67.0, 4.1), (71.0, 4.5), (75.0, 4.7), (80.6, 6.4), (90.6, 7.6), (98.6, 9.0),
            ] {
                context.eastAsiaFill(ink.mid, .box(center - half, down, half * 2, 0.9))
            }
            context.eastAsiaFill(ink.deep, .eastAsiaArch(center - 1.5, 83, 3, 6.6))
            finial(&context, ink, CGPoint(x: center, y: 59), 6)
        }

        private static func shrine(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: Double) {
            context.eastAsiaFill(ink.pale, .box(center - 5.6, 84, 11.2, 22))
            context.eastAsiaFill(ink.stone, .box(center + 1.6, 84, 4, 22), .box(center - 7, 101, 14, 5))
            context.eastAsiaFill(ink.deep, .eastAsiaArch(center - 2, 88, 4, 13))
            context.eastAsiaFill(ink.mid, .box(center - 6.6, 83, 13.2, 1.2))
            context.eastAsiaFill(
                ink.haze, .eastAsiaTurned(center, [(0.5, 66), (1, 73), (3, 76), (4, 79), (6.6, 83.4)]))
            context.eastAsiaFill(
                ink.eastAsiaDusk, .eastAsiaShade(center, [(0.5, 66), (1, 73), (3, 76), (4, 79), (6.6, 83.4)]))
        }

        private static func finial(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ height: Double
        ) {
            context.eastAsiaLine(ink.accent, [(foot.x, foot.y), (foot.x, foot.y - height)], width: 1.1)
            for (share, reach) in height > 8 ? [(0.36, 0.26), (0.62, 0.18)] : [(0.4, 0.34)] {
                let down = foot.y - height * share
                context.eastAsiaLine(
                    ink.accent,
                    [
                        (foot.x - height * reach, down - height * 0.22), (foot.x - height * reach * 0.7, down),
                        (foot.x + height * reach * 0.7, down), (foot.x + height * reach, down - height * 0.22),
                    ], width: 0.9)
            }
        }
    }

    extension NativeThailandScene {
        static let river: NativeCountryDrawing = { context, ink in
            sala(&context, ink, 76)
            context.eastAsiaFill(ink.stone, .box(48, 106, 172, 10))
            context.eastAsiaFill(ink.pale, .box(46, 105, 174, 1.8))
            for post in 0..<18 where !(5...6).contains(post) {
                context.eastAsiaFill(ink.eastAsiaDusk, .box(52 + Double(post) * 9.6, 108.4, 1, 6))
            }
            context.eastAsiaFill(
                ink.haze, .polygon([(98, 106), (116, 106), (120, 115), (94, 115)]))
            for step in 0..<3 {
                context.eastAsiaFill(
                    ink.eastAsiaDusk,
                    .box(97 - Double(step) * 1.2, 108 + Double(step) * 2.6, 20 + Double(step) * 2.4, 0.9))
            }
            context.water(top: 115, from: 22, ink)
            context.ground(ink)
        }

        private static func sala(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: Double) {
            context.eastAsiaFill(ink.eastAsiaDusk, .box(center - 9, 95, 18, 10))
            for post in 0..<4 { context.eastAsiaFill(ink.pale, .box(center - 11.6 + Double(post) * 7.1, 93, 1.9, 13)) }
            context.eastAsiaFill(ink.pale, .box(center - 12, 101, 24, 1.1))
            context.eastAsiaFill(ink.leaf, .eastAsiaRoof(center, 95, height: 9, eave: 17, ridge: 8))
            context.eastAsiaFill(ink.accent, .eastAsiaRoof(center, 92.6, height: 8, eave: 12.6, ridge: 6))
            context.eastAsiaFill(ink.roof, .eastAsiaRoof(center, 87.4, height: 8, eave: 9, ridge: 2.4))
            context.eastAsiaLine(ink.accent, [(center, 80), (center, 76)], width: 0.9)
        }

        static func longtail(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 38 + 104 * travel, y: 0.7 * sin(travel * 19))
            local.eastAsiaLine(ink.deep, [(6, 119), (-13, 126.4)], width: 1.1)
            for (shift, height) in [(-15.0, 3.4), (-18.0, 2.4), (-13.0, 2.4)] {
                local.eastAsiaFill(
                    ink.pale, .eastAsiaOval(shift, 126.4 - height * 0.4 + sin(travel * 60 + shift) * 0.6, 3, height))
            }
            local.eastAsiaFill(ink.deep, .box(1, 115.4, 6, 4.4), .box(2.4, 113.6, 2.4, 2))
            for post in [11.0, 20, 29, 38] { local.eastAsiaFill(ink.deep, .box(post, 111, 0.9, 10)) }
            local.eastAsiaFill(
                ink.accent, .eastAsiaSoft([(6, 113.6), (9, 109.6), (25, 108.6), (41, 109.4), (45, 113.6), (25, 111.6)]))
            for stripe in [13.0, 21, 29, 37] { local.eastAsiaFill(ink.roof, .box(stripe, 109.4, 1.6, 2.6)) }
            local.eastAsiaFill(
                ink.roof,
                .eastAsiaSoft([
                    (-3, 118.6), (20, 121), (42, 120.4), (54, 116), (62, 107), (65, 107.6), (59, 118), (50, 126.6),
                    (24, 128), (3, 126.6),
                ]))
            local.eastAsiaLine(ink.accent, [(0.6, 121.2), (22, 122.8), (43, 122.2), (54, 117.8)], width: 1.1)
            local.eastAsiaLine(ink.pale, [(2, 123.8), (22, 125), (44, 124.4), (52, 121.4)], width: 0.9)
            local.eastAsiaLine(ink.leaf, [(61, 110.4), (62.4, 117)], width: 1.5)
            local.eastAsiaLine(ink.accent, [(62.6, 109.6), (64.6, 115)], width: 1.3)
            local.eastAsiaRipples([(-30, 127, 13), (-22, 124.6, 8), (52, 127.6, 12)], ink.pale)
        }
    }
#endif
