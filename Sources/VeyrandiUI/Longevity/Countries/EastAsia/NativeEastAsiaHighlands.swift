#if os(iOS)
    import SwiftUI

    enum NativeNorthKoreaScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            for (center, top, width) in [
                (92.0, 84.0, 24.0), (110.0, 70.0, 28.0), (134.0, 60.0, 30.0), (172.0, 24.0, 34.0), (204.0, 32.0, 32.0),
            ] {
                spire(
                    &context, CGRect(x: center - width / 2, y: top, width: width, height: 132 - top),
                    ink.haze, ink.slope)
            }
        }

        static let cliffs: NativeCountryDrawing = { context, ink in
            for (center, top, width) in [
                (122.0, 74.0, 28.0), (150.0, 54.0, 30.0), (190.0, 46.0, 34.0), (216.0, 58.0, 30.0),
            ] {
                spire(
                    &context, CGRect(x: center - width / 2, y: top, width: width, height: 132 - top), ink.slope,
                    ink.mid)
            }
            for (center, base, height) in [
                (150.0, 56.0, 11.0), (188.0, 48.0, 12.0), (203.0, 84.0, 14.0), (134.0, 88.0, 13.0),
            ] {
                context.eastAsiaPine(center, base: base, height: height, ink)
            }
            falls(&context, ink)
            for (center, base, width) in [(148.0, 104.0, 20.0), (198.0, 104.0, 24.0), (215.0, 112.0, 24.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
        }

        private static func falls(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(
                ink.ridge,
                .polygon([(152, 132), (157, 82), (162, 70), (168, 66), (178, 67), (184, 76), (187, 92), (192, 132)]))
            context.eastAsiaFill(
                ink.mid, .polygon([(157, 82), (162, 70), (165, 78), (162, 96), (156, 108)]),
                .polygon([(180, 84), (184, 76), (187, 92), (189, 108), (183, 100)]))
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (168, 67), (175, 67.6), (175.4, 82), (178, 92), (180, 116), (162, 116), (165, 94), (167.4, 84),
                ]))
            context.eastAsiaFill(
                ink.stone,
                .polygon([
                    (173, 67.4), (175, 67.6), (175.4, 82), (178, 92), (180, 116), (175.6, 116), (174.6, 94),
                    (172.6, 84),
                ]))
            context.eastAsiaLine(ink.stone, [(169.4, 84), (167.6, 98), (167, 112)], width: 0.9)
        }

        static let pavilion: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.eastAsiaGrove,
                .eastAsiaLand([(34, 132), (54, 120), (84, 113), (116, 113), (140, 120), (156, 126)]))
            context.eastAsiaFill(
                ink.mid, .eastAsiaLand([(136, 132), (150, 116), (170, 111), (196, 114), (220, 122), (220, 126)]))
            context.eastAsiaFill(
                ink.pale, .eastAsiaOval(170, 116, 28, 4.6), .eastAsiaOval(160, 118.4, 12, 3),
                .eastAsiaOval(181, 118, 11, 2.8))
            context.eastAsiaRipples([(178, 123, 16), (152, 125.4, 14), (202, 126, 10)], ink.haze)
            context.eastAsiaFill(
                ink.stone, .eastAsiaPad(146, 128, 13, 6), .eastAsiaPad(192, 125, 10, 5))
            context.eastAsiaFill(ink.eastAsiaDusk, .eastAsiaPad(149, 128.4, 8, 4))
            hall(&context, ink)
            for (center, base, height) in [(208.0, 130.0, 36.0), (126.0, 129.0, 25.0), (50.0, 130.0, 22.0)] {
                context.eastAsiaPine(center, base: base, height: height, ink)
            }
            context.ground(ink)
        }

        private static func hall(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(ink.stone, .polygon([(66, 114), (110, 114), (114, 123), (62, 123)]))
            context.eastAsiaFill(ink.eastAsiaDusk, .polygon([(96, 114), (110, 114), (114, 123), (98, 123)]))
            context.eastAsiaFill(ink.pale, .box(64, 112, 48, 2.4), .box(83, 114.4, 10, 2), .box(81.6, 118, 12.8, 2))
            context.eastAsiaFill(ink.eastAsiaGrove, .box(70, 95, 36, 6))
            for post in 0..<5 { context.eastAsiaFill(ink.roof, .box(69 + Double(post) * 9, 94, 2.2, 18)) }
            context.eastAsiaFill(ink.roof, .box(68, 105, 40, 1.2), .box(68, 109, 40, 1))
            for rail in 0..<12 { context.eastAsiaFill(ink.roof, .box(71.6 + Double(rail) * 3, 105, 0.9, 5)) }
            context.eastAsiaFill(ink.leaf.mix(with: ink.pale, by: 0.24), .box(66, 90.6, 44, 4.4))
            for block in 0..<9 { context.eastAsiaFill(ink.accent, .box(67.4 + Double(block) * 5, 91.6, 1.6, 2.2)) }
            context.eastAsiaFill(ink.ridge, .eastAsiaRoof(88, 92, height: 16, eave: 31, ridge: 11))
            for rib in [-8.0, -4, 0, 4, 8] {
                context.eastAsiaLine(ink.mid, [(88 + rib, 77.4), (88 + rib * 1.7, 90)], width: 0.8)
            }
            context.eastAsiaFill(
                ink.pale, .box(76.4, 74.8, 23.2, 1.8), .polygon([(75, 72.4), (78.6, 74.8), (75.6, 76.6)]),
                .polygon([(101, 72.4), (97.4, 74.8), (100.4, 76.6)]))
        }

        private static func spire(
            _ context: inout GraphicsContext, _ frame: CGRect, _ light: Color, _ dark: Color
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, reach = min(frame.height, width * 2.4)
            let outline = [
                (0.0, 0.8), (0.12, 0.56), (0.2, 0.42), (0.3, 0.38), (0.36, 0.14), (0.44, 0.02), (0.54, 0.0),
                (0.62, 0.12), (0.7, 0.2), (0.8, 0.46), (0.95, 0.7),
            ].map { (Double(left + $0.0 * width), Double(top + $0.1 * reach)) }
            context.eastAsiaFill(dark, .polygon([(left, 132)] + outline + [(left + width, 132)]))
            let face = [(0.5, 0.0), (0.46, 0.22), (0.58, 0.42), (0.44, 0.64), (0.5, 0.86)]
                .map { (Double(left + $0.0 * width), Double(top + $0.1 * reach)) }
            context.eastAsiaFill(
                light, .polygon([(left, 132)] + outline.prefix(6) + face + [(left + width * 0.44, 132)]))
            for (from, down, length) in [(0.24, 0.56, 0.2), (0.38, 0.3, 0.26), (0.2, 0.8, 0.18)] {
                context.eastAsiaLine(
                    dark,
                    [
                        (left + width * from, top + reach * down),
                        (left + width * (from + 0.05), top + reach * (down + length)),
                    ], width: 0.9)
            }
        }
    }

    extension NativeNorthKoreaScene {
        static func cranes(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (lag, drop, size) in [(27.0, 11.0, 0.8), (32.0, -8.0, 0.72), (0.0, 0.0, 1.0)] {
                var local = context
                local.translateBy(x: 92 + 44 * travel - lag, y: 45 - 17 * travel + drop)
                local.scaleBy(x: size, y: size)
                crane(&local, ink, lift: 0.36 + 0.64 * cos(travel * 18.85 + lag * 0.05))
            }
        }

        private static func crane(_ local: inout GraphicsContext, _ ink: NativeCountryInk, lift: Double) {
            let tip = -15 * lift, bend = -9 * lift
            local.eastAsiaFill(
                ink.stone,
                .eastAsiaSoft([
                    (1, 0), (6, bend * 0.8 - 1), (9, tip * 0.94), (5.4, tip - 2), (1, tip * 0.8), (-2, bend * 0.6),
                    (-4, 0),
                ]))
            local.eastAsiaLine(ink.deep, [(-7, 0.6), (-19, 2.6)], width: 1.1)
            local.eastAsiaFill(
                ink.pale, .eastAsiaSoft([(-10, 0), (-5, -2.6), (3, -3), (8, -1.4), (7, 1.4), (0, 3), (-7, 2.2)]))
            local.eastAsiaLine(ink.deep, [(7, -0.8), (12, -2.6), (15, -3)], width: 1.8)
            local.eastAsiaLine(ink.pale, [(5.4, -0.6), (8.6, -1.6)], width: 1.8)
            local.eastAsiaFill(ink.accent, .polygon([(16, -4), (21.4, -2.8), (16, -2.2)]))
            local.disc(CGPoint(x: 15.6, y: -3.2), 1.7, ink.deep)
            local.eastAsiaFill(ink.roof, .eastAsiaOval(15.8, -4.4, 2.6, 1.5))
            local.eastAsiaFill(
                ink.pale,
                .eastAsiaSoft([
                    (4.6, -1), (3.4, bend), (-0.4, tip), (-5.4, tip - 1.6), (-6.4, tip * 0.7), (-6.6, bend * 0.6),
                    (-6, -0.6),
                ]))
            local.eastAsiaFill(
                ink.deep,
                .eastAsiaSoft([(0.4, -0.6), (-1.4, bend * 0.62), (-5, bend * 0.94), (-7.8, bend * 0.62), (-7.6, -0.6)]))
        }
    }
#endif
