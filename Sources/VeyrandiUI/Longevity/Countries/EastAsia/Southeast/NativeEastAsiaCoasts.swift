#if os(iOS)
    import SwiftUI

    enum NativePhilippinesScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .eastAsiaLand([(80, 132), (104, 70), (124, 38), (140, 26), (158, 34), (178, 16), (198, 10), (220, 24)]))
            context.eastAsiaFill(
                ink.slope, .eastAsiaLand([(60, 132), (90, 90), (116, 60), (136, 48), (160, 54), (190, 34), (220, 30)]))

        }

        static let terraces: NativeCountryDrawing = { context, ink in
            let paddies = [ink.leaf, ink.pale, ink.leaf.mix(with: ink.pale, by: 0.4)]
            for band in 0..<10 {
                let step = Double(band), left = 128 - step * 11.4, top = 44 + step * 8.6, bend = 5 * sin(step * 0.8)
                let edge = [
                    (left - 5, top + 9), (left + 4, top + 1), (left + 30 + bend, top - 2 + bend * 0.4),
                    (166 + bend * 2, top + 4), (194 - bend, top - 3), (222, top + 2),
                ]
                context.eastAsiaFill(paddies[band % 3], .eastAsiaLand(edge))
                context.eastAsiaFill(
                    ink.leaf.mix(with: ink.deep, by: band.isMultiple(of: 2) ? 0.3 : 0.42),
                    .eastAsiaLand(edge.map { ($0.0 + 1, $0.1 + 3.6) }))
                for stone in 0..<9 where stone % 3 != band % 3 {
                    let place = left + 16 + Double(stone) * (200 - left) / 9
                    context.eastAsiaFill(
                        ink.leaf.mix(with: ink.deep, by: 0.12), .box(place, top + 6 + 1.6 * sin(place * 0.08), 3.4, 1))
                }
            }
            for (center, base, height) in [(116.0, 72.0, 16.0), (176.0, 60.0, 18.0), (96.0, 98.0, 15.0)] {
                context.eastAsiaCrown(center, base: base, height: height, ink)
            }
        }

        static let huts: NativeCountryDrawing = { context, ink in
            hut(&context, ink, CGPoint(x: 142, y: 88), 0.5)
            hut(&context, ink, CGPoint(x: 206, y: 74), 0.46)
            context.eastAsiaFill(ink.leaf, .eastAsiaLand([(30, 132), (70, 127), (140, 125), (190, 122), (220, 121)]))
            hut(&context, ink, CGPoint(x: 187, y: 128), 1)
            for (center, base, width) in [(160.0, 131.0, 13.0), (217.0, 131.0, 15.0), (60.0, 131.0, 14.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
            context.ground(ink)
        }

        private static func hut(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ scale: Double
        ) {
            var local = context
            local.translateBy(x: foot.x, y: foot.y)
            local.scaleBy(x: scale, y: scale)
            let thatch = ink.accent.mix(with: ink.deep, by: 0.3), shade = ink.accent.mix(with: ink.deep, by: 0.48)
            for post in [-10.0, 8.0] { local.eastAsiaFill(ink.ridge, .box(post, -15, 2.4, 14)) }
            for post in [-15.0, 12.4] {
                local.eastAsiaFill(ink.deep, .box(post, -15, 3, 15.4))
                local.eastAsiaFill(ink.stone, .eastAsiaOval(post + 1.5, -10.6, 8, 3))
                local.eastAsiaFill(ink.eastAsiaDusk, .box(post - 2.4, -10.6, 7.8, 1.5))
            }
            local.eastAsiaFill(ink.deep, .box(-20, -17.4, 40, 3))
            local.eastAsiaFill(ink.pale, .polygon([(-16, -17.4), (-18, -28), (18, -28), (16, -17.4)]))
            local.eastAsiaFill(ink.stone, .polygon([(6, -17.4), (6, -28), (18, -28), (16, -17.4)]))
            for plank in 0..<8 { local.eastAsiaFill(ink.eastAsiaDusk, .box(-14 + Double(plank) * 3.9, -27, 0.9, 9.6)) }
            local.eastAsiaFill(ink.deep, .box(-4, -26.6, 7, 9.2))
            local.eastAsiaLine(ink.stone, [(-6, 0), (-2, -16)], width: 1.2)
            local.eastAsiaLine(ink.stone, [(-1.4, 0), (2.4, -16)], width: 1.2)
            for rung in 0..<4 {
                let place = Double(rung)
                local.eastAsiaLine(
                    ink.stone, [(-5.4 + place, -2.6 - place * 3.6), (-0.8 + place, -2.6 - place * 3.6)], width: 1)
            }
            local.eastAsiaFill(
                thatch,
                .eastAsiaSoft([
                    (-30, -20), (-26, -26), (-14, -40), (-3, -59), (3, -59), (14, -40), (26, -26), (30, -20), (0, -22),
                ]))
            local.eastAsiaFill(
                shade, .eastAsiaSoft([(1, -58), (4, -58), (14, -40), (26, -26), (29, -20.4), (12, -21.4), (8, -40)]))
            for (half, down) in [(6.0, -48.0), (11.0, -41.0), (16.6, -34.0), (22.0, -27.6)] {
                for tuft in 0..<3 {
                    let left = -half + Double(tuft) * half * 0.6
                    local.eastAsiaLine(shade, [(left, down), (left + half * 0.34, down + 0.4)], width: 1.1)
                }
            }
            local.eastAsiaFill(ink.deep, .polygon([(-4, -57), (-2.4, -61), (2.4, -61), (4, -57)]))
        }
    }

    extension NativePhilippinesScene {
        static func jeepney(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let distance = 64 * travel
            var local = context
            local.translateBy(x: 36 + distance, y: 0)
            local.eastAsiaFill(ink.leaf, .eastAsiaPad(11, 105.6, 10, 5))
            local.eastAsiaFill(ink.accent.mix(with: ink.pale, by: 0.4), .box(17, 101.6, 8, 4))
            local.eastAsiaFill(
                ink.roof, .box(3, 104.6, 26, 1.1), .box(4, 104.6, 1, 3), .box(16, 104.6, 1, 3), .box(27.4, 104.6, 1, 3))
            local.eastAsiaFill(
                ink.accent, .eastAsiaSoft([(-1, 109.8), (2, 106.6), (20, 106.4), (38, 106.8), (43, 110), (20, 109.6)]))
            local.eastAsiaFill(ink.deep, .box(2, 109.2, 34, 8))
            for post in 0..<6 { local.eastAsiaFill(ink.pale, .box(1.2 + Double(post) * 5.6, 108.8, 1.4, 9)) }
            local.eastAsiaFill(ink.stone, .polygon([(32, 109.4), (35.4, 109.4), (39.4, 116.6), (32, 116.6)]))
            local.eastAsiaFill(
                ink.pale,
                .polygon([
                    (0, 116.4), (29, 116.4), (30, 109), (32, 109), (32.6, 116.4), (40, 117), (50, 117.4), (52, 119),
                    (52, 125.6), (0, 125.6),
                ]))
            local.eastAsiaFill(ink.accent, .box(0, 118, 37, 1.8))
            local.eastAsiaFill(
                ink.roof,
                .polygon([(0, 121), (34, 121), (41, 119), (51, 119.4), (51, 121), (41, 121.2), (35, 123.6), (0, 123.6)])
            )
            for star in [6.0, 14, 22, 30] { local.disc(CGPoint(x: star, y: 122.3), 0.8, ink.pale) }
            local.eastAsiaFill(ink.deep, .box(50.6, 119.6, 1.8, 4.6))
            local.eastAsiaFill(
                ink.stone, .box(48, 124.6, 6.4, 1.8), .box(-2.4, 124.6, 4, 1.8),
                .polygon([(44, 117.4), (45.4, 113.6), (48.4, 114.4), (47, 117.4)]))
            local.disc(CGPoint(x: 49.4, y: 118.6), 1.3, ink.accent)
            for wheel in [10.0, 41.6] {
                local.disc(CGPoint(x: wheel, y: 125.4), 4.2, ink.deep)
                local.disc(CGPoint(x: wheel, y: 125.4), 2, ink.pale)
                for spoke in 0..<3 {
                    let angle = distance / 4.2 + Double(spoke) * .pi / 3
                    local.eastAsiaLine(
                        ink.eastAsiaDusk,
                        [
                            (wheel - 1.8 * cos(angle), 125.4 - 1.8 * sin(angle)),
                            (wheel + 1.8 * cos(angle), 125.4 + 1.8 * sin(angle)),
                        ], width: 0.7)
                }
            }
        }
    }
#endif
