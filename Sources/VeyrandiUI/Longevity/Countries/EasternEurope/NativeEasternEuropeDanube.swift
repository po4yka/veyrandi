#if os(iOS)
    import SwiftUI

    enum NativeSerbiaScene {
        static let gorge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (48, 132), (58, 104), (72, 88), (92, 82), (110, 60), (128, 52), (146, 26), (160, 28), (176, 10),
                    (196, 16), (208, 8), (220, 12), (220, 132),
                ])
            brush.shape(
                ink.mid,
                [(92, 82), (110, 60), (116, 74), (106, 92), (112, 132), (70, 132), (84, 104)])
            brush.shape(
                ink.stone,
                [(146, 26), (160, 28), (176, 10), (188, 13.4), (180, 28), (166, 46), (154, 42), (146, 56), (138, 38)])
        }

        static let fortress: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.ridge,
                [
                    (56, 132), (72, 116), (96, 108), (114, 94), (136, 80), (152, 62), (172, 52), (190, 40), (220, 34),
                    (220, 132),
                ])
            brush.shape(
                ink.mid.mix(with: ink.deep, by: 0.3),
                [(172, 52), (190, 40), (220, 34), (220, 64), (204, 58), (194, 78), (180, 70)])
            brush.rampart(ink.stone, (82, 100), (110, 82), height: 20)
            brush.rampart(ink.stone, (118, 80), (136, 66), height: 20)
            brush.rampart(ink.stone, (144, 62), (166, 48), height: 20)
            brush.rampart(ink.stone, (174, 46), (194, 34), height: 18)
            brush.keep(CGRect(x: 188, y: 22, width: 20, height: 38), roof: ink.roof)
            brush.keep(CGRect(x: 160, y: 38, width: 17, height: 40))
            brush.keep(CGRect(x: 132, y: 54, width: 17, height: 42), roof: ink.roof)
            brush.keep(CGRect(x: 104, y: 72, width: 17, height: 42))
            for rock in [
                [
                    (174.0, 84.0), (180.0, 60.0), (192.0, 55.0), (200.0, 58.0), (212.0, 51.0), (220.0, 53.0),
                    (220.0, 90.0),
                ],
                [(148.0, 100.0), (154.0, 76.0), (166.0, 71.0), (172.0, 74.0), (182.0, 66.0), (196.0, 100.0)],
                [(116.0, 112.0), (126.0, 92.0), (138.0, 88.0), (146.0, 91.0), (156.0, 84.0), (168.0, 112.0)],
            ] { brush.shape(ink.ridge, rock) }
            brush.rampart(ink.pale, (84, 104), (150, 104), height: 20)
            brush.rampart(ink.pale, (164, 102), (220, 98), height: 28)
            brush.box(ink.stone, 84, 116, 136, 8)
            brush.keep(CGRect(x: 68, y: 84, width: 20, height: 40), roof: ink.roof)
            brush.keep(CGRect(x: 148, y: 88, width: 22, height: 36))
            context.arches(CGRect(x: 110, y: 110, width: 16, height: 14), count: 1, ink.deep)
        }

        static let river: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.ridge,
                [(46, 132), (62, 121), (100, 119), (140, 121), (180, 118), (220, 120), (220, 132)])
            for (center, height) in [(98.0, 18.0), (136.0, 21.0), (181.0, 26.0), (194.0, 20.0), (211.0, 30.0)] {
                context.tree(center, base: 121, height: height, ink)
            }
            context.water(top: 119, from: 18, ink)
            context.ground(ink)
        }

        static func barge(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(30 + 76 * travel, 127.6)
            brush.shape(ink.accent, [(0, -7), (20, -7), (20, 0), (3, 0)])
            brush.box(ink.pale, 2, -12.6, 13, 5.6)
            brush.box(ink.pale, 5, -17, 8, 4.4)
            brush.box(ink.deep, 4, -18.4, 10, 1.6)
            for left in [3.4, 7.4, 11.4] { brush.box(ink.deep, left, -11.2, 2.2, 2.6) }
            brush.box(ink.deep, 6.4, -15.8, 5.4, 2)
            brush.box(ink.roof, 16, -13, 3, 6)
            brush.shape(ink.deep, [(21, -6), (72, -6), (68, 0), (21, 0)])
            brush.box(ink.pale, 21, -3.6, 49, 1)
            for left in [25.0, 40.0, 55.0] {
                brush.blob(ink.stone, [(left - 2, -5.6), (left + 6, -12), (left + 14, -5.6)])
            }
        }
    }

    enum NativeHungaryScene {
        static let city: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (left, top, width) in [(56.0, 98.0, 16.0), (66.0, 90.0, 18.0), (202.0, 74.0, 18.0)] {
                brush.box(ink.slope, left, top, width, 40)
                brush.shape(
                    ink.slope,
                    [(left - 1, top), (left + 3, top - 5), (left + width - 3, top - 5), (left + width + 1, top)])
            }
            context.sun(CGPoint(x: 109, y: 42), radius: 12, ink)
        }

        static let parliament: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (left, right) in [(84.0, 132.0), (172.0, 220.0)] {
                brush.shape(ink.roof, [(left, 82), (left + 5, 70), (right - 5, 70), (right, 82)])
                brush.box(ink.pale, left, 81, right - left, 33)
                context.arches(CGRect(x: left, y: 85, width: right - left, height: 11), count: 8, ink.ridge)
                context.arches(CGRect(x: left, y: 100, width: right - left, height: 12), count: 8, ink.ridge)
                brush.box(ink.stone, left, 97, right - left, 1.6)
                for index in 0..<8 { spire(brush, left + Double(index) * 6 + 3, base: 82, width: 1.8, height: 9) }
            }
            for center in [82.0, 92.0, 212.0, 222.0] {
                brush.block(ink.pale, center - 3.4, 66, 6.8, 48)
                spire(brush, center, base: 67, width: 7.6, height: 20)
                brush.box(ink.ridge, center - 1, 72, 2, 6)
            }
            brush.block(ink.pale, 128, 74, 48, 40)
            brush.shape(ink.roof, [(130, 74), (152, 58), (174, 74)])
            context.arches(CGRect(x: 134, y: 80, width: 36, height: 13), count: 5, ink.ridge)
            context.arches(CGRect(x: 134, y: 98, width: 36, height: 15), count: 5, ink.ridge)
            for center in [129.0, 175.0] {
                brush.block(ink.pale, center - 3.6, 58, 7.2, 56)
                spire(brush, center, base: 59, width: 8, height: 24)
                brush.box(ink.ridge, center - 1, 63, 2, 7)
            }
            brush.block(ink.pale, 135, 52, 34, 17)
            context.arches(CGRect(x: 135, y: 55, width: 34, height: 12), count: 7, ink.ridge)
            for index in 0..<8 { spire(brush, 135 + Double(index) * 4.86, base: 53, width: 2, height: 10) }
            context.dome(152, base: 49, width: 27, height: 24, ink.roof)
            for (offset, bend) in [(-8.0, -12.0), (0.0, 0.0), (8.0, 12.0)] {
                brush.thread(ink.pale, 0.8, [(152 + offset * 1.2, 48), (152 + bend * 0.8, 38), (152, 25.4)])
            }
            brush.block(ink.pale, 149.6, 19, 4.8, 8)
            spire(brush, 152, base: 20, width: 5.6, height: 13)
        }

        static let quay: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, height) in [(66.0, 26.0), (76.0, 20.0), (106.0, 20.0), (200.0, 22.0)] {
                context.tree(center, base: 113, height: height, ink)
            }
            brush.shape(ink.ridge, [(20, 132), (38, 113), (220, 113), (220, 132)])
            brush.box(ink.roof, 37, 112, 183, 1.8)
            for index in 0..<11 { brush.box(ink.mid, 46 + Double(index) * 16.4, 117, 11, 5) }
            brush.shape(ink.mid, [(24, 132), (31, 124), (220, 124), (220, 132)])
            for (left, top) in [(60.0, 126.0), (112.0, 127.0), (170.0, 126.0)] {
                brush.box(ink.pale, left, top, 16, 0.9)
            }
            context.ground(ink)
        }

        private static func spire(
            _ brush: NativeEasternEuropeBrush, _ center: Double, base: Double, width: Double, height: Double
        ) {
            brush.box(brush.ink.pale, center - width * 0.4, base - height * 0.3, width * 0.8, height * 0.3)
            brush.shape(
                width > 4 ? brush.ink.roof : brush.ink.pale,
                [
                    (center - width / 2, base - height * 0.28), (center, base - height),
                    (center + width / 2, base - height * 0.28),
                ])
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(40 + 78 * travel, 112)
            brush.line(ink.deep, 0.9, [(30, -14), (26, -18), (34, -21.6), (42, -18), (38, -14)])
            brush.line(ink.deep, 1.1, [(29, -21.6), (39, -21.6)])
            brush.blob(
                ink.accent, [(0, -14), (0, -14), (8, -14), (64, -14), (71, -13), (73, -2), (73, -1), (0, -1), (0, -1)])
            brush.box(ink.pale, 0.4, -5.4, 72, 1.6)
            brush.box(ink.pale, 3, -15, 64, 1.6)
            for left in [3.0, 9.4, 15.8, 26.6, 33.0, 39.4, 50.2, 56.6] { brush.box(ink.deep, left, -11.8, 5, 5) }
            brush.shape(ink.deep, [(64, -11.8), (69, -11.8), (71, -6.8), (64, -6.8)])
            for left in [23.0, 46.8] { brush.box(ink.ridge, left, -14, 1.8, 13) }
            for left in [6.0, 14.0, 30.0, 38.0, 54.0, 62.0] { brush.oval(ink.deep, left, -2.8, 3, 3) }
        }
    }
#endif
