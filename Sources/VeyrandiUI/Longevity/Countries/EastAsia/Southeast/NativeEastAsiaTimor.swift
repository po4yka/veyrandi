#if os(iOS)
    import SwiftUI

    enum NativeTimorScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .polygon([
                    (56, 126), (78, 92), (96, 74), (112, 56), (124, 48), (136, 58), (152, 50), (170, 36), (184, 44),
                    (200, 38), (220, 52), (220, 126),
                ]))
            context.eastAsiaFill(
                ink.slope,
                .polygon([
                    (34, 126), (66, 104), (88, 94), (104, 78), (118, 74), (134, 86), (156, 80), (176, 66), (196, 72),
                    (220, 62), (220, 126),
                ]))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.2),
                .polygon([(118, 74), (134, 86), (142, 104), (146, 126), (116, 126), (124, 98)]),
                .polygon([(176, 66), (196, 72), (206, 96), (210, 126), (176, 126), (186, 90)]))
        }

        static let houses: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.eastAsiaGrove, .eastAsiaLand([(40, 126), (74, 111), (104, 104), (150, 101), (220, 97)], floor: 126))
            for (center, base, width) in [(100.0, 108.0, 22.0), (150.0, 104.0, 18.0), (206.0, 102.0, 28.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
            for (center, base, height) in [(76.0, 114.0, 42.0), (90.0, 111.0, 31.0), (213.0, 108.0, 46.0)] {
                context.palm(center, base: base, height: height, lean: center > 200 ? -3 : 3, ink)
            }
            house(&context, ink, CGPoint(x: 128, y: 107), 0.56)
            house(&context, ink, CGPoint(x: 176, y: 111), 1)
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ scale: Double
        ) {
            var local = context
            local.translateBy(x: foot.x, y: foot.y)
            local.scaleBy(x: scale, y: scale)
            for post in [-6.4, 4.0] { local.eastAsiaFill(ink.ridge, .box(post, -24, 2.6, 22)) }
            for post in [-14.0, 10.0] {
                local.eastAsiaFill(ink.deep, .box(post, -24, 4, 24))
                local.eastAsiaFill(ink.stone, .eastAsiaOval(post + 2, -20, 10, 3), .box(post - 1, -1.4, 6, 1.6))
            }
            local.eastAsiaLine(ink.stone, [(-5, 0), (-2.4, -25)], width: 1.3)
            local.eastAsiaLine(ink.stone, [(0.4, 0), (3, -25)], width: 1.3)
            for rung in 0..<6 {
                let place = Double(rung)
                local.eastAsiaLine(
                    ink.stone, [(-4.6 + place * 0.42, -3 - place * 4), (0.8 + place * 0.42, -3 - place * 4)], width: 1)
            }
            local.eastAsiaFill(ink.deep, .box(-18, -27, 36, 3.4))
            local.eastAsiaFill(ink.pale, .box(-14.4, -45, 28.8, 18))
            local.eastAsiaFill(ink.stone, .box(5.6, -45, 8.8, 18))
            for panel in 0..<4 {
                let left = -13.4 + Double(panel) * 7.1
                local.eastAsiaFill(ink.roof, .box(left, -41, 5.4, 12))
                local.eastAsiaFill(
                    panel == 1 ? ink.deep : ink.accent,
                    .polygon([(left + 2.7, -39.6), (left + 4.6, -35), (left + 2.7, -30.4), (left + 0.8, -35)]))
                if panel != 1 { local.disc(CGPoint(x: left + 2.7, y: -35), 1, ink.pale) }
            }
            roof(&local, ink)
        }

        private static func roof(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let thatch = ink.accent.mix(with: ink.deep, by: 0.34), shade = ink.accent.mix(with: ink.deep, by: 0.52)
            let slope = [
                (10.0, -89.0), (10.2, -80), (11.4, -70), (13.6, -61), (17, -53.4), (21.4, -47.4), (26.4, -43),
                (25.4, -41),
            ]
            context.eastAsiaFill(thatch, .eastAsiaTurned(0, slope))
            context.eastAsiaFill(shade, .eastAsiaShade(0, slope, from: 0.42))
            for (half, down) in [(10.2, -82.0), (11.0, -74.0), (12.8, -66.0), (15.4, -58.0), (19.4, -50.6)] {
                for tuft in 0..<3 {
                    let left = -half + 1.6 + Double(tuft) * half * 0.46
                    context.eastAsiaLine(shade, [(left, down), (left + half * 0.26, down + 0.6)], width: 1.1)
                }
            }
            context.eastAsiaLine(shade, [(-24.6, -42), (0, -41.6), (24.6, -42)], width: 1.4)
            context.eastAsiaFill(ink.deep, .box(-12.6, -91, 25.2, 3))
            for side in [-1.0, 1.0] {
                context.eastAsiaLine(
                    ink.deep,
                    [
                        (side * 11, -89.6), (side * 15.4, -90.8), (side * 18.2, -93.4), (side * 18.8, -96.6),
                        (side * 17, -99),
                    ], width: 1.8)

            }
            for shell in [-8.0, -4, 0, 4, 8] { context.eastAsiaFill(ink.pale, .eastAsiaPad(shell, -90.6, 3.2, 2.6)) }
        }
    }

    extension NativeTimorScene {
        static let beach: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.66),
                .eastAsiaLand([(30, 128), (64, 114), (110, 109), (160, 111), (220, 108)], floor: 128))
            context.eastAsiaFill(
                ink.haze, .eastAsiaLand([(14, 132), (44, 118.4), (90, 114), (150, 116), (220, 113)]))
            context.eastAsiaFill(
                ink.mid, .eastAsiaLand([(16, 132), (44, 120), (90, 115.6), (150, 117.6), (220, 114.6)]))
            for (center, base, width) in [(70.0, 114.6, 9.0), (150.0, 113.6, 7.0)] {
                context.eastAsiaFill(ink.stone, .eastAsiaPad(center, base, width, width * 0.5))
                context.eastAsiaFill(
                    ink.eastAsiaDusk, .eastAsiaPad(center + width * 0.2, base, width * 0.5, width * 0.36))
            }
            context.eastAsiaRipples(
                [(54, 122, 14), (100, 126.6, 18), (138, 120.6, 16), (196, 119, 16), (178, 126.6, 18)], ink.slope)
            context.ground(ink)
        }

        static func crocodile(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sway = sin(travel * 28), dark = ink.leaf.mix(with: ink.deep, by: 0.5)
            var local = context
            local.translateBy(x: 40 + 98 * travel, y: 0.5 * sin(travel * 15))
            local.eastAsiaFill(
                ink.leaf,
                .eastAsiaSoft([
                    (-4, 120.6 + sway * 2), (6, 119.6 + sway), (16, 118.6), (26, 116.6), (37, 116.4), (44, 118),
                    (48, 116.4), (52, 116), (55, 118.2), (64, 119.4), (71, 119), (73.4, 121), (71, 123.6), (54, 125),
                    (40, 126.6), (22, 126.6), (10, 124), (0, 122.6 + sway),
                ]))

            for scute in 0..<11 {
                let place = 1 + Double(scute) * 4, rise = min(Double(scute) / 6, 1)
                let top = 120.8 - 3.8 * rise + (1 - rise) * sway * 1.4
                local.eastAsiaFill(
                    dark, .polygon([(place - 1.9, top + 1.2), (place - 0.4, top - 2.2), (place + 2, top + 1)]))
            }
            for band in [18.0, 25, 32, 39] { local.eastAsiaLine(dark, [(band, 118.8), (band + 1.4, 122)], width: 1.4) }
            local.eastAsiaLine(dark, [(50, 122.4), (58, 122), (66, 122.6), (72.4, 121.6)], width: 0.9)
            for tooth in 0..<5 {
                let place = 57 + Double(tooth) * 3
                local.eastAsiaFill(ink.pale, .polygon([(place, 122), (place + 1.6, 122), (place + 0.8, 123.8)]))
            }
            local.eastAsiaFill(dark, .eastAsiaPad(51, 118, 5, 2.6), .eastAsiaPad(70.4, 119.6, 3, 1.4))
            local.disc(CGPoint(x: 51.4, y: 117.6), 1.1, ink.accent)
            local.disc(CGPoint(x: 51.7, y: 117.6), 0.5, ink.deep)
            local.eastAsiaFill(
                ink.mid,
                .eastAsiaSoft([
                    (-8, 124), (6, 123.4), (20, 125.4), (34, 124.6), (48, 125.8), (60, 124.8), (66, 128), (28, 128.4),
                    (-8, 128),
                ]))
            local.eastAsiaRipples(
                [(8, 125.6, 12), (28, 125, 14), (50, 126, 14), (-18, 125, 12), (-26, 127.4, 16)], ink.pale)
        }
    }
#endif
