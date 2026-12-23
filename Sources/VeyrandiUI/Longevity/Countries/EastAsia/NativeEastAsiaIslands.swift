#if os(iOS)
    import SwiftUI

    enum NativeIndonesiaScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .eastAsiaLand([(130, 112), (160, 80), (184, 56), (196, 50), (210, 56), (220, 62)], floor: 112))
            for (across, down, radius) in [
                (92.0, 31.0, 4.4), (98.0, 25.6, 6.0), (107.0, 21.0, 7.0), (117.0, 17.6, 5.6), (125.0, 16.0, 3.8),
            ] {
                context.disc(CGPoint(x: across, y: down), radius, ink.haze)
            }
            var cone = Path()
            cone.move(to: CGPoint(x: 26, y: 132))
            cone.addQuadCurve(to: CGPoint(x: 84, y: 38), control: CGPoint(x: 70, y: 86))
            for (across, down) in [(88.0, 40.0), (92, 36), (97, 38)] { cone.addLine(to: CGPoint(x: across, y: down)) }
            cone.addQuadCurve(to: CGPoint(x: 176, y: 132), control: CGPoint(x: 114, y: 84))
            cone.closeSubpath()
            context.fill(cone, with: .color(ink.slope))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.2),
                .polygon([
                    (92, 36), (97, 38), (106, 60), (122, 84), (150, 110), (150, 132), (100, 132), (104, 96), (96, 74),
                    (98, 56),
                ]))
            for (across, down, reach) in [(82.0, 52.0, -8.0), (89.0, 50.0, -3.0), (76.0, 74.0, -9.0)] {
                context.eastAsiaLine(ink.haze, [(across, down), (across + reach, down + 15)], width: 1.3)
            }
            context.eastAsiaFill(
                ink.eastAsiaGrove, .eastAsiaLand([(24, 132), (50, 116), (80, 104), (130, 98), (190, 94), (220, 90)]))
            for (center, base, width) in [(72.0, 110.0, 24.0), (92.0, 102.0, 24.0), (210.0, 98.0, 28.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
        }

        static let temple: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.leaf, .eastAsiaLand([(44, 132), (70, 113), (110, 109), (180, 109), (220, 108)]))
            for level in 0..<6 { terrace(&context, ink, level) }
            crown(&context, ink)
            for (half, top, count) in [(21.0, 67.6, 5), (30.0, 72.2, 7), (39.0, 76.8, 9)] {
                context.eastAsiaFill(ink.haze, .box(146 - half, top, half * 2, 5))
                context.eastAsiaFill(ink.eastAsiaDusk, .box(146 + half * 0.36, top, half * 0.64, 5))
                context.eastAsiaFill(ink.pale, .box(145 - half, top - 0.6, half * 2 + 2, 1.3))
                let reach = half - 3
                for bell in 0..<count {
                    let place = 146 - reach + Double(bell) * reach * 2 / Double(count - 1)
                    stupa(&context, ink, CGPoint(x: place, y: top), CGSize(width: 6.4, height: 8.6))
                }
            }
            stairs(&context, ink)
        }

        private static func terrace(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ level: Int) {
            let half = 71 - Double(level) * 5.6, top = 105 - Double(level) * 4.8, split = 146 + half * 0.36
            context.eastAsiaFill(ink.pale, .box(146 - half, top, half * 2, 5))
            context.eastAsiaFill(ink.stone, .box(split, top, half * 0.64, 5))
            context.eastAsiaFill(ink.mid, .box(145 - half, top + 4, half * 2 + 2, 1))
            let count = 17 - level * 2, pitch = (half * 2 - 4) / Double(count)
            for niche in 0..<count {
                let place = 146 - half + 2 + (Double(niche) + 0.5) * pitch
                context.eastAsiaFill(
                    place > split ? ink.stone : ink.pale,
                    .eastAsiaTurned(place, [(0.4, top - 3), (0.9, top - 1.8), (2, top - 0.8), (2.1, top + 1)]))
                context.eastAsiaFill(ink.ridge, .eastAsiaArch(place - 1, top + 1, 2, 2.8))
            }
        }
    }

    extension NativeIndonesiaScene {
        private static func stupa(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ size: CGSize
        ) {
            let profile = foot.eastAsiaProfile(
                [
                    (0.05, 1), (0.09, 0.74), (0.17, 0.72), (0.2, 0.6), (0.36, 0.54), (0.45, 0.38), (0.47, 0.16),
                    (0.56, 0.14), (0.56, 0),
                ], width: size.width, height: size.height)
            context.eastAsiaFill(ink.pale, .eastAsiaTurned(foot.x, profile))
            context.eastAsiaFill(ink.stone, .eastAsiaShade(foot.x, profile, from: 0.34))
            for (across, down) in [(-0.2, 0.4), (0.08, 0.4), (-0.06, 0.25)] {
                let center = CGPoint(x: foot.x + size.width * across, y: foot.y - size.height * down)
                context.eastAsiaFill(
                    ink.ridge,
                    .polygon([
                        (center.x - 0.8, center.y), (center.x, center.y - 0.9), (center.x + 0.8, center.y),
                        (center.x, center.y + 0.9),
                    ]))
            }
        }

        private static func crown(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let profile = [
                (0.6, 38.0), (1.3, 45.0), (2.6, 49.0), (3.4, 49.4), (3.4, 53.0), (7.0, 54.6), (9.4, 58.6), (10.0, 64.0),
                (12.0, 64.6), (12.0, 68.4),
            ]
            context.eastAsiaFill(ink.pale, .eastAsiaTurned(146, profile))
            context.eastAsiaFill(ink.stone, .eastAsiaShade(146, profile, from: 0.3))
            context.eastAsiaFill(
                ink.mid, .box(142.4, 52.4, 7.2, 0.9), .box(136.2, 61.4, 19.6, 0.9), .box(133.6, 66.2, 24.8, 0.9))
        }

        private static func stairs(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(ink.haze, .polygon([(142.6, 78), (149.4, 78), (152, 111), (140, 111)]))
            for step in 0..<13 {
                let place = Double(step)
                context.eastAsiaFill(
                    ink.eastAsiaDusk, .box(142.6 - place * 0.19, 80 + place * 2.4, 6.8 + place * 0.38, 0.9))
            }
            for (top, half) in [(79.0, 5.0), (90.0, 6.0), (101.0, 7.0)] {
                context.eastAsiaFill(
                    ink.pale, .box(146 - half, top, 2.2, 6), .box(146 + half - 2.2, top, 2.2, 6),
                    .polygon([
                        (146 - half - 1, top + 1), (146 - half * 0.5, top - 2.4), (146, top - 4.4),
                        (146 + half * 0.5, top - 2.4), (146 + half + 1, top + 1),
                    ]))
                context.eastAsiaFill(ink.ridge, .eastAsiaArch(146 - half + 2.2, top - 0.6, half * 2 - 4.4, 6.6))
            }
        }

        static let garden: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.leaf, .eastAsiaLand([(24, 132), (60, 119), (110, 113), (160, 112), (220, 111)]))
            context.eastAsiaFill(
                ink.eastAsiaGrove, .eastAsiaLand([(28, 132), (70, 124), (130, 121), (180, 121), (220, 119)]))
            for (center, base, height) in [(60.0, 122.0, 38.0), (72.0, 118.0, 27.0), (216.0, 116.0, 44.0)] {
                context.palm(center, base: base, height: height, lean: center > 200 ? -4 : 3, ink)
            }
            for (center, width) in [(84.0, 15.0), (202.0, 18.0)] {
                context.eastAsiaShrub(center, base: 119, width: width, ink)
            }
            context.eastAsiaFill(ink.stone, .box(26, 128, 194, 1.2))
            for tie in 0..<27 { context.eastAsiaFill(ink.ridge, .box(28 + Double(tie) * 7.2, 128.8, 3.4, 1.4)) }
            context.ground(ink)
        }
    }

    extension NativeIndonesiaScene {
        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let distance = 92 * travel
            var local = context
            local.translateBy(x: 34 + distance, y: 0)
            for puff in 0..<4 {
                let age = (travel * 7 + Double(puff) / 4).truncatingRemainder(dividingBy: 1)
                local.disc(CGPoint(x: 63 - age * 15, y: 104.6 - age * 4), 1.5 + age * 2.4, ink.slope)
            }
            for car in 0..<2 {
                let start = Double(car) * 21.4
                local.eastAsiaFill(ink.leaf, .box(start, 113.4, 19.8, 11))
                local.eastAsiaFill(ink.accent.mix(with: ink.pale, by: 0.6), .box(start, 114.4, 19.8, 5))
                local.eastAsiaFill(
                    ink.deep, .eastAsiaSoft([(start - 2, 114), (start + 1, 111), (start + 19, 111), (start + 22, 114)]))
                for window in 0..<4 {
                    local.eastAsiaFill(ink.deep, .box(start + 1.8 + Double(window) * 4.5, 115, 2.8, 3.8))
                }
                local.eastAsiaFill(ink.deep, .box(start + 19, 122.6, 3.4, 1.1))
                for wheel in [4.4, 15.4] {
                    local.disc(CGPoint(x: start + wheel, y: 125.9), 2.1, ink.deep)
                    local.disc(CGPoint(x: start + wheel, y: 125.9), 0.7, ink.stone)
                }
            }
            engine(&local, ink, distance / 3)
        }

        private static func engine(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ turn: Double) {
            context.eastAsiaFill(
                ink.deep, .box(43.4, 109.4, 11.6, 1.8), .box(44.4, 111, 9.4, 12.6), .box(43.6, 121.4, 26, 2.6))
            context.eastAsiaFill(ink.pale, .box(46.4, 112.8, 5, 4.2))
            context.eastAsiaFill(ink.ridge, .box(53.8, 113.2, 13.6, 7.6), .box(54.4, 116.6, 9, 5))
            context.eastAsiaFill(ink.deep, .box(65.6, 112.6, 3.6, 8.8), .box(62, 106.6, 3, 7), .box(61, 105.6, 5, 1.6))
            context.eastAsiaFill(ink.accent, .eastAsiaOval(57.6, 113, 4.2, 3.6), .box(55.6, 113.2, 0.9, 7.6))
            context.eastAsiaFill(ink.roof, .box(68.6, 120.6, 2.4, 3.8), .box(43.6, 123, 25.4, 1))
            context.disc(CGPoint(x: 69.6, y: 114.8), 1.3, ink.accent)
            let hubs = [48.6, 56.0, 63.4]
            for hub in hubs {
                context.disc(CGPoint(x: hub, y: 125), 3, ink.deep)
                context.disc(CGPoint(x: hub, y: 125), 2, ink.roof)
                context.eastAsiaLine(
                    ink.deep,
                    [
                        (hub + 2 * cos(turn), 125 + 2 * sin(turn)), (hub - 2 * cos(turn), 125 - 2 * sin(turn)),
                    ], width: 0.9)
            }
            let across = 1.5 * cos(turn), down = 1.5 * sin(turn)
            context.eastAsiaLine(
                ink.pale, [(hubs[0] + across, 125 + down), (hubs[2] + across, 125 + down)], width: 1.1)
        }
    }
#endif
