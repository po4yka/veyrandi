#if os(iOS)
    import SwiftUI

    enum NativeTurkeyScene {
        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope, [(40, 132), (62, 104), (76, 98), (90, 88), (150, 86), (160, 78), (220, 76), (220, 132)])
            brush.shape(
                ink.slope,
                [
                    (132, 100), (142, 76), (152, 66), (156, 46), (166, 38), (172, 24), (182, 20), (190, 26), (194, 42),
                    (206, 50), (210, 68), (220, 76), (220, 100),
                ])
            brush.shape(
                ink.mid,
                [
                    (182, 20), (190, 26), (194, 42), (206, 50), (210, 68), (220, 76), (220, 100), (186, 100), (192, 70),
                    (180, 52), (184, 36),
                ])
            for (left, top) in [
                (172.0, 32.0), (178.0, 40.0), (168.0, 46.0), (162.0, 54.0), (174.0, 56.0), (186.0, 56.0), (158.0, 66.0),
                (168.0, 68.0), (182.0, 70.0), (198.0, 64.0),
            ] { brush.box(ink.deep, left, top, 2.6, 3.8) }
        }

        static let chimneys: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.stone, [(36, 131), (62, 116), (110, 108), (160, 104), (220, 100)])
            for (center, width, height) in [
                (136.0, 26.0, 62.0), (164.0, 28.0, 56.0), (84.0, 22.0, 44.0), (208.0, 40.0, 78.0), (112.0, 30.0, 76.0),
                (182.0, 34.0, 66.0),
            ] { chimney(brush, center, 126, width, height) }
        }

        static let valley: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(
                ink.pale.mix(with: ink.roof, by: 0.5), [(20, 131), (56, 122), (110, 120), (160, 118), (220, 117)])
            for (center, height) in [
                (66.0, 20.0), (97.0, 30.0), (102.0, 24.0), (150.0, 34.0), (156.0, 27.0), (198.0, 26.0),
            ] {
                context.cypress(center, base: 126, height: height, ink)
            }
            for left in [72.0, 126.0, 168.0, 210.0] { brush.oval(ink.leaf, left, 119, 12, 9) }
            context.ground(ink)
        }

        private static func chimney(
            _ brush: NativeEasternEuropeBrush, _ center: Double, _ base: Double, _ width: Double, _ height: Double
        ) {
            let ink = brush.ink, top = base - height, half = width / 2, neck = width * 0.17
            brush.blob(
                ink.pale.mix(with: ink.roof, by: 0.2),
                [
                    (center - half * 1.2, base + 3), (center - half * 0.86, base - height * 0.3),
                    (center - half * 0.5, base - height * 0.6), (center - neck, top + 6), (center - neck, top - 2),
                    (center + neck, top - 2), (center + neck, top + 6), (center + half * 0.5, base - height * 0.6),
                    (center + half * 0.86, base - height * 0.3), (center + half * 1.2, base + 3),
                ])
            brush.blob(
                ink.pale.mix(with: ink.roof, by: 0.5),
                [
                    (center + half * 0.3, base + 3), (center + half * 0.4, base - height * 0.3),
                    (center + half * 0.1, base - height * 0.6), (center + neck * 0.4, top + 4),
                    (center + neck, top - 1), (center + neck, top + 6), (center + half * 0.5, base - height * 0.6),
                    (center + half * 0.86, base - height * 0.3), (center + half * 1.2, base + 3),
                ])
            brush.blob(
                ink.ridge,
                [
                    (center - neck * 2.4, top + 6), (center - neck * 1.6, top - 1), (center, top - 11),
                    (center + neck * 1.6, top - 1), (center + neck * 2.4, top + 6), (center, top + 7),
                ])
            context(brush, center, base, height)
        }

        private static func context(
            _ brush: NativeEasternEuropeBrush, _ center: Double, _ base: Double, _ height: Double
        ) {
            brush.ogee(brush.ink.deep, center - 1, base - height * 0.16, 6, 10)
            for (side, part) in [(-3.4, 0.46), (1.6, 0.5), (-1.4, 0.64)] {
                brush.box(brush.ink.deep, center + side, base - height * part, 2.2, 3.4)
            }
        }

        static func balloons(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink)
            for (index, path) in [
                (CGPoint(x: 134, y: 38), CGPoint(x: 144, y: 20), 0.52),
                (CGPoint(x: 98, y: 44), CGPoint(x: 112, y: 16), 0.64),
                (CGPoint(x: 62, y: 84), CGPoint(x: 82, y: 32), 1.05),
            ].enumerated() {
                let start = path.0, end = path.1, color = [ink.roof, ink.mid, ink.accent][index]
                let one = brush.moved(
                    start.x + (end.x - start.x) * travel, start.y + (end.y - start.y) * travel, scale: path.2)
                one.shape(color, [(-9.4, 5), (9.4, 5), (3, 17), (-3, 17)])
                one.oval(color, -11, -12, 22, 22)
                one.oval(ink.pale, -6.6, -12, 13.2, 22)
                one.oval(color, -2.6, -12, 5.2, 22)
                one.shape(ink.pale, [(-6, 6), (6, 6), (2, 17), (-2, 17)])
                one.shape(color, [(-2.4, 6), (2.4, 6), (0.9, 17), (-0.9, 17)])
                one.line(ink.deep, 0.8, [(-2.6, 17), (-2.2, 21)])
                one.line(ink.deep, 0.8, [(2.6, 17), (2.2, 21)])
                one.box(ink.deep, -3, 20.6, 6, 4.4)
            }
        }
    }

    enum NativeCyprusScene {
        static let headland: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 104, y: 68), radius: 20, ink)
            brush.shape(
                ink.slope, [(112, 104), (126, 92), (150, 88), (168, 74), (190, 60), (220, 52), (220, 110), (112, 110)])
            brush.shape(
                ink.pale,
                [(176, 118), (180, 94), (188, 80), (192, 62), (204, 54), (220, 50), (220, 118)])
            brush.shape(
                ink.stone, [(204, 54), (220, 50), (220, 118), (200, 118), (206, 98), (198, 82), (206, 70)])
            brush.blob(ink.leaf, [(186, 66), (194, 54), (206, 49), (222, 44), (224, 56), (206, 60), (196, 66)])
        }

        static let rock: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.water(top: 101, from: 22, ink)
            brush.shape(
                ink.pale,
                [
                    (110, 118), (112, 98), (118, 84), (122, 66), (130, 54), (134, 42), (144, 34), (152, 36), (158, 48),
                    (166, 60), (168, 78), (176, 94), (180, 118),
                ])
            brush.shape(
                ink.stone,
                [
                    (152, 36), (158, 48), (166, 60), (168, 78), (176, 94), (180, 118), (150, 118), (156, 100),
                    (146, 82),
                    (152, 64), (146, 50),
                ])
            brush.shape(ink.mid, [(158, 48), (166, 60), (168, 78), (160, 88), (156, 70), (160, 60)])
            brush.shape(
                ink.stone, [(130, 54), (138, 62), (132, 78), (138, 92), (128, 100), (126, 84), (118, 84), (122, 66)])
            brush.shape(ink.mid, [(150, 118), (156, 100), (164, 104), (170, 118)])
            for (left, top, width) in [(82.0, 86.0, 24.0), (62.0, 104.0, 15.0), (184.0, 102.0, 18.0)] {
                brush.shape(
                    ink.pale,
                    [
                        (left, 118), (left + width * 0.16, top + 10), (left + width * 0.42, top),
                        (left + width * 0.7, top + 5),
                        (left + width, 118),
                    ])
                brush.shape(
                    ink.stone,
                    [
                        (left + width * 0.42, top), (left + width * 0.7, top + 5), (left + width, 118),
                        (left + width * 0.5, 118),
                    ])
            }
            for (left, count) in [(59.0, 3), (79.0, 4), (107.0, 11), (182.0, 3)] {
                for index in 0..<count {
                    let drop = index.isMultiple(of: 2) ? 0.0 : 1.2
                    brush.oval(ink.haze, left + Double(index) * 7, 114.4 + drop, 9, 4.8)
                }
            }
        }

        static let beach: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.box(ink.mid, 74, 117, 146, 12)
            brush.land(ink.haze, [(62, 131), (100, 126), (150, 121), (190, 115), (220, 110)])
            brush.land(
                ink.pale.mix(with: ink.accent, by: 0.3), [(66, 131), (104, 128), (152, 123), (192, 117), (220, 112)])
            for (left, top, width) in [
                (120.0, 126.0, 5.0), (136.0, 125.0, 7.0), (158.0, 124.0, 5.0), (176.0, 122.0, 8.0),
            ] {
                brush.oval(ink.stone, left, top, width, width * 0.6)
            }
            for (left, top, width) in [(190.0, 110.0, 16.0), (202.0, 104.0, 20.0), (184.0, 118.0, 11.0)] {
                brush.oval(ink.leaf, left, top, width, width * 0.8)
            }
            context.ground(ink)
        }

        static func flamingos(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let rose = ink.roof.mix(with: ink.pale, by: 0.3)
            for (index, place) in [(0.0, 0.0), (-26.0, 5.0), (-13.0, -15.0)].enumerated() {
                let beat = sin(travel * 17 + Double(index) * 0.9)
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(58 + 38 * travel + place.0, 64 - 32 * travel + place.1, scale: 0.72)
                brush.line(ink.roof, 1.3, [(-7, 1), (-24, 3)])
                brush.blob(ink.roof, [(-3, 0), (5, 0), (2, -11 * beat), (-5, -17 * beat), (-8, -10 * beat)])
                brush.blob(rose, [(-10, 0), (-5, -3.4), (4, -3.4), (9, 0), (4, 3.4), (-5, 3.4)])
                brush.thread(rose, 2, [(6, 0), (13, -1.6), (21, 0)])
                brush.oval(rose, 19, -2, 5, 4)
                brush.shape(ink.deep, [(23, -1.2), (27, 0.4), (26, 3), (23.4, 1.4)])
                brush.blob(rose, [(-4, -1), (6, -1), (6, -12 - 5 * beat), (0, -19 - 6 * beat), (-5, -11 - 5 * beat)])
                brush.shape(
                    ink.deep,
                    [(-4.6, -3), (-3, -11 - 5 * beat), (0, -19 - 7 * beat), (-7, -16 - 6 * beat), (-9, -8 - 3 * beat)])
            }
        }
    }
#endif
