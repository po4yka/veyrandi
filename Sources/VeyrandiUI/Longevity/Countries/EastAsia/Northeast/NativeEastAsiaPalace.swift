#if os(iOS)
    import SwiftUI

    enum NativeSouthKoreaScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .polygon([(120, 132), (150, 52), (168, 40), (182, 46), (198, 32), (210, 38), (220, 34), (220, 132)]))
            context.eastAsiaFill(
                ink.slope,
                .polygon([
                    (28, 132), (50, 108), (68, 90), (80, 72), (92, 56), (102, 44), (110, 37), (117, 36), (125, 41),
                    (134, 50), (148, 62), (160, 72), (176, 80), (176, 132),
                ]))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.2),
                .polygon([
                    (117, 36), (125, 41), (134, 50), (148, 62), (160, 72), (160, 132), (108, 132), (121, 100),
                    (114, 76),
                    (121, 56),
                ]))
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (92, 56), (102, 44), (110, 37), (117, 36), (119, 46), (113, 56), (108, 51), (101, 64), (92, 65),
                ]))
            context.eastAsiaLine(ink.haze, [(98, 72), (92, 84), (95, 92)], width: 1.2)
            context.eastAsiaLine(ink.haze, [(84, 80), (77, 92)], width: 1.2)
            context.eastAsiaFill(
                ink.eastAsiaGrove,
                .eastAsiaLand([(42, 132), (68, 112), (96, 98), (130, 90), (180, 80), (220, 78)]))
            for (center, base, width) in [(104.0, 106.0, 20.0), (214.0, 100.0, 26.0), (88.0, 113.0, 18.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
        }

        static let palace: NativeCountryDrawing = { context, ink in
            terrace(&context, ink)
            hall(&context, ink)
            roof(&context, ink, CGPoint(x: 160, y: 90), CGSize(width: 56, height: 16))
            let green = ink.leaf.mix(with: ink.pale, by: 0.2)
            context.eastAsiaFill(ink.roof, .box(128, 65, 64, 10))
            for bay in 0..<10 { context.eastAsiaFill(green, .box(130 + Double(bay) * 6.2, 68, 4.4, 5)) }
            for bay in 0..<10 { context.eastAsiaFill(ink.accent, .box(131.4 + Double(bay) * 6.2, 65.6, 1.6, 1.4)) }
            context.eastAsiaFill(ink.pale, .box(124, 73.6, 72, 1.4))
            roof(&context, ink, CGPoint(x: 160, y: 69), CGSize(width: 47, height: 21))
            context.eastAsiaFill(
                ink.pale, .box(131, 47, 58, 2.2), .polygon([(130, 49.6), (129.6, 43.6), (134.6, 47), (134.6, 49.6)]),
                .polygon([(190, 49.6), (190.4, 43.6), (185.4, 47), (185.4, 49.6)]))
            context.eastAsiaFill(ink.deep, .box(155, 63.4, 10, 5.4))
            context.eastAsiaFill(ink.accent, .box(155, 63.4, 10, 0.9), .box(155, 67.9, 10, 0.9))
        }

        private static func terrace(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for (left, top, floor) in [(98.0, 118.0, 130.0), (108.0, 107.0, 118.0)] {
                let right = left < 100 ? 220.0 : 212.0
                context.eastAsiaFill(ink.stone, .box(left, top, right - left, floor - top))
                context.eastAsiaFill(ink.eastAsiaDusk, .box(left, floor - 3, right - left, 0.9))
                for joint in 0..<9 {
                    context.eastAsiaFill(
                        ink.eastAsiaDusk, .box(left + 6 + Double(joint) * 13, top + 3, 0.8, floor - top - 6))
                }
                context.eastAsiaFill(
                    ink.pale, .box(left - 2, top - 1, right - left + 4, 2.2), .box(left, top - 5, right - left, 1.1))
                for post in stride(from: left, through: right - 1, by: 6.4) {
                    context.eastAsiaFill(ink.pale, .box(post, top - 6, 1.5, 6))
                }
            }
        }

        private static func hall(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let green = ink.leaf.mix(with: ink.pale, by: 0.2)
            context.eastAsiaFill(green, .box(119, 88, 82, 19))
            for (left, width) in [(119.0, 15.0), (134.0, 16.0), (150.0, 20.0), (170.0, 16.0), (186.0, 15.0)] {
                let middle = width > 18, panel = (width - 2.4) / 3
                context.eastAsiaFill(ink.eastAsiaGrove, .box(left + 2.2, 95, width - 2.6, 11))
                if middle { context.eastAsiaFill(ink.deep, .box(left + 2.2, 95, width - 2.4, 12)) }
                for door in 0..<3 where !middle || door != 1 {
                    let edge = left + 2.4 + Double(door) * panel
                    context.eastAsiaFill(middle ? ink.pale : green, .box(edge, 96, panel - 1, 6))
                    if !middle {
                        context.eastAsiaFill(
                            ink.eastAsiaGrove, .box(edge, 97.8, panel - 1, 0.8), .box(edge, 100, panel - 1, 0.8))
                    }
                }
                context.eastAsiaFill(ink.roof, .box(left - 1.2, 90, 2.6, 17), .box(left, 93.4, width, 1.2))
            }
            context.eastAsiaFill(
                ink.roof, .box(199.8, 90, 2.6, 17), .box(119, 105.6, 31, 1.4), .box(170, 105.6, 31, 1.4))
            for bracket in 0..<14 {
                context.eastAsiaFill(ink.accent, .box(121 + Double(bracket) * 5.9, 90.6, 1.8, 1.8))
            }
        }

        private static func roof(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ size: CGSize
        ) {
            let ridge = size.height > 18 ? 27.0 : 36.0, half = Double(size.width), top = foot.y - size.height
            context.eastAsiaFill(
                ink.roof,
                .polygon([
                    (foot.x - half * 0.86, foot.y - 1.6), (foot.x + half * 0.86, foot.y - 1.6),
                    (foot.x + half * 0.7, foot.y + 1.4), (foot.x - half * 0.7, foot.y + 1.4),
                ]))
            context.eastAsiaFill(
                ink.ridge, .eastAsiaRoof(foot.x, foot.y, height: size.height, eave: half, ridge: ridge))
            for rib in stride(from: -0.8, through: 0.8, by: 0.2) {
                context.eastAsiaLine(
                    ink.mid,
                    [(foot.x + ridge * rib, top + 2), (foot.x + (ridge + (half - ridge) * 0.4) * rib, foot.y - 2)],
                    width: 0.8)
            }
            for side in [-1.0, 1.0] {
                let edge = half - ridge
                context.eastAsiaLine(
                    ink.pale,
                    [
                        (foot.x + side * (ridge + 0.6), top + 1),
                        (foot.x + side * (ridge + edge * 0.36), top + size.height * 0.48),
                        (foot.x + side * (ridge + edge * 0.66), top + size.height * 0.64),
                        (foot.x + side * (half - 1), foot.y - size.height * 0.3 - 0.4),
                    ], width: 1.3)
                for guardian in 0..<3 {
                    let share = 0.68 + Double(guardian) * 0.09
                    context.eastAsiaFill(
                        ink.pale,
                        .box(
                            foot.x + side * (ridge + edge * share) - 0.6,
                            top + size.height * (0.52 + Double(guardian) * 0.02), 1.2, 2))
                }
            }
        }
    }

    extension NativeSouthKoreaScene {
        static let court: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.haze, .polygon([(151, 106), (169, 106), (174, 130), (146, 130)]))
            context.eastAsiaFill(ink.pale, .polygon([(157.6, 106), (162.4, 106), (164, 130), (156, 130)]))
            for step in 0..<8 {
                let share = Double(step) / 8
                context.eastAsiaFill(
                    ink.eastAsiaDusk, .box(150.6 - 4.4 * share, 108 + 21 * share, 6.6 + 3 * share, 0.9),
                    .box(162.8 + 1.4 * share, 108 + 21 * share, 6.6 + 3 * share, 0.9))
            }
            for (center, base, height) in [(64.0, 130.0, 36.0), (86.0, 130.0, 26.0)] {
                context.eastAsiaPine(center, base: base, height: height, ink)
            }
            context.eastAsiaFill(ink.pale, .box(46, 120, 66, 12))
            context.eastAsiaFill(ink.stone, .box(46, 126.4, 66, 4))
            context.eastAsiaFill(ink.roof, .box(46, 122.2, 66, 1.1), .box(46, 124.6, 66, 1.1))
            for flower in 0..<6 { context.disc(CGPoint(x: 53 + Double(flower) * 11, y: 123.9), 1.7, ink.accent) }
            context.eastAsiaFill(ink.ridge, .polygon([(42, 121), (47, 116.4), (110, 116.4), (115, 121)]))
            context.eastAsiaFill(ink.pale, .box(46, 115.6, 65, 1.3))
            for tile in 0..<12 { context.eastAsiaFill(ink.mid, .box(48 + Double(tile) * 5.2, 117.6, 0.9, 3)) }
            context.ground(ink)
        }

        static func magpie(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let lift = 0.3 + 0.7 * cos(travel * 37.7)
            var local = context
            local.translateBy(x: 54 + 82 * travel, y: 34 - 12 * travel)
            let tip = -14 * lift
            local.eastAsiaFill(
                ink.ridge,
                .eastAsiaSoft([
                    (1, -1), (4, tip * 0.6), (8, tip * 0.96), (4, tip * 1.04 - 1), (-1, tip * 0.7), (-3, -1),
                ]))
            local.eastAsiaFill(
                ink.mid, .polygon([(-6, -1.6), (-16, 0), (-25, 1.6), (-24, 3.4), (-15, 3.2), (-6, 2)]))
            local.eastAsiaLine(ink.deep, [(-7, 0.6), (-23.6, 2.6)], width: 0.9)
            local.eastAsiaFill(
                ink.deep,
                .eastAsiaSoft([
                    (-9, 0), (-3, -4), (5, -4.6), (8, -6.4), (12, -5.6), (13.4, -2.6), (9, 0.6), (4, 3), (-4, 3),
                ]))
            local.eastAsiaFill(ink.pale, .eastAsiaSoft([(-7, 1), (0, 0), (6.6, 0.4), (3, 4), (-4, 3.8)]))
            local.eastAsiaFill(ink.deep, .polygon([(12, -5), (17, -2.8), (12, -1.8)]))
            local.disc(CGPoint(x: 10, y: -3.8), 0.8, ink.pale)
            local.eastAsiaFill(
                ink.deep,
                .eastAsiaSoft([
                    (5, -2), (3, tip * 0.6 - 1), (-2, tip), (-8, tip - 1.4), (-9, tip * 0.6), (-6, tip * 0.2), (-5, -1),
                ]))
            for feather in 0..<3 {
                let place = Double(feather)
                local.eastAsiaLine(
                    ink.pale,
                    [(-4.6 + place * 1.9, tip * 0.56), (-6.6 + place * 2.4, tip * 0.9)], width: 1.2)
            }
            local.eastAsiaFill(ink.pale, .eastAsiaSoft([(4.4, -2.6), (2, -4), (-3.6, -2.4), (-1, -1)]))
        }
    }
#endif
