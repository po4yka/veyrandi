#if os(iOS)
    import SwiftUI

    enum NativeLaosScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .eastAsiaLand([
                    (48, 132), (74, 92), (88, 64), (100, 60), (120, 76), (150, 84), (180, 62), (198, 52), (220, 66),
                ]))
            context.eastAsiaFill(
                ink.slope,
                .eastAsiaLand([(32, 132), (66, 106), (88, 90), (112, 92), (150, 98), (190, 82), (220, 76)]))
            context.eastAsiaFill(
                ink.eastAsiaGrove, .eastAsiaLand([(34, 132), (70, 107), (110, 98), (160, 96), (220, 92)]))
            for (center, base, width) in [(74.0, 106.0, 24.0), (94.0, 102.0, 22.0), (212.0, 98.0, 28.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
        }

        static let stupa: NativeCountryDrawing = { context, ink in
            let gold = ink.accent, shade = ink.accent.mix(with: ink.deep, by: 0.2)
            block(&context, ink, half: 52, top: 87, floor: 102)
            block(&context, ink, half: 39, top: 75, floor: 87)
            for place in 0..<10 {
                let across = 146 - 35 + Double(place) * 7.8
                let spire = [(0.4, 57.0), (0.8, 62.0), (1.8, 65.4), (1.3, 67.6), (2.5, 69.4), (2.5, 75.4)]
                context.eastAsiaFill(across > 158 ? shade : gold, .eastAsiaTurned(across, spire))
                context.eastAsiaFill(ink.pale, .box(across - 2.4, 71.4, 4.8, 0.9))
            }
            let bowl = [(11.0, 56.0), (13.0, 60.0), (18.6, 64.6), (24.0, 67.4), (25.0, 70.0), (25.0, 75.0)]
            context.eastAsiaFill(gold, .eastAsiaTurned(146, bowl))
            context.eastAsiaFill(shade, .eastAsiaShade(146, bowl, from: 0.28))
            for petal in 0..<7 {
                let across = 146 - 19.8 + Double(petal) * 6.6
                context.eastAsiaFill(
                    ink.pale.mix(with: ink.accent, by: petal > 4 ? 0.62 : 0.4),
                    .polygon([
                        (across - 2.6, 74), (across - 2, 69.4), (across, 66.4), (across + 2, 69.4), (across + 2.6, 74),
                    ]))
            }
            let bud = [
                (0.6, 17.0), (1.4, 21.0), (2.0, 26.0), (2.8, 30.0), (4.0, 36.0), (6.6, 42.0), (9.0, 47.0), (9.8, 51.0),
                (8.6, 55.0), (11.6, 56.4),
            ]
            context.eastAsiaFill(gold, .eastAsiaTurned(146, bud))
            context.eastAsiaFill(shade, .eastAsiaShade(146, bud, from: 0.16))
            context.eastAsiaFill(
                ink.pale, .box(133.8, 55.4, 24.4, 1.4), .box(142.4, 32.6, 7.2, 1.1), .box(143.4, 27.4, 5.2, 1))
            context.eastAsiaParasol(146, top: 10, height: 9, ink.roof)
            cloister(&context, ink)
        }

        private static func block(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, half: Double, top: Double, floor: Double
        ) {
            let shade = ink.accent.mix(with: ink.deep, by: 0.2), split = 146 + half * 0.3
            context.eastAsiaFill(ink.accent, .box(146 - half, top, half * 2, floor - top))
            context.eastAsiaFill(shade, .box(split, top, half * 0.7, floor - top))
            context.eastAsiaFill(
                ink.pale, .box(145 - half, top + 3.6, half * 2 + 2, 1.1),
                .box(145 - half, floor - 1.6, half * 2 + 2, 1.6))
            let count = Int(half / 2.9)
            for petal in 0..<count {
                let across = 146 - half + (Double(petal) + 0.5) * half * 2 / Double(count)
                context.eastAsiaFill(
                    across > split ? shade : ink.accent,
                    .polygon([
                        (across - 2.2, top + 0.6), (across - 1.7, top - 1.8), (across, top - 4),
                        (across + 1.7, top - 1.8),
                        (across + 2.2, top + 0.6),
                    ]))
                context.eastAsiaFill(
                    shade.mix(with: ink.deep, by: 0.2), .box(across - 0.5, top + 6, 1, floor - top - 8.4))
            }
        }

        private static func cloister(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(ink.pale, .box(72, 101, 148, 13))
            context.eastAsiaFill(ink.stone, .box(188, 101, 32, 13), .box(72, 111, 148, 3))
            for slot in 0..<15 where !(6...8).contains(slot) {
                context.eastAsiaFill(
                    ink.ridge, .box(78 + Double(slot) * 9.6, 104.4, 1.5, 5.6),
                    .box(81 + Double(slot) * 9.6, 104.4, 1.5, 5.6))
            }
            context.eastAsiaFill(ink.roof, .polygon([(68, 102), (74, 95), (220, 95), (220, 102)]))
            context.eastAsiaFill(
                ink.roof.mix(with: ink.deep, by: 0.26), .box(70, 98.6, 150, 0.9), .box(68, 101.2, 152, 1.2))
            context.eastAsiaFill(ink.pale, .box(73, 94.2, 147, 1.3))
            context.eastAsiaFill(ink.pale, .box(133, 97, 26, 17))
            for post in [133.0, 139.4, 150.6, 157.0] { context.eastAsiaFill(ink.accent, .box(post, 96, 2, 18)) }
            context.eastAsiaFill(ink.deep, .box(142.6, 101, 6.8, 13))
            for (half, floor, rise) in [(20.0, 99.0, 11.0), (14.6, 93.0, 12.0)] {
                context.eastAsiaFill(
                    ink.roof,
                    .polygon([
                        (146 - half, floor), (146 - half * 0.5, floor - rise * 0.42), (146, floor - rise),
                        (146 + half * 0.5, floor - rise * 0.42), (146 + half, floor),
                    ]))
                context.eastAsiaLine(
                    ink.accent,
                    [
                        (146 - half - 1, floor - 1.6), (146 - half, floor), (146 - half * 0.5, floor - rise * 0.42),
                        (146, floor - rise), (146 + half * 0.5, floor - rise * 0.42), (146 + half, floor),
                        (146 + half + 1, floor - 1.6),
                    ], width: 1.2)
            }
            context.eastAsiaFill(ink.accent, .polygon([(140, 92.4), (146, 85), (152, 92.4)]))
        }
    }

    extension NativeLaosScene {
        static let garden: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.leaf, .eastAsiaLand([(26, 132), (60, 120), (110, 114), (170, 113), (220, 112)]))
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.62),
                .eastAsiaLand([(30, 132), (70, 127), (130, 124.6), (220, 124)]))
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.62), .polygon([(142, 114), (150, 114), (156, 126), (136, 126)]))
            for (center, base, height) in [(58.0, 122.0, 42.0), (70.0, 118.0, 30.0), (214.0, 116.0, 36.0)] {
                context.palm(center, base: base, height: height, lean: center > 200 ? -4 : 3, ink)
            }
            for center in [92.0, 106.0, 120.0, 172.0, 186.0, 200.0] {
                context.eastAsiaShrub(center, base: 118, width: 9, ink)
            }
            context.ground(ink)
        }

        static func elephant(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var near = context
            near.translateBy(x: 58 + 120 * travel, y: 130)
            near.scaleBy(x: 0.82, y: 0.82)
            NativeEastAsiaAnimals.elephant(&near, ink, .zero, 120 * travel / 0.82)
        }
    }
#endif
