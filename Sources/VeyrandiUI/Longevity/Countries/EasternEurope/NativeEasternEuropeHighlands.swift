#if os(iOS)
    import SwiftUI

    enum NativeBulgariaScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (40, 132), (64, 84), (90, 50), (102, 54), (126, 22), (142, 34), (164, 12), (188, 34), (204, 28),
                    (220, 42), (220, 132),
                ])
            brush.shape(
                ink.pale,
                [
                    (112, 40.6), (126, 22), (142, 34), (164, 12), (183, 29.4), (174, 28), (166, 34), (156, 28),
                    (148, 40),
                    (136, 36), (126, 42), (120, 36),
                ])
            brush.land(ink.mid, [(30, 131), (68, 88), (112, 62), (160, 54), (220, 50)])
            for index in 0..<13 {
                let left = 66 + Double(index) * 12.4, lift = Double(index % 3) * 5
                context.conifer(left, base: 86 - Double(index) * 1.8, height: 24 + lift, ink)
            }
        }

        static let cloister: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.box(ink.pale, 66, 66, 154, 64)
            brush.shape(ink.roof, [(60, 67), (70, 57), (220, 57), (220, 67)])
            for top in [70.0, 84.0, 98.0] {
                context.arches(CGRect(x: 67, y: top, width: 154, height: 11), count: 18, ink.ridge)
                brush.box(ink.roof, 66, top + 11, 154, 1.6)
            }
            brush.block(ink.stone, 86, 42, 22, 88)
            brush.merlons(ink.stone, 86, 42, 22, count: 5)
            context.arches(CGRect(x: 86, y: 50, width: 14, height: 26), count: 2, ink.ridge)
            brush.block(ink.pale, 91, 32, 12, 8)
            brush.cone(ink.roof, 97, 32, 16, 8)
            for top in [84.0, 100.0] { brush.box(ink.deep, 93, top, 2.6, 6) }
        }

        static let church: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.wall(CGRect(x: 126, y: 80, width: 84, height: 50), ink)
            for step in 0..<4 { brush.box(ink.roof, 126, 82 + Double(step) * 4.4, 84, 1.8) }
            for (center, base, width) in [(141.0, 79.0, 15.0), (195.0, 79.0, 15.0), (168.0, 70.0, 26.0)] {
                brush.block(ink.pale, center - width * 0.42, base - width * 0.5, width * 0.84, 82 - base + width * 0.5)
                context.arches(
                    CGRect(
                        x: center - width * 0.4, y: base - width * 0.42, width: width * 0.8, height: width * 0.36),
                    count: 5, ink.deep)
                context.dome(center, base: base - width * 0.5, width: width, height: width * 0.62, ink.ridge)
                brush.box(ink.accent, center - 0.5, base - width * 1.12 - 6, 1, 6.6)
                brush.box(ink.accent, center - 2, base - width * 1.12 - 4.2, 4, 1)
            }
            brush.shape(ink.stone, [(116, 101), (122, 97), (214, 97), (220, 101)])
            brush.box(ink.pale, 118, 101, 100, 29)
            for index in 0..<5 {
                let left = 120 + Double(index) * 19.4
                context.arches(CGRect(x: left - 2, y: 104, width: 23, height: 25), count: 1, ink.roof)
                context.arches(CGRect(x: left + 0.6, y: 106.6, width: 17.8, height: 23), count: 1, ink.pale)
                context.arches(CGRect(x: left + 2, y: 108.6, width: 15, height: 21), count: 1, ink.deep)
            }
            for (center, height) in [(62.0, 24.0), (74.0, 34.0), (108.0, 26.0)] {
                context.tree(center, base: 130, height: height, ink)
            }
            context.ground(ink)
        }

        static func swallows(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(30.0, 60.0), (46.0, 50.0), (24.0, 74.0)].enumerated() {
                let place = travel * 46 + Double(index) * 9
                let beat = 0.55 + 0.45 * sin(travel * 34 + Double(index) * 2)
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(start.0 + 46 * travel, start.1 - 38 * travel + sin(place * 0.2) * 3, scale: 0.9)
                brush.blob(ink.deep, [(-9, 1), (-2, -1.6), (5, -2), (9, 0), (5, 2), (-2, 2), (-9, 1)])
                brush.shape(ink.deep, [(-6, 0), (-17, -4), (-10, 0.6), (-16, 4), (-6, 2)])
                brush.shape(ink.mid, [(3, -1), (-7, -13 * beat), (-3, 0)])
                brush.shape(ink.deep, [(4, 0), (-4, 12 * beat), (-3, 0)])
                brush.oval(ink.roof, 5, 0, 2.4, 2)
            }
        }
    }

    enum NativeRomaniaScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (40, 132), (60, 96), (80, 60), (92, 62), (112, 30), (124, 38), (138, 24), (170, 56), (194, 40),
                    (220, 62),
                    (220, 132),
                ])
            brush.shape(
                ink.pale,
                [
                    (98, 52.6), (112, 30), (124, 38), (138, 24), (154, 40), (146, 40), (140, 46), (132, 40), (124, 50),
                    (114, 44), (106, 54),
                ])
            brush.shape(ink.mid, [(24, 132), (52, 106), (84, 92), (110, 84), (150, 88), (220, 74), (220, 132)])
            for index in 0..<8 {
                context.conifer(
                    52 + Double(index) * 9, base: 116 - Double(index) * 3, height: 22 + Double(index % 3) * 6, ink)
            }
        }

        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.pale, 150, 38, 19, 50)
            brush.shape(ink.roof, [(147, 39), (153, 20), (166, 20), (172, 39)])
            brush.shape(brush.shade(ink.roof), [(161, 39), (160, 20), (166, 20), (172, 39)])
            brush.block(ink.pale, 132, 56, 46, 34)
            brush.shape(ink.roof, [(130, 57), (138, 45), (174, 45), (180, 57)])
            brush.block(ink.pale, 119, 50, 16, 42)
            brush.cone(ink.roof, 127, 51, 21, 25)
            brush.block(ink.pale, 176, 42, 20, 48)
            brush.box(ink.ridge, 176, 51, 20, 1.4)
            for left in [176.0, 181.0, 186.0, 191.0, 194.8] { brush.box(ink.ridge, left, 42, 1.2, 9) }
            brush.cone(ink.roof, 186, 43, 26, 27)
            brush.block(ink.pale, 195, 64, 18, 28)
            context.hip(CGRect(x: 195, y: 64, width: 18, height: 28), height: 9, ink.roof)
            for (left, top) in [
                (124.0, 58.0), (124.0, 70.0), (138.0, 62.0), (147.0, 62.0), (156.0, 62.0), (165.0, 62.0), (142.0, 74.0),
                (160.0, 74.0), (155.0, 29.6), (181.0, 58.0), (188.0, 58.0), (181.0, 72.0), (200.0, 70.0), (206.0, 70.0),
            ] { brush.box(ink.deep, left, top, 2.6, 5) }
            brush.shape(
                ink.ridge,
                [
                    (86, 132), (98, 114), (108, 104), (114, 90), (122, 84), (140, 88), (160, 84), (182, 88), (200, 84),
                    (214, 92), (220, 100), (220, 132),
                ])
            brush.shape(
                ink.mid, [(114, 90), (122, 84), (140, 88), (134, 100), (126, 96), (116, 112), (108, 104)])
            brush.shape(ink.mid, [(160, 84), (182, 88), (176, 104), (168, 96), (158, 106), (152, 96)])
        }

        static let forest: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, height) in [
                (58.0, 26.0), (71.0, 34.0), (86.0, 28.0), (100.0, 36.0), (148.0, 26.0), (163.0, 32.0), (180.0, 28.0),
                (196.0, 38.0), (212.0, 46.0),
            ] { context.conifer(center, base: 124, height: height, ink) }
            brush.shape(ink.ridge, [(18, 132), (32, 122), (220, 122), (220, 132)])
            brush.box(ink.stone, 30, 121, 190, 1.6)
            context.ground(ink)
        }

        static func steam(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(34 + 68 * travel, 121)
            for (index, puff) in [(56.0, 3.0), (48.0, 4.0), (38.0, 5.0)].enumerated() {
                let drift = 1.4 * sin(travel * 20 + Double(index))
                brush.oval(
                    ink.haze, puff.0 - puff.1, -25 - Double(index) * 4.6 - puff.1 + drift, puff.1 * 2.4, puff.1 * 1.8)
            }
            for left in [0.0, 19.0] {
                brush.box(ink.pale, left, -11, 17, 9)
                brush.box(ink.roof, left, -5.4, 17, 3.6)
                brush.box(ink.deep, left - 0.6, -12.6, 18.2, 1.8)
                for pane in 0..<3 { brush.box(ink.deep, left + 2 + Double(pane) * 5, -9.4, 3.2, 3.4) }
                brush.box(ink.deep, left + 16, -3.4, 4, 1)
            }
            brush.box(ink.accent, 38, -13, 9, 11)
            brush.box(ink.deep, 37, -14.6, 11, 2)
            brush.box(ink.deep, 40, -11, 4.6, 4)
            brush.box(ink.accent, 47, -9.6, 14, 7.6)
            brush.box(ink.deep, 50, -9.6, 1, 7.6)
            brush.shape(ink.deep, [(56, -9), (55, -16), (60, -16), (59, -9)])
            brush.box(ink.deep, 51.6, -11.4, 2.6, 2)
            brush.shape(ink.deep, [(61, -4), (65, -0.6), (61, -0.6)])
            for left in [2.0, 11.0, 21.0, 30.0, 40.0, 46.4, 52.8] { brush.oval(ink.deep, left, -4, 4, 4) }
        }
    }
#endif
