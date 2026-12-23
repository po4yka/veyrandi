#if os(iOS)
    import SwiftUI

    enum NativeBruneiScene {
        static let forest: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze, .eastAsiaLand([(70, 112), (104, 74), (134, 52), (160, 40), (190, 30), (220, 34)], floor: 112))
            context.eastAsiaFill(
                ink.slope,
                .eastAsiaLand([(48, 112), (76, 92), (108, 80), (140, 66), (172, 58), (200, 48), (220, 50)], floor: 112))
            context.eastAsiaFill(
                ink.eastAsiaGrove,
                .eastAsiaLand([(44, 112), (62, 100), (92, 90), (128, 82), (176, 72), (220, 66)], floor: 112))
            emergent(&context, ink, CGPoint(x: 116, y: 86), 48)
            emergent(&context, ink, CGPoint(x: 206, y: 70), 44)
            for (center, base, width) in [
                (68.0, 104.0, 24.0), (90.0, 96.0, 28.0), (114.0, 90.0, 28.0), (146.0, 84.0, 32.0), (176.0, 78.0, 30.0),
                (212.0, 74.0, 32.0),
            ] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
            context.palm(76, base: 104, height: 34, lean: -4, ink)
        }

        private static func emergent(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ height: Double
        ) {
            let top = foot.y - height
            context.eastAsiaLine(ink.stone, [(foot.x, foot.y), (foot.x + 1, top + height * 0.2)], width: 2)
            for (side, reach) in [(-1.0, 11.0), (1.0, 12.0), (-1.0, 5.0)] {
                context.eastAsiaLine(
                    ink.stone, [(foot.x + 0.8, top + height * 0.34), (foot.x + side * reach, top + height * 0.16)],
                    width: 1.2)
            }
            for (shift, drop, width) in [(-10.0, 0.2, 19.0), (12.0, 0.18, 20.0), (1.0, 0.1, 26.0)] {
                context.eastAsiaFill(
                    ink.eastAsiaGrove, .eastAsiaPad(foot.x + shift, top + height * drop + 1.6, width, 7))
                context.eastAsiaFill(
                    ink.leaf, .eastAsiaPad(foot.x + shift - 1, top + height * drop, width * 0.8, 5.4))
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.mid, .polygon([(22, 132), (36, 109), (220, 109), (220, 132)]))
            for (left, width) in [(84.0, 20.0), (140.0, 20.0)] {
                for post in 0..<4 {
                    context.eastAsiaFill(ink.ridge, .box(left + 1 + Double(post) * (width - 4) / 3, 98, 1.6, 15))
                }
                context.eastAsiaFill(ink.stone, .box(left, 86, width, 13))
                context.eastAsiaFill(
                    ink.ridge,
                    .polygon([(left - 3, 87), (left + 4, 77), (left + width - 4, 77), (left + width + 3, 87)]))
                for window in 0..<3 {
                    context.eastAsiaFill(ink.ridge, .box(left + 3 + Double(window) * 6, 89.4, 4, 5))
                }
            }
            context.eastAsiaRipples([(60, 113, 18), (112, 112, 22), (180, 113, 20)], ink.slope)
        }

        static let stilts: NativeCountryDrawing = { context, ink in
            piles(&context, ink)
            cottage(&context, ink)
            residence(&context, ink)
            jetty(&context, ink)
            context.eastAsiaFill(ink.pale, .box(56, 101, 164, 2))
            context.eastAsiaFill(ink.eastAsiaDusk, .box(56, 103, 164, 1.6))
            for (from, end) in [(58.0, 112.0), (146.0, 156.0)] {
                context.eastAsiaFill(ink.pale, .box(from, 95.4, end - from, 1.1))
                for post in stride(from: from, to: end, by: 6) {
                    context.eastAsiaFill(ink.pale, .box(post, 95.4, 1.2, 6))
                }
            }
            mangrove(&context, ink)
            context.eastAsiaRipples(
                [(70, 120.6, 14), (104, 122, 22), (150, 119.6, 18), (190, 122.4, 20), (54, 126, 16)], ink.pale)
            context.ground(ink)
        }

        private static func piles(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for post in 0..<15 {
                let left = 60 + Double(post) * 11
                context.eastAsiaFill(ink.deep, .box(left, 103, 1.8, 15))
                context.eastAsiaFill(ink.slope, .box(left - 0.6, 117.4, 3, 0.9))
            }
            for brace in [60.0, 82, 137, 159, 181, 203] {
                context.eastAsiaLine(ink.ridge, [(brace + 1, 105), (brace + 12, 114)], width: 1)
            }
        }
    }

    extension NativeBruneiScene {
        private static func cottage(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.leaf.mix(with: ink.pale, by: 0.62)
            context.eastAsiaFill(wall, .box(74, 84, 28, 17))
            context.eastAsiaFill(wall.mix(with: ink.mid, by: 0.36), .box(94, 84, 8, 17))
            for plank in 0..<4 {
                context.eastAsiaFill(wall.mix(with: ink.mid, by: 0.3), .box(74, 87.6 + Double(plank) * 3.4, 28, 0.8))
            }
            context.eastAsiaFill(ink.deep, .box(84, 88, 5.6, 13))
            for left in [76.4, 95.0] {
                context.eastAsiaFill(ink.pale, .box(left - 0.8, 87.2, 6.4, 7.6))
                context.eastAsiaFill(ink.ridge, .box(left, 88, 4.8, 6))
                context.eastAsiaFill(ink.pale, .box(left + 2, 88, 0.9, 6))
            }
            context.eastAsiaFill(ink.roof, .polygon([(69, 85.6), (78, 73), (98, 73), (107, 85.6)]))
            context.eastAsiaFill(
                ink.roof.mix(with: ink.deep, by: 0.24), .polygon([(96, 73), (98, 73), (107, 85.6), (98, 85.6)]))
            for row in 0..<3 {
                context.eastAsiaFill(
                    ink.roof.mix(with: ink.deep, by: 0.24),
                    .box(76.6 - Double(row) * 2.3, 76 + Double(row) * 3.2, 22.8 + Double(row) * 4.6, 0.8))
            }
            context.eastAsiaFill(ink.pale, .box(68.6, 85, 38.8, 1.3), .box(77.4, 72.2, 21.2, 1.3))
        }

        private static func residence(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.accent.mix(with: ink.pale, by: 0.62), shade = wall.mix(with: ink.mid, by: 0.36)
            context.eastAsiaFill(wall, .box(158, 58, 54, 43))
            context.eastAsiaFill(shade, .box(198, 58, 14, 43))
            context.eastAsiaFill(ink.eastAsiaGrove, .box(161, 83, 34, 18))
            for bay in 0..<3 {
                let left = 160 + Double(bay) * 11.8
                context.eastAsiaFill(ink.pale, .box(left, 80, 1.8, 21), .box(left + 11.8, 80, 1.8, 21))
                context.eastAsiaFill(
                    ink.pale,
                    .polygon([
                        (left, 80), (left + 12, 80), (left + 12, 87), (left + 9, 83.6), (left + 4, 83.6), (left, 87),
                    ]))
                for rail in 0..<3 { context.eastAsiaFill(ink.leaf, .box(left + 3 + Double(rail) * 3, 94, 1.2, 6)) }
                context.eastAsiaFill(ink.leaf, .box(left + 1.4, 93, 10.4, 1.3))
            }
            context.eastAsiaFill(ink.pale, .box(155.6, 77.6, 58.8, 2.2))
            context.eastAsiaFill(ink.eastAsiaDusk, .box(155.6, 79.8, 58.8, 0.9))
            for window in 0..<4 {
                let left = 161.6 + Double(window) * 9.4 + (window == 3 ? 8.6 : 0)
                context.eastAsiaFill(ink.pale, .eastAsiaArch(left - 0.9, 61.4, 7.4, 14))
                context.eastAsiaFill(ink.ridge, .eastAsiaArch(left, 62.4, 5.6, 12))
                context.eastAsiaFill(ink.pale, .box(left, 68, 5.6, 0.9), .box(left + 2.4, 63, 0.9, 11))
            }
            for left in [201.0, 206.6] { context.eastAsiaFill(ink.ridge, .box(left, 85, 3.6, 7)) }
            let shingle = ink.leaf.mix(with: ink.mid, by: 0.4)
            context.eastAsiaFill(shingle, .polygon([(151, 60), (166, 42), (205, 42), (219, 60)]))
            context.eastAsiaFill(
                shingle.mix(with: ink.deep, by: 0.3), .polygon([(203, 42), (205, 42), (219, 60), (208, 60)]))
            for row in 0..<4 {
                let place = Double(row)
                context.eastAsiaFill(
                    shingle.mix(with: ink.deep, by: 0.3),
                    .box(163.6 - place * 3, 45.6 + place * 3.6, 43.6 + place * 5.8, 0.8))
            }
            context.eastAsiaFill(wall, .polygon([(166, 60), (180, 46.6), (194, 60)]))
            context.eastAsiaFill(ink.ridge, .box(177.4, 53, 5.2, 4.6))
            context.eastAsiaLine(ink.pale, [(163.4, 61), (178, 47), (180, 42.6), (182, 47), (196.6, 61)], width: 1.8)
            context.eastAsiaFill(ink.pale, .box(150.6, 59.4, 13, 1.5), .box(196.6, 59.4, 23, 1.5))
        }

        private static func jetty(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let center = 129.0
            context.eastAsiaFill(ink.eastAsiaGrove, .box(center - 11, 84, 22, 17))
            for post in [-12.0, -5.6, 4.2, 10.6] {
                context.eastAsiaFill(ink.pale, .box(center + post, 82, 1.6, 19))
            }
            for side in [-12.0, 5.6] {
                context.eastAsiaFill(ink.pale, .box(center + side, 93.4, 6.6, 1.1), .box(center + side, 97, 6.6, 1))
            }
            let slope = [(1.0, 64.0), (4.2, 70.4), (8.4, 77), (18, 83.4), (17.4, 85.2)]
            context.eastAsiaFill(ink.mid, .eastAsiaTurned(center, slope))
            context.eastAsiaFill(ink.ridge, .eastAsiaShade(center, slope, from: 0.42))
            for (reach, down) in [(10.6, 79.2), (14.4, 81.8)] {
                context.eastAsiaFill(ink.ridge, .box(center - reach, down, reach * 2, 0.8))
            }
            context.eastAsiaFill(
                ink.pale, .polygon([(center, 65.4), (center + 8, 78.4), (center - 8, 78.4)]))
            context.eastAsiaFill(
                ink.eastAsiaGrove, .polygon([(center, 68.6), (center + 5.4, 77.2), (center - 5.4, 77.2)]))
            context.eastAsiaFill(ink.pale, .box(center - 0.5, 69, 1, 8.4), .box(center - 17.6, 84.6, 35.2, 1.4))
            context.eastAsiaFill(
                ink.stone,
                .polygon([(center - 7, 102), (center + 7, 102), (center + 10.6, 119.6), (center - 10.6, 119.6)]))
            for step in 0..<6 {
                let place = Double(step), half = 7 + place * 0.66
                context.eastAsiaFill(ink.pale, .box(center - half, 103.4 + place * 2.8, half * 2, 1.2))
            }
            for side in [-1.0, 1.0] {
                context.eastAsiaLine(
                    ink.deep, [(center + side * 8, 100), (center + side * 11.2, 114.4)], width: 1)
                context.eastAsiaLine(
                    ink.deep, [(center + side * 11.2, 114), (center + side * 11.2, 120)], width: 1.2)
            }
        }

        private static func mangrove(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for (foot, lift) in [(50.0, 118.0), (55.0, 117.0), (60.0, 118.0), (64.0, 119.0)] {
                context.eastAsiaLine(
                    ink.deep, [(57, 110), ((57 + foot) / 2 + (foot - 57) * 0.3, 113), (foot, lift)], width: 1.2)
            }
            context.eastAsiaLine(ink.deep, [(57, 110), (56, 98)], width: 1.8)
            context.eastAsiaShrub(54, base: 112, width: 22, ink)
            context.eastAsiaShrub(62, base: 108, width: 17, ink)
        }

        static func taxi(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 42 + 104 * travel, y: 0.6 * sin(travel * 22))
            local.eastAsiaRipples([(-20, 124.6, 18), (-30, 127, 20), (-14, 122.4, 9), (8, 128, 26)], ink.pale)
            for (shift, size) in [(-3.6, 3.4), (-6.6, 2.6), (-9.0, 1.8)] {
                local.eastAsiaFill(
                    ink.pale, .eastAsiaOval(shift, 122.6 + sin(travel * 70 + shift) * 0.6, size * 1.4, size))
            }
            local.eastAsiaFill(ink.deep, .box(-2.6, 114.6, 4.4, 5), .box(-1.4, 119, 1.8, 6))
            local.eastAsiaFill(
                ink.accent,
                .eastAsiaSoft([
                    (0, 118.4), (18, 119.6), (34, 118.6), (46, 113.6), (52, 110.6), (47, 118), (39, 125.6), (18, 127.2),
                    (2, 126.4),
                ]))
            local.eastAsiaLine(ink.pale, [(1.6, 120.6), (18, 121.6), (34, 120.6), (46, 115.6)], width: 1.3)
            local.eastAsiaLine(ink.leaf, [(2, 123.4), (18, 124.4), (38, 123)], width: 1.4)
            for seat in [11.0, 18, 25] {
                local.eastAsiaFill(ink.deep, .box(seat, 115.4, 1.2, 4.6), .box(seat, 118, 4, 1.2))
            }
            for post in [6.0, 17, 29] { local.eastAsiaFill(ink.pale, .box(post, 108, 1, 11.4)) }
            local.eastAsiaFill(
                ink.leaf.mix(with: ink.pale, by: 0.5),
                .eastAsiaSoft([(1, 109), (4, 106), (18, 105), (32, 106), (36, 109), (18, 108.4)]))
            local.eastAsiaFill(ink.pale, .box(5, 108, 26, 0.9))
        }
    }
#endif
