#if os(iOS)
    import SwiftUI

    enum NativeTaiwanScene {
        static let coast: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.mid, .polygon([(20, 132), (34, 108), (220, 108), (220, 132)]))
            context.eastAsiaFill(
                ink.haze, .eastAsiaLand([(84, 110), (104, 98), (124, 90), (146, 96), (160, 110)], floor: 110))
            context.eastAsiaFill(
                ink.slope,
                .eastAsiaLand(
                    [(40, 110), (54, 103), (64, 90), (73, 79), (82, 82), (94, 95), (112, 106), (128, 110)], floor: 110))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.2),
                .polygon([(75, 82), (83, 86), (95, 97), (112, 107), (120, 110), (86, 110), (88, 100), (79, 92)]))
            context.eastAsiaFill(
                ink.eastAsiaGrove, .eastAsiaLand([(48, 111), (62, 106), (84, 107), (104, 111)], floor: 111))
            context.eastAsiaRipples(
                [(42, 114, 16), (70, 117, 20), (52, 121.6, 18), (84, 113.6, 14), (78, 124.6, 16)], ink.pale)
        }

        static let hillside: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.eastAsiaGrove,
                .eastAsiaLand([(92, 132), (110, 112), (126, 84), (146, 54), (170, 32), (196, 20), (220, 18)]))
            for (center, base, width) in [
                (122.0, 104.0, 22.0), (134.0, 80.0, 24.0), (150.0, 58.0, 24.0), (206.0, 28.0, 30.0),
            ] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
            for (left, top, width) in [(160.0, 38.0, 17.0), (182.0, 28.0, 19.0), (206.0, 34.0, 18.0)] {
                let timber = ink.roof.mix(with: ink.deep, by: 0.45)
                context.eastAsiaFill(ink.stone, .box(left, top, width, 18))
                context.eastAsiaFill(ink.eastAsiaDusk, .box(left + width - 5, top, 5, 18))
                context.eastAsiaFill(
                    timber,
                    .polygon([
                        (left - 3, top + 1), (left + 3, top - 6), (left + width - 3, top - 6),
                        (left + width + 3, top + 1),
                    ]))
                for window in 0..<3 {
                    context.eastAsiaFill(
                        ink.accent.mix(with: ink.pale, by: 0.5), .box(left + 2 + Double(window) * 5, top + 4, 3.2, 4.4))
                }
            }
        }

        static let teahouses: NativeCountryDrawing = { context, ink in
            storey(&context, ink, CGRect(x: 152, y: 56, width: 76, height: 20), bays: 9)
            storey(&context, ink, CGRect(x: 141, y: 80, width: 87, height: 20), bays: 10)
            entrance(&context, ink)
            storey(&context, ink, CGRect(x: 130, y: 104, width: 98, height: 8), bays: 0)
            for (center, down) in [(143.0, 110.6), (155.0, 110.6), (187.0, 110.6), (199.0, 110.6), (211.0, 110.6)] {
                lamp(&context, ink, CGPoint(x: center, y: down))
            }
            stairway(&context, ink)
            context.eastAsiaShrub(92, base: 131, width: 20, ink)
            context.eastAsiaShrub(78, base: 131, width: 14, ink)
            context.ground(ink)
        }
    }

    extension NativeTaiwanScene {
        private static func storey(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, bays: Int
        ) {
            let left = Double(frame.minX), top = Double(frame.minY), width = Double(frame.width),
                height = Double(frame.height)
            let timber = ink.roof.mix(with: ink.deep, by: 0.62), glow = ink.accent.mix(with: ink.pale, by: 0.45)
            context.eastAsiaFill(timber, Path(frame))
            if bays > 0 {
                let pitch = (width - 4) / Double(bays)
                for bay in 0..<bays {
                    let place = left + 3 + Double(bay) * pitch
                    context.eastAsiaFill(
                        glow, .box(place, top + 3, pitch - 1.6, 3), .box(place, top + 7, pitch - 1.6, 7))
                    context.eastAsiaFill(timber, .box(place + (pitch - 1.6) / 2 - 0.4, top + 7, 0.8, 7))
                }
                context.eastAsiaFill(ink.leaf, .box(left - 2, top + 15, width, 1.2))
                for rail in stride(from: left - 1, to: left + width, by: 4) {
                    context.eastAsiaFill(ink.leaf, .box(rail, top + 15, 0.9, height - 14))
                }
                for plant in stride(from: left + 4, to: left + width, by: 21) {
                    context.eastAsiaShrub(plant, base: top + 17, width: 10, ink)
                }
            }
            context.eastAsiaFill(
                ink.ridge,
                .polygon([
                    (left - 9, top + 2), (left - 7, top - 0.6), (left + 2, top - 6), (left + width, top - 6),
                    (left + width, top + 2),
                ]))
            context.eastAsiaFill(
                ink.deep,
                .polygon([
                    (left - 9, top + 2), (left - 8.4, top + 0.8), (left + width, top + 0.8), (left + width, top + 2),
                ]))
            for tile in stride(from: left + 1, to: left + width, by: 6) {
                context.eastAsiaLine(ink.mid, [(tile + 2, top - 5), (tile, top)], width: 0.8)
            }
            context.eastAsiaFill(ink.mid, .box(left + 1, top - 7, width - 1, 1.5))
            guard bays > 0 else { return }
            for light in stride(from: left - 4, to: left + width - 4, by: 12) {
                lamp(&context, ink, CGPoint(x: light, y: top + 6.4))
            }
        }

        private static func lamp(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: CGPoint) {
            let red = ink.roof
            context.eastAsiaFill(ink.deep, .box(center.x - 0.4, center.y - 5, 0.8, 3))
            context.eastAsiaFill(red, .eastAsiaOval(center.x, center.y, 7, 5.6))
            context.eastAsiaFill(red.mix(with: ink.pale, by: 0.34), .eastAsiaOval(center.x - 1, center.y - 0.2, 2, 4))
            context.eastAsiaFill(
                ink.accent, .box(center.x - 1.6, center.y - 3.2, 3.2, 1), .box(center.x - 1.6, center.y + 2.2, 3.2, 1),
                .box(center.x - 0.5, center.y + 3, 1, 2.6))
        }

        private static func entrance(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let timber = ink.roof.mix(with: ink.deep, by: 0.62), glow = ink.accent.mix(with: ink.pale, by: 0.45)
            context.eastAsiaFill(ink.stone, .box(130, 104, 90, 28))
            context.eastAsiaFill(
                ink.eastAsiaDusk, .box(130, 123, 90, 0.9), .box(130, 127, 90, 0.9), .box(130, 119, 90, 0.9))
            context.eastAsiaFill(timber, .box(164, 108, 15, 24), .box(136, 112, 21, 11), .box(186, 112, 28, 11))
            context.eastAsiaFill(glow, .box(166, 113, 5, 19), .box(172.2, 113, 5, 19))
            for left in [137.6, 144.4, 151.2, 187.6, 194.6, 201.6, 208.6] {
                context.eastAsiaFill(glow, .box(left, 113.4, 4.4, 8.2))
            }
            for left in [166.0, 172.2] {
                context.eastAsiaFill(timber, .box(left, 118, 5, 0.9), .box(left, 124, 5, 0.9))
            }
        }

        private static func stairway(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for step in 0..<7 {
                let place = Double(step), left = 103 + place * 4, top = 127 - place * 3.4
                context.eastAsiaFill(ink.eastAsiaDusk, .box(left, top, 132 - left, 132 - top))
                context.eastAsiaFill(ink.pale, .box(left - 0.8, top - 0.6, 29.8 - place * 4, 1.4))
            }
            context.eastAsiaLine(ink.deep, [(102, 119), (126, 98.6)], width: 1.2)
            for post in 0..<4 {
                let across = 103 + Double(post) * 7.4
                context.eastAsiaLine(
                    ink.deep, [(across, 118.2 - Double(post) * 6.3), (across, 127 - Double(post) * 6.3)], width: 1)
            }
        }

        static func lantern(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let glow = ink.accent.mix(with: ink.pale, by: 0.4), flicker = 1 + 0.18 * sin(travel * 80)
            var local = context
            local.translateBy(x: 99 + 4 * travel + 1.4 * sin(travel * 9), y: 82 - 68 * travel)
            local.rotate(by: .degrees(4 * sin(travel * 12)))
            local.eastAsiaFill(ink.deep, .eastAsiaOval(0, 24.4, 13.4, 3.6))
            local.eastAsiaFill(
                ink.accent,
                .eastAsiaSoft([
                    (-7, 26), (-9.4, 12), (-11.4, 2), (-7, -2.4), (0, -3), (7, -2.4), (11.4, 2), (9.4, 12), (7, 26),
                    (0, 25),
                ]))
            local.eastAsiaFill(
                glow,
                .eastAsiaSoft([(-3, 25.4), (-4.4, 12), (-5, 1), (0, -3.4), (5, 1), (4.4, 12), (3, 25.4), (0, 25)]))
            local.eastAsiaFill(
                ink.accent.mix(with: ink.roof, by: 0.5),
                .polygon([(6.2, 0), (9.6, 3), (8.2, 13), (6.2, 23.4), (5, 23.4), (6, 12)]))
            for side in [-1.0, 1.0] {
                local.eastAsiaLine(
                    ink.roof, [(side * 5, -0.8), (side * 5.4, 6), (side * 4.6, 14), (side * 3.8, 23)], width: 0.8)
            }
            local.eastAsiaLine(ink.roof, [(-6.4, 23.8), (0, 24.8), (6.4, 23.8)], width: 1.4)
            local.eastAsiaFill(ink.roof, .polygon([(-2 * flicker, 23), (0, 23 - 7 * flicker), (2 * flicker, 23)]))
            local.eastAsiaFill(ink.pale, .polygon([(-1, 23), (0, 23 - 3.6 * flicker), (1, 23)]))
        }
    }
#endif
