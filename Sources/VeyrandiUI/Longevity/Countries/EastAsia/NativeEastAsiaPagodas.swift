#if os(iOS)
    import SwiftUI

    enum NativeLaosScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .eastAsiaLand([
                    (56, 132), (78, 100), (92, 74), (106, 70), (124, 84), (150, 92), (180, 66), (198, 58), (220, 74),
                ]))
            context.eastAsiaFill(
                ink.slope, .eastAsiaLand([(40, 132), (66, 108), (86, 96), (110, 98), (150, 104), (190, 88), (220, 82)]))
        }

        static let stupa: NativeCountryDrawing = { context, ink in
            var context = context
            context.translateBy(x: 0, y: -5)
            let gold = ink.accent, shade = ink.accent.mix(with: ink.deep, by: 0.2), center = 152.0
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(44, 132), (74, 112), (110, 106), (160, 104), (220, 104)]))
            for (half, top, height) in [(52.0, 95.0, 12.0), (40.0, 82.0, 13.0), (28.0, 70.0, 12.0)] {
                context.eastAsiaFill(gold, .box(center - half, top, half * 2, height))
                context.eastAsiaFill(shade, .box(center + half * 0.3, top, half * 0.7, height))
                context.eastAsiaFill(ink.pale, .box(center - half - 1, top + height - 1.4, half * 2 + 2, 1.4))
                let count = Int(half * 2 / 5.2)
                for petal in 0..<count {
                    let place = center - half + (Double(petal) + 0.5) * half * 2 / Double(count)
                    context.eastAsiaFill(
                        place > center + half * 0.3 ? shade : gold,
                        .polygon([(place - 2.3, top + 0.4), (place, top - 3.4), (place + 2.3, top + 0.4)]))
                }
            }
            for place in 0..<8 {
                let left = center - 35 + Double(place) * 10
                spike(&context, ink, CGPoint(x: left, y: 83), left > center + 12 ? shade : gold)
            }
            let bell = [
                (1.0, 22.0), (2.0, 27), (3.0, 34), (4.4, 40), (7.0, 45), (10, 50), (12, 55), (11.6, 59), (9, 62),
                (15, 63),
                (21, 67), (24, 71),
            ]
            context.eastAsiaFill(gold, .eastAsiaTurned(center, bell))
            context.eastAsiaFill(shade, .eastAsiaShade(center, bell, from: 0.3))
            context.eastAsiaFill(ink.pale, .box(center - 9.6, 61, 19.2, 1.4), .box(center - 4.8, 39.6, 9.6, 1.2))
            context.eastAsiaParasol(center, top: 12, height: 12, ink.roof)
            context.eastAsiaFill(ink.pale, .box(center - 8, 90, 16, 17))
            context.eastAsiaFill(ink.roof, .polygon([(center - 11, 91), (center, 79), (center + 11, 91)]))
            context.eastAsiaFill(ink.deep, .eastAsiaArch(center - 3, 95, 6, 12))
        }

        static let garden: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.leaf, .eastAsiaLand([(26, 132), (66, 120), (120, 112), (170, 114), (220, 110)]))
            for (center, base, height) in [(80.0, 116.0, 42.0), (94.0, 113.0, 32.0), (214.0, 114.0, 38.0)] {
                context.palm(center, base: base, height: height, lean: center > 200 ? -4 : 3, ink)
            }
            context.ground(ink)
        }

        static func elephant(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var near = context
            near.translateBy(x: 54 + 106 * travel, y: 130)
            near.scaleBy(x: 0.88, y: 0.88)
            NativeEastAsiaAnimals.elephant(&near, ink, .zero, 2.8 * sin(travel * 47))
        }

        private static func spike(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ color: Color
        ) {
            context.eastAsiaFill(
                color,
                .eastAsiaTurned(
                    foot.x, [(0.5, foot.y - 14), (1, foot.y - 9), (2.4, foot.y - 6), (1.8, foot.y - 4), (3.2, foot.y)]))
        }
    }

    enum NativeMyanmarScene {
        static let plain: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze, .eastAsiaLand([(60, 132), (90, 100), (130, 88), (170, 92), (220, 82)]))
            for (center, base, height) in [(84.0, 116.0, 26.0), (108.0, 112.0, 36.0), (214.0, 112.0, 44.0)] {
                stupa(&context, ink, CGPoint(x: center, y: base), height)
            }
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(40, 132), (70, 114), (104, 110), (160, 108), (220, 106)]))
        }

        static let temple: NativeCountryDrawing = { context, ink in
            let brick = ink.roof, shade = ink.roof.mix(with: ink.deep, by: 0.28), center = 164.0
            for (half, top, height) in [
                (40.0, 96.0, 28.0), (32.0, 88.0, 8.0), (26.0, 72.0, 16.0), (20.0, 65.0, 7.0), (15.0, 59.0, 6.0),
            ] {
                context.eastAsiaFill(brick, .box(center - half, top, half * 2, height))
                context.eastAsiaFill(shade, .box(center + half * 0.34, top, half * 0.66, height))
                context.eastAsiaFill(
                    ink.pale.mix(with: ink.roof, by: 0.3), .box(center - half - 1, top - 0.6, half * 2 + 2, 1.6))
                for side in [-1.0, 1.0] {
                    context.eastAsiaFill(
                        side < 0 ? brick : shade,
                        .eastAsiaTurned(
                            center + side * (half - 2.4), [(0.4, top - 9), (1.2, top - 5), (2.6, top - 3), (2.6, top)]))
                }
            }
            for (left, top, width) in [
                (-7.0, 100.0, 14.0), (-31.0, 104.0, 9.0), (22.0, 104.0, 9.0), (-4.5, 76.0, 9.0), (-19.0, 78.0, 6.0),
                (13.0, 78.0, 6.0),
            ] {
                context.eastAsiaFill(
                    ink.pale.mix(with: ink.roof, by: 0.3),
                    .polygon([
                        (center + left - 2, top + 1), (center + left + width / 2, top - 7),
                        (center + left + width + 2, top + 1),
                    ]))
                context.eastAsiaFill(ink.deep, .eastAsiaArch(center + left + 1, top - 1, width - 2, top > 90 ? 25 : 12))
            }
            let crown = [(1.0, 26.0), (2.0, 32), (5.4, 37), (8.6, 43), (10.4, 50), (11, 59)]
            context.eastAsiaFill(ink.accent, .eastAsiaTurned(center, crown))
            context.eastAsiaFill(ink.accent.mix(with: ink.deep, by: 0.2), .eastAsiaShade(center, crown, from: 0.3))
            for (half, top) in [(9.0, 44.0), (6.0, 38.0), (10.6, 51.0)] {
                context.eastAsiaFill(ink.roof, .box(center - half, top, half * 2, 1))
            }
            context.eastAsiaParasol(center, top: 14, height: 14, ink.accent)
        }

        static let trees: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.62),
                .eastAsiaLand([(24, 132), (70, 124), (130, 121), (180, 121), (220, 119)]))
            for (center, base, width) in [
                (68.0, 128.0, 24.0), (112.0, 126.0, 30.0), (212.0, 127.0, 28.0), (92.0, 130.0, 18.0),
            ] {
                context.eastAsiaBush(center, base: base, width: width, ink.leaf)
            }

            context.ground(ink)
        }

        static func balloons(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (across, down, size) in [(113.0, 74.0, 0.42), (58.0, 94.0, 0.5)] {
                var far = context
                far.translateBy(x: across + 22 * travel * size, y: down - 26 * travel * size)
                far.scaleBy(x: size, y: size)
                NativeCountryTraffic.balloon(&far, ink, .zero)
            }
            NativeCountryTraffic.balloon(&context, ink, CGPoint(x: 66 + 48 * travel, y: 60 - 38 * travel))
        }

        private static func stupa(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ height: Double
        ) {
            let profile = foot.eastAsiaProfile(
                [
                    (0.02, 1.0), (0.06, 0.74), (0.14, 0.6), (0.24, 0.48), (0.28, 0.36), (0.36, 0.35), (0.36, 0.24),
                    (0.46, 0.23),
                    (0.46, 0.12), (0.56, 0.11), (0.56, 0.0),
                ], width: height, height: height)
            context.eastAsiaFill(ink.roof, .eastAsiaTurned(foot.x, profile))
            context.eastAsiaFill(ink.roof.mix(with: ink.deep, by: 0.28), .eastAsiaShade(foot.x, profile, from: 0.3))
            context.eastAsiaFill(
                ink.deep, .eastAsiaArch(foot.x - height * 0.07, foot.y - height * 0.2, height * 0.14, height * 0.2))
        }
    }
#endif
