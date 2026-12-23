#if os(iOS)
    import SwiftUI

    enum NativeJapanScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.fill(cone, with: .color(ink.slope))
            var shade = Path()
            shade.move(to: CGPoint(x: 130, y: 25))
            shade.addLine(to: CGPoint(x: 136, y: 26))
            shade.addQuadCurve(to: CGPoint(x: 238, y: 132), control: CGPoint(x: 164, y: 96))
            for (across, down) in [(146.0, 132.0), (136, 104), (142, 84), (132, 62), (135, 44)] {
                shade.addLine(to: CGPoint(x: across, y: down))
            }
            shade.closeSubpath()
            context.fill(shade, with: .color(ink.mid.mix(with: ink.pale, by: 0.2)))
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (112, 26), (118, 24), (124, 27), (130, 24), (136, 26), (142.1, 39.7), (149, 52.6), (143, 50),
                    (139, 61), (133, 51), (128, 65), (122, 52), (116, 62), (110, 51), (105, 58), (99, 52.6),
                    (105.9, 39.7),
                ]))
            context.eastAsiaFill(
                ink.stone.mix(with: ink.pale, by: 0.3),
                .polygon([
                    (130, 24), (136, 26), (142.1, 39.7), (149, 52.6), (143, 50), (139, 61), (134, 52), (136, 42),
                ]))
        }

        private static var cone: Path {
            Path { path in
                path.move(to: CGPoint(x: 10, y: 132))
                path.addQuadCurve(to: CGPoint(x: 112, y: 26), control: CGPoint(x: 84, y: 96))
                path.addLine(to: CGPoint(x: 118, y: 24))
                path.addLine(to: CGPoint(x: 124, y: 27))
                path.addLine(to: CGPoint(x: 130, y: 24))
                path.addLine(to: CGPoint(x: 136, y: 26))
                path.addQuadCurve(to: CGPoint(x: 238, y: 132), control: CGPoint(x: 164, y: 96))
                path.closeSubpath()
            }
        }

        static let pagoda: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(44, 132), (76, 116), (116, 108), (150, 112), (186, 104), (220, 100)]))
            let center = 186.0
            context.eastAsiaFill(ink.stone, .box(center - 19, 110, 38, 10))
            for tier in 0..<5 {
                let base = 110 - Double(tier) * 13.4, size = Double(4 - tier)
                let half = 9 + size * 1.1
                context.eastAsiaFill(ink.roof, .box(center - half, base - 8, half * 2, 8))
                for bay in 0..<3 {
                    context.eastAsiaFill(
                        bay == 1 ? ink.deep : ink.pale,
                        .box(center - half + 1.6 + Double(bay) * (half * 2 - 1.4) / 3, base - 6.6, half * 0.42, 5.4))
                }
                context.eastAsiaFill(ink.pale, .box(center - half - 2, base - 1.4, half * 2 + 4, 1.4))
                context.eastAsiaFill(
                    ink.ridge,
                    .eastAsiaRoof(center, base - 7, height: 7.4, eave: 18 + size * 1.7, ridge: 8 + size * 0.9))
            }
            context.eastAsiaFill(ink.accent, .box(center - 0.8, 24, 1.6, 26))
            for ring in 0..<5 {
                context.eastAsiaFill(ink.accent, .box(center - 2.6, 31 + Double(ring) * 2.8, 5.2, 1.4))
            }
            context.disc(CGPoint(x: center, y: 24.4), 1.7, ink.accent)
        }

        static let blossom: NativeCountryDrawing = { context, ink in
            let pink = ink.roof.mix(with: ink.pale, by: 0.62), rose = ink.roof.mix(with: ink.pale, by: 0.38)
            for (center, base, width) in [
                (146.0, 118.0, 34.0), (214.0, 116.0, 30.0), (112.0, 120.0, 26.0), (76.0, 121.0, 20.0),
            ] {
                context.eastAsiaLine(ink.deep, [(center, 124), (center - 1, base - width * 0.3)], width: 1.8)
                context.eastAsiaLine(
                    ink.deep, [(center - 0.6, base - width * 0.1), (center + width * 0.2, base - width * 0.36)],
                    width: 1.2)
                context.eastAsiaBush(center, base: base - width * 0.14, width: width, rose)
                context.eastAsiaBush(center - 2, base: base - width * 0.26, width: width * 0.74, pink)
            }
            context.eastAsiaFill(ink.ridge, .polygon([(20, 132), (28, 121), (220, 121), (220, 132)]))
            context.eastAsiaFill(ink.stone, .box(27, 120, 193, 1.8))
            context.ground(ink)
        }

        static func express(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 26 + 104 * travel, base = 119.4
            context.eastAsiaFill(ink.deep, .box(left + 2, base - 1.4, 68, 1.6))
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (left, base - 11), (left + 60, base - 11), (left + 68, base - 9), (left + 78, base - 4),
                    (left + 80, base - 1.4), (left, base - 1.4),
                ]))
            context.eastAsiaFill(
                ink.accent,
                .polygon([(left, base - 4.4), (left + 77, base - 4.4), (left + 79, base - 2.8), (left, base - 2.8)]))
            for window in 0..<13 {
                context.eastAsiaFill(ink.deep, .box(left + 2.4 + Double(window) * 4.2, base - 8.8, 2.6, 2.8))
            }
            context.eastAsiaFill(
                ink.deep,
                .polygon([
                    (left + 60, base - 9.6), (left + 65, base - 9), (left + 69, base - 6.6), (left + 60, base - 6.6),
                ]))
            for joint in [22.0, 43.0] { context.eastAsiaFill(ink.mid, .box(left + joint, base - 11, 0.9, 9.6)) }
        }
    }

    enum NativeSouthKoreaScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.slope,
                .polygon([
                    (30, 132), (54, 104), (72, 84), (84, 60), (98, 36), (110, 22), (118, 17), (126, 22), (138, 38),
                    (150, 48), (166, 40), (180, 46), (200, 34), (212, 40), (220, 38), (220, 132),
                ]))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.2),
                .polygon([
                    (118, 17), (126, 22), (138, 38), (150, 48), (150, 132), (108, 132), (122, 96), (116, 66), (124, 44),
                ]),
                .polygon([(200, 34), (212, 40), (220, 38), (220, 132), (196, 132), (206, 60)]))
            context.eastAsiaFill(
                ink.pale,
                .polygon([(98, 36), (110, 22), (118, 17), (121, 30), (116, 44), (110, 40), (104, 52), (94, 52)]),
                .polygon([(192, 40), (200, 34), (203, 46), (196, 54), (190, 48)]))
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(44, 132), (70, 108), (96, 92), (130, 84), (180, 78), (220, 80)]))
        }

        static let palace: NativeCountryDrawing = { context, ink in
            let center = 160.0, green = ink.leaf.mix(with: ink.pale, by: 0.2)
            context.eastAsiaFill(ink.stone, .box(100, 118, 120, 14))
            context.eastAsiaFill(ink.pale, .box(98, 116, 122, 3), .box(110, 107, 100, 9))
            context.eastAsiaFill(ink.stone, .box(110, 110, 100, 6))
            context.eastAsiaFill(ink.pale, .box(108, 106, 104, 2.4))
            context.eastAsiaFill(green, .box(118, 90, 84, 17))
            for bay in 0..<7 {
                let place = 118 + Double(bay) * 12
                context.eastAsiaFill(ink.deep, .box(place + 3, 94, 6.8, 7))
                context.eastAsiaFill(ink.roof, .box(place - 1, 90, 2.8, 17))
            }
            context.eastAsiaFill(ink.roof, .box(119, 102, 82, 1.4), .box(200, 90, 2.8, 17))
            context.eastAsiaFill(green, .box(124, 86, 72, 5))
            context.eastAsiaFill(ink.accent, .box(120, 89.4, 80, 1.3))
            context.eastAsiaFill(ink.ridge, .eastAsiaRoof(center, 90, height: 16, eave: 56, ridge: 36))
            context.eastAsiaFill(ink.roof, .box(128, 66, 64, 8.6))
            for bay in 0..<10 { context.eastAsiaFill(green, .box(130 + Double(bay) * 6.2, 68, 4.2, 5)) }
            context.eastAsiaFill(ink.pale, .box(124, 73.4, 72, 1.6))
            context.eastAsiaFill(ink.ridge, .eastAsiaRoof(center, 70, height: 21, eave: 47, ridge: 27))
            context.eastAsiaFill(
                ink.pale, .box(132, 48, 56, 2), .polygon([(131, 50), (131, 45), (134.4, 47.6), (134.4, 50)]),
                .polygon([(189, 50), (189, 45), (185.6, 47.6), (185.6, 50)]))
            for side in [-1.0, 1.0] {
                context.eastAsiaLine(ink.pale, [(center + side * 28, 50), (center + side * 33, 60)], width: 1.3)
                context.eastAsiaLine(
                    ink.pale, [(center + side * 33, 60), (center + side * 39, 63), (center + side * 46, 64)], width: 1.3
                )
                context.eastAsiaLine(
                    ink.pale, [(center + side * 37, 74.6), (center + side * 43, 81), (center + side * 55, 85)],
                    width: 1.3)
            }
        }

        static let court: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.haze, .polygon([(150, 107), (170, 107), (174, 130), (146, 130)]))
            for step in 0..<6 {
                let share = Double(step) / 6
                context.eastAsiaFill(ink.stone, .box(149.6 - 4 * share, 109 + 20 * share, 20.8 + 8 * share, 1.3))
            }
            for (center, base, height) in [(66.0, 130.0, 34.0), (84.0, 130.0, 26.0)] {
                context.eastAsiaPine(center, base: base, height: height, ink)
            }
            context.eastAsiaFill(ink.pale, .box(48, 120, 68, 12))
            context.eastAsiaFill(ink.roof, .box(48, 122.4, 68, 1.2), .box(48, 125.4, 68, 1.2))
            context.eastAsiaFill(ink.ridge, .polygon([(44, 120.6), (49, 116), (114, 116), (119, 120.6)]))
            context.ground(ink)
        }

        static func magpie(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let across = 66 + 112 * travel, down = 52 - 28 * travel, lift = 9 * cos(travel * 31.4)
            context.eastAsiaFill(
                ink.mid,
                .polygon([
                    (across - 7, down - 1.6), (across - 23, down + 2), (across - 24, down + 4.6),
                    (across - 6, down + 2.6),
                ]))
            context.eastAsiaFill(
                ink.deep, .eastAsiaOval(across, down, 17, 7.4), .eastAsiaOval(across + 8.6, down - 2.4, 7.4, 6.4))
            context.eastAsiaFill(ink.pale, .eastAsiaOval(across - 1, down + 1.7, 11, 3.8))
            context.eastAsiaFill(
                ink.accent,
                .polygon([(across + 11.6, down - 3.4), (across + 16, down - 1.6), (across + 11.4, down - 0.8)]))
            var wing = Path()
            wing.move(to: CGPoint(x: across + 5, y: down - 1.6))
            wing.addQuadCurve(
                to: CGPoint(x: across - 8, y: down - 6 - lift),
                control: CGPoint(x: across + 5, y: down - 5 - lift * 0.8))
            wing.addQuadCurve(
                to: CGPoint(x: across - 6, y: down - 1), control: CGPoint(x: across - 10, y: down - 2 - lift * 0.4))
            wing.closeSubpath()
            context.fill(wing, with: .color(ink.deep))
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (across - 7, down - 4.4 - lift), (across - 3, down - 4 - lift * 0.86),
                    (across - 5, down - 2.6 - lift * 0.4),
                    (across - 8, down - 3 - lift * 0.4),
                ]))
            context.disc(CGPoint(x: across + 9.6, y: down - 3), 0.8, ink.pale)
        }
    }
#endif
